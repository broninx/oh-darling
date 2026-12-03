// ==============================================================================
//  PAINTERLY FILTER  (task T05)
// ==============================================================================
//  TASK
//    Paint the screen with visible brush strokes, in the style of
//    expressionism and Van Gogh: strokes that follow the shapes and swirl
//    in flat areas, thick paint (impasto), strong colour, broken outlines.
//    It replaces the old Kuwahara filter (kuwahara_clear.gdshader).
//
//  HOW TO USE
//    Put it on a full-screen ColorRect (mouse_filter = Ignore) in a
//    CanvasLayer. mood_filter.tscn uses it for all 5 moods.
//    Each mood has its own ShaderMaterial with its own values, in
//    art/shaders/moods/<mood>_painterly.tres.
//    painterly_camera.gd (in mood_filter.tscn) sets the "camera" uniforms
//    every frame. Do not set them by hand.
//
//  HOW IT WORKS (one pass, no extra viewport)
//    1. Underpainting: the image is smeared along the stroke direction.
//    2. Strokes: layers of single brush strokes on a jittered grid
//       (2 large layers, 1 small layer only where there is detail).
//       Each stroke takes ONE colour from its centre, and turns with the
//       edges of the image and with a swirl field.
//    3. Outlines, colour (saturation, value steps, warm lights and cool
//       shadows), then light on the paint relief and the canvas grain.
//
//  CHARACTERS AND THEIR SHADOWS (the "dynamic" layer)
//    painterly_camera.gd sends a capsule on the screen for each character
//    (group "dynamic_paint") and one for its sun shadow (dyn_seg,
//    dyn_radius, dyn_count). Near a capsule:
//      - The background strokes read the screen just OUTSIDE the capsule.
//        So a character that walks by does not change their direction,
//        colour or clip: the background paint stays still.
//      - A second layer of smaller strokes paints the character and its
//        shadow over the background. Its grid moves with the character.
//        A pixel counts as "character or shadow" when it is inside the
//        capsule AND its colour is different from the background next to
//        the capsule (dynamic_threshold). So the shadow part turns itself
//        off at night and indoors.
//    Far from all capsules (most of the screen) this costs nothing.
//
//  SCREEN OR WORLD (anchor_to_world in painterly_camera.gd)
//    Default: SCREEN (view plane) space. The strokes are a flat 2D painting
//    over the 3D image, with no warp. The pattern lives on the view plane of
//    the camera, in metres: painterly_camera.gd sends view_origin (where the
//    camera looks, in metres along its right and up axes) and view_height
//    (the height of the view, in metres).
//      - Pan: the pattern moves with the image. With an orthographic camera
//        this is exact at every depth (walls and people too).
//      - Zoom: the strokes have a fixed size in metres, so they grow and
//        shrink with the image. brush_size is their size on screen when
//        view_height = ref_view_height (the default zoom).
//    With a perspective camera, tall things move a little faster than the
//    ground, so their strokes drift a little.
//    With anchor_to_world on, the strokes stay on the ground plane, as below.
//
//  THE STROKES STAY ON THE WORLD (like the dithering of Obra Dinn)
//    The grid of the strokes, the swirls, the bristle lines and the canvas
//    are not in screen space. They are on the ground plane at the height of
//    the player, in metres ("anchor space"). When the camera moves, the
//    strokes move with the ground.
//    - The ground is exact. Things above the ground (walls, people) drift a
//      little (about 10% of the camera movement for a 3 m wall), because
//      the shader has no depth buffer.
//    - Zoom: strokes come in two sizes (octaves), 2x apart. When the camera
//      zooms, one octave fades out and the other fades in, stroke by
//      stroke. So the strokes stay on the world, and their size on screen
//      stays near brush_size (0.78x to 1.27x).
//    - Without camera data (cam_valid = false, for example a 2D test scene)
//      the pattern is in screen space.
//
//  SIZES DO NOT DEPEND ON THE RESOLUTION
//    brush_size is a part of the SCREEN HEIGHT (0.01 = 1%). The direction
//    of a stroke comes from a mipmap level that matches the stroke size, so
//    the strokes do not flicker. Tested in town_hills at zoom 0.45, 1.0 and
//    1.4, at 720p and 1080p.
//
//  QUALITY (uniform "quality", set by painterly_camera.gd, auto by FPS)
//    GPU time of the filter at 1080p on an RTX 5060 Ti (zoom 1.0 / during
//    the octave fade). A GTX 750 Ti is about 20x slower.
//      2 high:   2.6 / 3.3 ms. Each stroke finds its own direction.
//      1 medium: 2.1 / 2.7 ms. All strokes take the flow of the pixel
//                ("fast" mode: they bend along the flow), short fade.
//      0 low:    1.2 / 1.2 ms. Fast mode, 1 layer of large strokes, no small
//                strokes, no ragged edges, no fade (instant octave switch).
//    The base (screen copy + mipmaps, underpainting, relief) is ~0.5 ms.
//
//  RULES
//    - It ends with COLOR = vec4(..., COLOR.a), so the mood fade works.
//    - The loops have a fixed size. Strokes that cannot touch the pixel are
//      skipped before any texture read.
//    - Compute the second octave only when weight_b > 0 (it is 0 most of
//      the time): mix(a, b, 0.0) still pays for b.
// ==============================================================================
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear_mipmap;

// 0 = no effect, 1 = full effect.
uniform float intensity : hint_range(0.0, 1.0) = 1.0;

group_uniforms brush;
// The width of a large stroke on screen, as a part of the screen height.
uniform float brush_size : hint_range(0.003, 0.03, 0.0005) = 0.011;
// The length of a stroke, as a multiple of its width.
uniform float stroke_length : hint_range(1.5, 5.0, 0.1) = 3.8;
// Random position and size of the strokes. 0 = a regular grid.
uniform float stroke_jitter : hint_range(0.0, 1.0) = 0.8;
// Random turn of each stroke (radians).
uniform float angle_jitter : hint_range(0.0, 0.8) = 0.2;
// Small strokes: 0 = none, 1 = many. They go mostly where there is detail.
uniform float fine_strokes : hint_range(0.0, 1.0) = 0.6;
// How much the underpainting (the paint between the strokes) is smeared.
uniform float underpaint_smear : hint_range(0.0, 1.0) = 0.8;
group_uniforms;

group_uniforms flow;
// The strokes follow the edges of the shapes.
uniform float follow_edges : hint_range(0.0, 1.0) = 0.85;
// The strokes swirl in flat areas (Van Gogh). 0 = straight hatching.
uniform float swirl : hint_range(0.0, 1.0) = 0.5;
// The size of one swirl on the ground, in metres.
uniform float swirl_size : hint_range(1.0, 30.0, 0.1) = 4.5;
// The swirls move slowly. 0 = still.
uniform float swirl_speed : hint_range(0.0, 0.2) = 0.0;
// The direction of the hatching where there is no edge and no swirl (degrees).
uniform float hatch_angle : hint_range(-90.0, 90.0) = 35.0;
group_uniforms;

group_uniforms detail;
// Strokes stop where the colour changes much. Higher keeps the shapes clean.
uniform float edge_respect : hint_range(0.0, 1.0) = 0.65;
// TEST KNOBS: at 0 the look does not change. Raise them to dissolve the
// shapes into brush strokes (objects and characters are less sharp).
// Strokes paint over any colour. 1 = edge_respect has no effect.
uniform float paint_over : hint_range(0.0, 1.0) = 0.0;
// The underpainting smear crosses edges. 0 = it stops at a colour change.
uniform float smear_cross_edges : hint_range(0.0, 1.0) = 0.0;
// Extra blur (mip levels) of the colour under the strokes. 0 = sharp.
// Note: more blur can mix away thin bright lines (the hover outline).
uniform float soften : hint_range(0.0, 3.0, 0.25) = 0.0;
// Large strokes do not cover small things (people, lamp posts). Only small
// strokes paint there.
uniform float detail_keep : hint_range(0.0, 1.0) = 0.8;
group_uniforms;

group_uniforms impasto;
// The height of the paint relief.
// Keep it low (about 0.2). The relief light uses dFdxFine/dFdyFine (one value
// for each pixel). The coarse dFdx/dFdy (one value for each 2 x 2 block) gave
// small stripes and flickering pixel pairs, mostly when zoomed in.
uniform float impasto : hint_range(0.0, 1.0) = 0.2;
// The lines of the bristles in the strokes, and the dry end of the strokes.
uniform float bristles : hint_range(0.0, 1.0) = 0.5;
// The direction of the light on the paint (degrees, 225 = from the top left).
uniform float light_angle : hint_range(0.0, 360.0) = 225.0;
// The weave of the canvas.
uniform float canvas_grain : hint_range(0.0, 1.0) = 0.2;
group_uniforms;

group_uniforms color;
uniform float saturation : hint_range(0.0, 3.0) = 1.5;
// The number of value (light) steps. 0 = no steps. Steps can merge a dark
// object with a dark background, so use them with care.
uniform float value_steps : hint_range(0.0, 12.0, 1.0) = 0.0;
// 0 = hard steps, 1 = very soft steps.
uniform float step_softness : hint_range(0.0, 1.0) = 0.45;
// Each stroke gets a slightly different value and temperature.
uniform float color_jitter : hint_range(0.0, 0.3) = 0.1;
// Shadows go to this colour.
uniform vec3 shadow_color : source_color = vec3(0.13, 0.17, 0.45);
// Lights go to this colour.
uniform vec3 light_color : source_color = vec3(1.0, 0.85, 0.42);
// How much the shadows and the lights go to these colours.
uniform float complement : hint_range(0.0, 1.0) = 0.45;
// Dark, broken outlines at the edges of the shapes.
uniform float outline : hint_range(0.0, 1.0) = 0.3;
// The edge strength where outlines start.
uniform float outline_threshold : hint_range(0.02, 1.0) = 0.25;
uniform vec3 outline_color : source_color = vec3(0.06, 0.07, 0.16);
group_uniforms;

// The painted layer under everything (mode B, "wash"). Set by
// painted_backdrop.gd from the mood. Do not set them by hand.
group_uniforms backdrop;
// 0 = no wash. It is strongest between the strokes.
uniform float backdrop_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec3 backdrop_a : source_color = vec3(1.0, 0.8, 0.3);
uniform vec3 backdrop_b : source_color = vec3(0.3, 0.5, 1.0);
group_uniforms;

group_uniforms dynamic;
// Characters and their shadows get their own strokes, painted over the
// background, and the background strokes ignore them. 0 = off (the old look).
uniform float dynamic_paint : hint_range(0.0, 1.0) = 1.0;
// The size of the character strokes, as a part of brush_size.
uniform float dynamic_brush : hint_range(0.2, 1.5) = 0.6;
// The capsule around a character is this many times its radius.
uniform float dynamic_pad : hint_range(1.0, 3.0) = 1.5;
// How different from the background a pixel must be to be "character or
// shadow". Lower takes more pixels (and more of the ground texture).
uniform float dynamic_threshold : hint_range(0.02, 0.6) = 0.25;
// Test view: the capsules in blue, the "character or shadow" pixels in red.
uniform bool dynamic_debug = false;
group_uniforms;

group_uniforms motion;
// The strokes change this many times per second (hand-drawn "boil"). 0 = still.
uniform float boil_fps : hint_range(0.0, 12.0) = 0.0;
group_uniforms;

// Set every frame by painterly_camera.gd. Do not set them by hand.
group_uniforms camera;
uniform bool cam_valid = false;
uniform vec3 cam_origin = vec3(0.0);
uniform vec3 cam_right = vec3(1.0, 0.0, 0.0);
uniform vec3 cam_up = vec3(0.0, 1.0, 0.0);
// Camera +Z (the camera looks along -Z). Its y must be > 0 (looks down).
uniform vec3 cam_back = vec3(0.0, 0.0, 1.0);
// tan(vertical field of view / 2).
uniform float cam_tan_half_fov = 0.2;
// The height (world y) of the ground plane where the pattern lives.
uniform float plane_height = 0.0;
// 0 = low, 1 = medium, 2 = high. See QUALITY in the banner.
uniform int quality = 2;
// Screen mode only (set by painterly_camera.gd). The view plane of the
// camera: the point at the screen centre (metres, along the camera right
// and up axes), the view height now, and the view height at the default zoom.
uniform vec2 view_origin = vec2(0.0);
uniform float view_height = 10.0;
uniform float ref_view_height = 10.0;
// The dynamic capsules (see the banner): segment ends (UV of the screen,
// xy = a, zw = b) and radius (a part of the screen height).
uniform int dyn_count = 0;
uniform vec4 dyn_seg[16];
uniform float dyn_radius[16];
group_uniforms;

// A stroke moves at most this part of its grid cell from the cell centre.
const float CELL_JITTER = 0.3;

// --- Hash and noise ---------------------------------------------------------
// Hashes without sin(), so they give the same result on all GPUs.

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec4 hash42(vec2 p) {
	vec4 p4 = fract(vec4(p.xyxy) * vec4(0.1031, 0.1030, 0.0973, 0.1099));
	p4 += dot(p4, p4.wzxy + 33.33);
	return fract((p4.xxyz + p4.yzzw) * p4.zywx);
}

float vnoise1(float x) {
	float i = floor(x);
	float f = fract(x);
	float u = f * f * (3.0 - 2.0 * f);
	return mix(hash12(vec2(i, 0.0)), hash12(vec2(i + 1.0, 0.0)), u);
}

float vnoise2(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), u.x),
			mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), u.x), u.y);
}

// Value noise with its derivatives: (value, d/dx, d/dy).
vec3 vnoise2_d(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	vec2 du = 30.0 * f * f * (f * (f - 2.0) + 1.0);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	float k1 = b - a;
	float k2 = c - a;
	float k4 = a - b - c + d;
	return vec3(a + k1 * u.x + k2 * u.y + k4 * u.x * u.y,
			du * vec2(k1 + k4 * u.y, k2 + k4 * u.x));
}

// --- Anchor space ------------------------------------------------------------
// A point of anchor space (metres) is a point of the ground plane, given by
// its position along cam_right and cam_up. The camera never turns, so a
// ground point keeps the same anchor coordinates when the camera moves.
// On screen, anchor x goes right and anchor y goes UP (screen y goes down).

// The depth of the ground point at the screen centre.
float ref_depth() {
	return max((cam_origin.y - plane_height) / max(cam_back.y, 0.05), 0.5);
}

// Pixels per metre at this depth.
float ppm_at(float depth, vec2 res) {
	if (!cam_valid) {
		return res.y / view_height;
	}
	return res.y * 0.5 / (cam_tan_half_fov * depth);
}

// Screen pixel -> anchor space. depth = the depth of the ground point.
vec2 pix_to_anchor(vec2 pix, vec2 res, out float depth) {
	if (!cam_valid) {
		depth = 1.0;
		return vec2(pix.x - 0.5 * res.x, 0.5 * res.y - pix.y) * (view_height / res.y)
				+ view_origin;
	}
	vec2 ndc = vec2(pix.x / res.x * 2.0 - 1.0, 1.0 - pix.y / res.y * 2.0);
	// One unit of t along this ray is one metre of depth.
	vec3 d = cam_right * (ndc.x * cam_tan_half_fov * res.x / res.y)
			+ cam_up * (ndc.y * cam_tan_half_fov) - cam_back;
	float t = (plane_height - cam_origin.y) / min(d.y, -1e-4);
	t = clamp(t, 0.1, ref_depth() * 4.0); // Rays near the horizon.
	depth = t;
	vec3 p = cam_origin + d * t;
	return vec2(dot(p, cam_right), dot(p, cam_up));
}

// Anchor space -> screen pixel. depth = the depth of the ground point.
vec2 anchor_to_pix(vec2 a, vec2 res, out float depth) {
	if (!cam_valid) {
		depth = 1.0;
		vec2 d = (a - view_origin) * (res.y / view_height);
		return vec2(d.x + 0.5 * res.x, 0.5 * res.y - d.y);
	}
	// The ground point with these anchor coordinates.
	float s = (plane_height - a.x * cam_right.y - a.y * cam_up.y) / max(cam_back.y, 0.05);
	vec3 rel = a.x * cam_right + a.y * cam_up + s * cam_back - cam_origin;
	depth = max(-dot(rel, cam_back), 0.1);
	vec2 ndc = vec2(dot(rel, cam_right) / (res.x / res.y), dot(rel, cam_up))
			/ (depth * cam_tan_half_fov);
	return vec2((ndc.x + 1.0) * 0.5 * res.x, (1.0 - ndc.y) * 0.5 * res.y);
}

// --- Helpers ----------------------------------------------------------------

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

// Reads the screen at a position in pixels.
vec3 screen_at(vec2 pix, vec2 px, float lod) {
	vec2 uv = clamp(pix * px, vec2(0.0), vec2(1.0));
	return textureLod(screen_tex, uv, lod).rgb;
}

// The colour difference, relative to the light. In dark areas a small
// difference counts more (dark lamp post on a dark street).
float color_diff(vec3 a, vec3 b) {
	return distance(a, b) / (0.25 + max(luma(a), luma(b)));
}

// --- Dynamic capsules (characters and their shadows) ---------------------------

float median3(float a, float b, float c) {
	return max(min(a, b), min(max(a, b), c));
}

// The distance (pixels) from p to the outer edge of the nearest capsule
// (negative inside). index = that capsule.
float dyn_dist(vec2 p, vec2 res, out int index) {
	float best = 1e9;
	index = 0;
	for (int i = 0; i < 16; i++) {
		if (i >= dyn_count) {
			break;
		}
		vec2 a = dyn_seg[i].xy * res;
		vec2 ab = dyn_seg[i].zw * res - a;
		float h = clamp(dot(p - a, ab) / max(dot(ab, ab), 1e-4), 0.0, 1.0);
		float d = length(p - a - ab * h) - abs(dyn_radius[i]) * res.y * dynamic_pad;
		if (d < best) {
			best = d;
			index = i;
		}
	}
	return best;
}

// The background at p (mode 1): inside a character capsule, the screen
// just outside it. Inside a shadow capsule, the same, but only where the
// pixel is darker than the ground around it (a real shadow). The middle
// of 3 ground samples, so one dark line on the ground does not count.
// mode 0 and 2 = the real screen.
vec3 read_at(vec2 p, vec2 px, vec2 res, float lod, int mode) {
	vec3 c = screen_at(p, px, lod);
	if (mode != 1) {
		return c;
	}
	float margin = exp2(lod) + 1.0;
	for (int i = 0; i < 16; i++) {
		if (i >= dyn_count) {
			break;
		}
		vec2 a = dyn_seg[i].xy * res;
		vec2 ab = dyn_seg[i].zw * res - a;
		float r = abs(dyn_radius[i]) * res.y * dynamic_pad + margin;
		float h = clamp(dot(p - a, ab) / max(dot(ab, ab), 1e-4), 0.0, 1.0);
		vec2 q = a + ab * h;
		vec2 d = p - q;
		float l = length(d);
		if (l >= r) {
			continue;
		}
		vec2 n = normalize(vec2(-ab.y, ab.x) + vec2(1e-4, 0.0));
		vec3 ref = screen_at(q + (l > 1e-3 ? d / l : n) * r, px, lod);
		if (dyn_radius[i] < 0.0) {
			float lb = median3(luma(screen_at(q + n * r, px, lod)),
					luma(screen_at(q - n * r, px, lod)), luma(ref));
			float k = (lb - luma(c)) / (0.25 + lb);
			c = mix(c, ref, smoothstep(dynamic_threshold * 0.5, dynamic_threshold, k));
		} else {
			c = ref;
		}
	}
	return c;
}

// 1 = this pixel is a character or its shadow: inside a capsule, and
// different from the background next to it: the nearest point outside the
// capsule, and both sides of the capsule. A shadow capsule (negative
// radius) takes only pixels darker than the middle of the three.
float dyn_mask(vec2 p, vec2 px, vec2 res) {
	float m = 0.0;
	vec3 here = vec3(0.0);
	bool read = false;
	for (int i = 0; i < 16; i++) {
		if (i >= dyn_count) {
			break;
		}
		vec2 a = dyn_seg[i].xy * res;
		vec2 ab = dyn_seg[i].zw * res - a;
		float r = abs(dyn_radius[i]) * res.y;
		float h = clamp(dot(p - a, ab) / max(dot(ab, ab), 1e-4), 0.0, 1.0);
		vec2 q = a + ab * h;
		float cover = 1.0 - smoothstep(r, r * dynamic_pad, length(p - q));
		if (cover <= 0.0) {
			continue;
		}
		if (!read) {
			here = screen_at(p, px, 1.0);
			read = true;
		}
		vec2 n = normalize(vec2(-ab.y, ab.x) + vec2(1e-4, 0.0));
		float side = r * dynamic_pad + 3.0;
		vec3 c1 = screen_at(q + n * side, px, 1.0);
		vec3 c2 = screen_at(q - n * side, px, 1.0);
		vec2 out_d = p - q;
		vec3 c3 = screen_at(q + (length(out_d) > 1e-3 ? normalize(out_d) : n) * side, px, 1.0);
		float k;
		if (dyn_radius[i] < 0.0) {
			float l = luma(here);
			float lb = median3(luma(c1), luma(c2), luma(c3));
			k = (lb - l) / (0.25 + lb);
		} else {
			k = min(min(color_diff(here, c1), color_diff(here, c2)), color_diff(here, c3));
		}
		m = max(m, cover * smoothstep(dynamic_threshold * 0.5, dynamic_threshold, k));
	}
	return m;
}

vec3 soft_light(vec3 a, vec3 b) {
	return mix(2.0 * a * b + a * a * (1.0 - 2.0 * b),
			sqrt(a) * (2.0 * b - 1.0) + 2.0 * a * (1.0 - b),
			step(vec3(0.5), b));
}

// The swirl direction ON SCREEN at the anchor point a. The direction goes
// along the contour lines of a noise, so it turns around in closed loops.
vec2 swirl_dir(vec2 a, float t) {
	vec2 p = a / swirl_size + vec2(t, -0.7 * t);
	vec3 n1 = vnoise2_d(p);
	vec3 n2 = vnoise2_d(p * 2.03 + vec2(5.2, 1.3));
	vec2 grad = n1.yz + n2.yz;
	vec2 d = vec2(-grad.y, grad.x);
	d = vec2(d.x, -d.y); // Anchor y goes up, screen y goes down.
	return d / max(length(d), 1e-5);
}

// The direction of the swirl and the hatching at the anchor point a, as a
// "doubled angle" (a stroke that goes left is the same as a stroke that goes
// right). It changes over metres, so the shader computes it once for each
// pixel, not once for each stroke (a large saving).
vec2 flow2_at(vec2 a, float t) {
	vec2 s = swirl_dir(a, t);
	vec2 swirl2 = vec2(s.x * s.x - s.y * s.y, 2.0 * s.x * s.y);
	float h = radians(hatch_angle) * 2.0;
	return mix(vec2(cos(h), sin(h)), swirl2, swirl);
}

// The stroke direction on screen. flow2 comes from flow2_at(). gx and gy
// are the colour changes along screen x and y: the stroke turns along the
// edges of the image.
vec2 stroke_dir(vec2 flow2, vec3 gx, vec3 gy) {
	float e = dot(gx, gx);
	float f = dot(gx, gy);
	float g = dot(gy, gy);
	// Along the edge (perpendicular to the colour gradient).
	vec2 edge2 = vec2(g - e, -2.0 * f);
	float edge_len = length(edge2);
	float edge_w = follow_edges * smoothstep(0.0004, 0.006, edge_len);
	vec2 d2 = mix(flow2, edge2 / max(edge_len, 1e-6), edge_w);
	float ang = 0.5 * atan(d2.y, d2.x + 1e-6);
	return vec2(cos(ang), sin(ang));
}

// The canvas weave and bumps at the anchor point a, for a weave cell of
// "cell" metres.
float canvas_at(vec2 a, float cell) {
	vec2 gp = a / cell;
	return sin(gp.x * PI) * sin(gp.y * PI) + vnoise2(gp * 1.4) - 0.5;
}

// Paints one layer of strokes of width sm (metres). The grid is in anchor
// space, so the strokes stay on the world. The shape is tested on screen.
// weight: 1 = all strokes of the layer, 0 = none (octave fade).
// It keeps the two strokes with the highest priority that touch this
// pixel: top_* and sec_* (colour + alpha, and priority + paint height).
// fast = false (high quality): each stroke reads the image at its centre to
//   find its own direction (3 texture reads for each nearby stroke).
// fast = true (medium, low): each stroke uses the direction of the flow at
//   this pixel (dir_pix), and the projection is linear near the pixel (jac,
//   pix0). Only strokes that touch the pixel read the image (1 read). The
//   strokes bend along the flow.
void paint_layer(vec2 pix, vec2 a_pix, vec2 px, vec2 res, float ppm_ref, float sm,
		float weight, vec2 seed, vec2 shift, float prio_add, float density_flat,
		float density_detail, float layer_alpha, vec3 local, vec2 flow2,
		bool fast, vec2 dir_pix, mat2 jac, vec2 pix0, float ppm_pix, float pix_detail,
		int mode, inout vec4 top_c, inout vec2 top_ph, inout vec4 sec_c, inout vec2 sec_ph) {
	// The farthest that any stroke can reach from its centre (half length +
	// ragged edge + antialiasing), with a margin for the perspective.
	float reach_m = (0.5 * sm * stroke_length * (1.0 + 0.2 * stroke_jitter) + 0.125 * sm) * 1.05
			+ 1.5 / ppm_ref;
	// The cell is large enough that only the 3 x 3 cells around the pixel
	// can have a stroke that touches it.
	float cell = reach_m / (1.5 - CELL_JITTER);
	vec2 base = floor((a_pix + shift) / cell);
	float clip = mix(1.2, 0.15, edge_respect) / max(1.0 - paint_over, 0.01);

	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 id = base + vec2(float(i), float(j));
			vec4 r1 = hash42(id + seed);
			float r_fade = hash12(id + seed + vec2(77.7, 13.1));
			// Skip strokes that do not exist before any other work.
			if (r1.z >= density_detail || r_fade >= weight) {
				continue;
			}
			vec2 center_a = (id + 0.5 + (r1.xy - 0.5) * 2.0 * CELL_JITTER * stroke_jitter) * cell - shift;
			vec2 center;
			float w; // Stroke width on screen (pixels).
			if (fast) {
				center = pix0 + jac * (center_a - a_pix);
				w = sm * ppm_pix;
			} else {
				float depth_c;
				center = anchor_to_pix(center_a, res, depth_c);
				w = sm * ppm_at(depth_c, res);
			}
			float len = w * stroke_length;
			// Skip strokes that cannot touch this pixel, before any texture read.
			if (distance(pix, center) > 0.5 * len * (1.0 + 0.2 * stroke_jitter) + 0.125 * w + 1.0) {
				continue;
			}
			vec4 r2 = hash42(id + seed + vec2(19.19, 7.31));
			vec4 r3 = hash42(id + seed + vec2(3.71, 41.3));

			vec2 dir;
			float detail;
			if (fast) {
				dir = dir_pix;
				detail = pix_detail;
			} else {
				// The direction comes from a blurred image (stable).
				float lod = log2(max(w * 0.5, 1.0));
				float step_px = w * 0.6;
				vec3 c0 = read_at(center, px, res, lod, mode);
				vec3 gx = read_at(center + vec2(step_px, 0.0), px, res, lod, mode) - c0;
				vec3 gy = read_at(center + vec2(0.0, step_px), px, res, lod, mode) - c0;
				detail = smoothstep(0.05, 0.22, length(gx) + length(gy));
				dir = stroke_dir(flow2, gx, gy);
			}

			// Small strokes: few in flat areas, many where there is detail.
			// In fast mode "detail" is the detail at this pixel, so the
			// stroke fades softly (a hard test would cut the stroke).
			float density = mix(density_flat, density_detail, detail);
			float density_alpha = 1.0;
			if (density < 1.0) {
				if (fast) {
					density_alpha = smoothstep(-0.08, 0.08, density - r1.z);
					if (density_alpha <= 0.0) {
						continue;
					}
				} else if (r1.z >= density) {
					continue;
				}
			}

			float ang = (r1.w - 0.5) * 2.0 * angle_jitter;
			dir = vec2(dir.x * cos(ang) - dir.y * sin(ang), dir.x * sin(ang) + dir.y * cos(ang));
			if (r2.x < 0.5) {
				dir = -dir; // The thick start of the stroke is on a random side.
			}
			vec2 perp = vec2(-dir.y, dir.x);
			vec2 d = pix - center;
			float u = dot(d, dir);
			float v = dot(d, perp);

			float half_len = 0.5 * len * (1.0 + (r2.y - 0.5) * 0.4 * stroke_jitter);
			float half_w = 0.5 * w * (1.0 + (r2.z - 0.5) * 0.4 * stroke_jitter);
			float t01 = clamp(u / half_len * 0.5 + 0.5, 0.0, 1.0); // 0 = start, 1 = end
			float hw = half_w * mix(1.0, 0.7, t01 * t01); // The stroke gets thinner at the end.
			// Ragged edge (not in low quality).
			float rag = quality > 0 ? (vnoise1(u / w * 2.5 + r2.w * 31.0) - 0.5) * 0.25 * w : 0.0;
			float core = max(half_len - hw, 0.0);
			float dist = length(vec2(max(abs(u) - core, 0.0), v)) - hw - rag;
			float a = 1.0 - smoothstep(-0.75, 0.75, dist); // About 1.5 px of antialiasing.
			if (a <= 0.002) {
				continue;
			}

			// Bristles: lines along the stroke. At the dry end some leave gaps.
			float bristle = vnoise1(v / w * 4.5 + r3.w * 57.0);
			float dry = bristles * smoothstep(0.35, 1.0, t01);
			a *= 1.0 - dry * (1.0 - smoothstep(0.3, 0.55, bristle));
			// Octave fade: each stroke fades in over a short part of the zoom.
			if (weight < 0.999) {
				a *= smoothstep(0.0, 0.08, weight - r_fade);
			}
			// Dynamic layer: only strokes that start on a character or shadow.
			if (mode == 2) {
				a *= dyn_mask(center, px, res);
				if (a <= 0.002) {
					continue;
				}
			}
			// The colour of the stroke (from a nearly sharp image: clean colours,
			// thin things keep theirs). Read only for strokes that touch the pixel.
			vec3 c_stroke = read_at(center, px, res, log2(max(w * 0.2, 1.0)), mode);
			// The stroke does not paint over a very different colour.
			a *= layer_alpha * density_alpha * (1.0 - smoothstep(clip * 0.5, clip, color_diff(c_stroke, local)));
			if (a <= 0.002) {
				continue;
			}

			// Paint height: round across the stroke, a blob at the start.
			// It does not go down to 0 at the border, so the borders are
			// small steps, not deep grooves.
			float across = clamp(v / max(hw, 1e-3), -1.0, 1.0);
			float h = 0.5 + 0.5 * sqrt(1.0 - across * across);
			h *= 0.75 + 0.25 * mix(1.0, bristle, bristles);
			h += 0.3 * (1.0 - smoothstep(0.0, 0.25, t01));
			h *= 0.85 + 0.3 * r3.y;

			vec3 c = c_stroke * (1.0 + (r3.x - 0.5) * 2.0 * color_jitter);
			c += (r2.w - 0.5) * color_jitter * vec3(0.5, 0.0, -0.5); // Warmer or cooler.
			float p = r3.z + prio_add;

			if (p > top_ph.x) {
				sec_c = top_c;
				sec_ph = top_ph;
				top_c = vec4(c, a);
				top_ph = vec2(p, h);
			} else if (p > sec_ph.x) {
				sec_c = vec4(c, a);
				sec_ph = vec2(p, h);
			}
		}
	}
}

// Paints one octave: 1 or 2 layers of large strokes (quality), and a layer
// of small ones with the alpha fine_alpha (skipped when it is 0).
void paint_octave(vec2 pix, vec2 a_pix, vec2 px, vec2 res, float ppm_ref, float sm,
		float weight, vec2 seed, float coarse_alpha, float fine_alpha, vec3 local, vec2 flow2,
		bool fast, vec2 dir_pix, mat2 jac, vec2 pix0, float ppm_pix, float pix_detail,
		int mode, inout vec4 top_c, inout vec2 top_ph, inout vec4 sec_c, inout vec2 sec_ph) {
	paint_layer(pix, a_pix, px, res, ppm_ref, sm, weight, seed, vec2(0.0),
			0.0, 1.0, 1.0, coarse_alpha, local, flow2,
			fast, dir_pix, jac, pix0, ppm_pix, pix_detail, mode, top_c, top_ph, sec_c, sec_ph);
	if (quality > 0) {
		paint_layer(pix, a_pix, px, res, ppm_ref, sm, weight, seed + vec2(113.0, 71.0),
				vec2(0.5, 0.37) * sm * stroke_length, 0.0, 1.0, 1.0, coarse_alpha, local, flow2,
				fast, dir_pix, jac, pix0, ppm_pix, pix_detail, mode, top_c, top_ph, sec_c, sec_ph);
	}
	if (fine_alpha > 0.0) {
		paint_layer(pix, a_pix, px, res, ppm_ref, sm * 0.55, weight, seed + vec2(37.0, 191.0), vec2(0.0),
				1.0, fine_strokes * 0.25, fine_strokes, fine_alpha, local, flow2,
				fast, dir_pix, jac, pix0, ppm_pix, pix_detail, mode, top_c, top_ph, sec_c, sec_ph);
	}
}

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec2 res = 1.0 / px;
	vec2 pix = SCREEN_UV * res; // This pixel, in pixels.
	vec3 original = textureLod(screen_tex, SCREEN_UV, 0.0).rgb;

	float t = TIME * swirl_speed;
	float boil = boil_fps > 0.0 ? mod(floor(TIME * boil_fps), 61.0) : 0.0;
	vec2 seed = vec2(boil * 7.31, boil * 3.17);

	// --- Anchor space and the two octaves ---
	float depth_p;
	vec2 a_pix = pix_to_anchor(pix, res, depth_p);
	float ppm_pix = ppm_at(depth_p, res);
	float ppm_ref = cam_valid ? ppm_at(ref_depth(), res) : res.y / view_height;
	// The stroke width (metres) that gives brush_size on screen at the centre.
	// Screen mode: a fixed size in metres, so the strokes zoom with the image.
	float s_want = cam_valid ? brush_size * res.y / ppm_ref : brush_size * ref_view_height;
	// The pixels per metre for the size of the stroke grid cells. It must not
	// change with the zoom in screen mode, or the grid changes and all the
	// strokes jump during a zoom. 2x the default view height gives a margin
	// that is large enough for the zoom-out range.
	float ppm_grid = cam_valid ? ppm_ref : res.y / (2.0 * ref_view_height);
	float level = log2(s_want);
	float s_a = exp2(floor(level));
	float s_b = s_a * 2.0;
	// The octave fade: during the fade, both octaves are painted (2x work).
	// Lower quality: a shorter fade (low: an instant switch).
	float fade_half = quality == 2 ? 0.15 : (quality == 1 ? 0.05 : 0.0);
	float weight_b = fade_half > 0.0
			? smoothstep(0.5 - fade_half, 0.5 + fade_half, fract(level))
			: step(0.5, fract(level));
	if (!cam_valid) {
		// No zoom in screen space: one octave with the exact size.
		s_a = s_want;
		weight_b = 0.0;
	}
	float weight_a = 1.0 - weight_b;

	float w = max(s_want * ppm_pix, 2.0); // Large stroke width here, in pixels.
	// The "nearly sharp" mip level: 0 at 1080p, 1 at 4K (the same part of the
	// screen). Not more: Godot blurs the 2D screen mipmaps with a Gaussian, so
	// level 1 at 1080p already mixes a bright outline into a thin dark body.
	float lod_fine = log2(max(res.y / 1080.0, 1.0)) + soften;

	// --- Direction and edges at this pixel ---
	float lod_c = log2(max(w * 0.5, 1.0));
	float sp = w * 0.6;
	// The nearly sharp colour of this pixel. Strokes of a very different
	// colour do not paint here, so thin things (lamp posts, people) stay.
	// Dynamic layer: is a character or shadow capsule near enough to touch
	// the strokes of this pixel? If not, all reads are the plain screen.
	int dyn_i = 0;
	float dyn_d = (dynamic_paint > 0.0 && dyn_count > 0) ? dyn_dist(pix, res, dyn_i) : 1e9;
	bool near = dyn_d < w * stroke_length * 1.5 + 8.0;
	int bg_mode = near ? 1 : 0;
	vec3 local = read_at(pix, px, res, lod_fine, bg_mode);
	vec3 gx = read_at(pix + vec2(sp, 0.0), px, res, lod_c, bg_mode) - read_at(pix - vec2(sp, 0.0), px, res, lod_c, bg_mode);
	vec3 gy = read_at(pix + vec2(0.0, sp), px, res, lod_c, bg_mode) - read_at(pix - vec2(0.0, sp), px, res, lod_c, bg_mode);
	float edge_mag = length(gx) + length(gy);
	vec2 flow2 = flow2_at(a_pix, t);
	vec2 dir_p = stroke_dir(flow2, gx * 0.5, gy * 0.5);
	// Small detail: the sharp colour is far from the blurred colour.
	float small_detail = smoothstep(0.08, 0.25, color_diff(local, read_at(pix, px, res, lod_c, bg_mode)));
	float coarse_alpha = 1.0 - detail_keep * small_detail;
	// Small strokes only near detail or edges (not on flat ground), and not
	// in low quality. They fade out softly toward flat ground.
	float fine_alpha = (fine_strokes > 0.0 && quality > 0)
			? max(smoothstep(0.02, 0.06, edge_mag), small_detail) : 0.0;
	// Fast mode (medium, low): the direction of all strokes comes from this
	// pixel, and the projection is linear near this pixel.
	bool fast = quality < 2;
	float pix_detail = max(smoothstep(0.1, 0.44, edge_mag), small_detail);
	mat2 jac = mat2(1.0);
	vec2 pix0 = pix;
	if (fast) {
		float dd;
		pix0 = anchor_to_pix(a_pix, res, dd);
		jac = mat2((anchor_to_pix(a_pix + vec2(0.05, 0.0), res, dd) - pix0) / 0.05,
				(anchor_to_pix(a_pix + vec2(0.0, 0.05), res, dd) - pix0) / 0.05);
	}

	// --- 1. Underpainting: smear along the stroke direction ---
	// Colour weights fall off with the colour difference, so the smear
	// does not cross edges. The streak lines are in anchor space.
	vec3 under = local;
	float wsum = 1.0;
	float edge_stop = 12.0 * (1.0 - smear_cross_edges);
	float len_u = w * stroke_length * 0.5 * underpaint_smear;
	vec2 sa = vec2(1.0 / (s_a * 0.3));
	vec2 sb = vec2(1.0 / (s_b * 0.3));
	// The second octave only when it is visible (it is 0 most of the time).
	bool two = weight_b > 0.0;
	float streak = two ? mix(vnoise2(a_pix * sa), vnoise2(a_pix * sb), weight_b) : vnoise2(a_pix * sa);
	// Samples on each side: high 3, medium 2, low 1.
	int steps = quality + 1;
	for (int k = 1; k <= steps; k++) {
		float o = float(k) / float(steps) * len_u;
		float kw = 1.0 - float(k) / float(steps) * 0.6;
		vec2 off = dir_p * o;
		vec3 ca = read_at(pix + off, px, res, lod_fine, bg_mode);
		vec3 cb = read_at(pix - off, px, res, lod_fine, bg_mode);
		float wa = kw * exp(-dot(ca - local, ca - local) * edge_stop);
		float wb = kw * exp(-dot(cb - local, cb - local) * edge_stop);
		under += ca * wa + cb * wb;
		wsum += wa + wb;
		vec2 off_a = vec2(off.x, -off.y) / ppm_pix;
		float s_oct_a = vnoise2((a_pix + off_a) * sa) + vnoise2((a_pix - off_a) * sa);
		streak += !two ? s_oct_a : mix(s_oct_a,
				vnoise2((a_pix + off_a) * sb) + vnoise2((a_pix - off_a) * sb), weight_b);
	}
	under /= wsum;
	// Lines along the smear. The average of fewer samples has more contrast,
	// so the gain goes with sqrt(samples): the same look as 7 samples.
	float n_streak = float(1 + 2 * steps);
	streak = clamp((streak / n_streak - 0.5) * 2.5 * sqrt(n_streak / 7.0) + 0.5, 0.0, 1.0);
	float under_h = 0.25 + 0.35 * streak;

	// --- The painted layer under everything (wash) ---
	// Large swirls of two mood colours, on the world, with the streaks of
	// the smear. It colours the underpainting (between the strokes), and a
	// little of everything at the end.
	vec3 wash = vec3(0.0);
	if (backdrop_amount > 0.0) {
		vec2 wp = a_pix / (swirl_size * 1.3);
		float band = 0.65 * vnoise2(wp) + 0.35 * vnoise2(wp * 2.1 + 4.7);
		wash = mix(backdrop_a, backdrop_b, smoothstep(0.35, 0.65, band + (streak - 0.5) * 0.35));
		float l_under = luma(under);
		// "Colour" blend: the hue of the wash with the light of the image,
		// so it also shows in dark rooms (soft light alone does not).
		vec3 tinted = wash * min(l_under / max(luma(wash), 0.05), 2.0);
		under = mix(under, mix(soft_light(under, wash), tinted, 0.5), backdrop_amount);
	}

	// --- 2. Strokes ---
	vec4 top_c = vec4(0.0);
	vec2 top_ph = vec2(-1.0, 0.0);
	vec4 sec_c = vec4(0.0);
	vec2 sec_ph = vec2(-1.0, 0.0);
	if (weight_a > 0.0) {
		paint_octave(pix, a_pix, px, res, ppm_grid, s_a, weight_a, seed, coarse_alpha, fine_alpha,
				local, flow2, fast, dir_p, jac, pix0, ppm_pix, pix_detail, bg_mode, top_c, top_ph, sec_c, sec_ph);
	}
	if (weight_b > 0.0) {
		paint_octave(pix, a_pix, px, res, ppm_grid, s_b, weight_b, seed + vec2(503.0, 307.0), coarse_alpha,
				fine_alpha, local, flow2, fast, dir_p, jac, pix0, ppm_pix, pix_detail,
				bg_mode, top_c, top_ph, sec_c, sec_ph);
	}

	vec3 col = mix(under, sec_c.rgb, sec_c.a);
	float height = mix(under_h, sec_ph.y, sec_c.a);
	col = mix(col, top_c.rgb, top_c.a);
	height = mix(height, top_ph.y, top_c.a);
	if (backdrop_amount > 0.0) {
		col = mix(col, soft_light(clamp(col, 0.0, 1.0), wash), backdrop_amount * 0.35);
	}

	// --- Dynamic layer: characters and shadows, over the background ---
	float line_edge = edge_mag;
	if (near && dyn_d < w * stroke_length) {
		vec3 raw = screen_at(pix, px, lod_fine);
		float m = dyn_mask(pix, px, res) * dynamic_paint;
		// The stroke grid and the swirls move with the character (the feet).
		float dd;
		vec2 shift = -pix_to_anchor(dyn_seg[dyn_i].xy * res, res, dd);
		vec2 flow_d = flow2_at(a_pix + shift, t);
		vec3 rgx = screen_at(pix + vec2(sp, 0.0), px, lod_c) - screen_at(pix - vec2(sp, 0.0), px, lod_c);
		vec3 rgy = screen_at(pix + vec2(0.0, sp), px, lod_c) - screen_at(pix - vec2(0.0, sp), px, lod_c);
		vec2 dir_d = stroke_dir(flow_d, rgx * 0.5, rgy * 0.5);
		float s_d = s_a * dynamic_brush;
		vec4 dt_c = vec4(0.0);
		vec2 dt_ph = vec2(-1.0, 0.0);
		vec4 ds_c = vec4(0.0);
		vec2 ds_ph = vec2(-1.0, 0.0);
		paint_layer(pix, a_pix, px, res, ppm_grid, s_d, 1.0, seed + vec2(911.0, 433.0), shift,
				0.0, 1.0, 1.0, 1.0, raw, flow_d, fast, dir_d, jac, pix0, ppm_pix, 1.0,
				2, dt_c, dt_ph, ds_c, ds_ph);
		paint_layer(pix, a_pix, px, res, ppm_grid, s_d, 1.0, seed + vec2(257.0, 619.0),
				shift + vec2(0.5, 0.37) * s_d * stroke_length, 0.0, 1.0, 1.0, 1.0, raw, flow_d,
				fast, dir_d, jac, pix0, ppm_pix, 1.0, 2, dt_c, dt_ph, ds_c, ds_ph);
		// Under the strokes: the real colour of the character or shadow.
		col = mix(col, raw, m);
		height = mix(height, 0.4, m);
		col = mix(col, ds_c.rgb, ds_c.a * dynamic_paint);
		height = mix(height, ds_ph.y, ds_c.a * dynamic_paint);
		col = mix(col, dt_c.rgb, dt_c.a * dynamic_paint);
		height = mix(height, dt_ph.y, dt_c.a * dynamic_paint);
		// Outlines of the character come from the real screen.
		line_edge = mix(edge_mag, length(rgx) + length(rgy), m);
	}

	// --- 3. Outlines, broken like a brush line ---
	float line = smoothstep(outline_threshold, outline_threshold * 2.5, line_edge) * outline;
	line *= 0.55 + 0.45 * streak;
	col = mix(col, outline_color, line);

	// --- Colour ---
	col = clamp(col, 0.0, 1.0);
	float l = luma(col);
	col = clamp(mix(vec3(l), col, saturation), 0.0, 1.0);
	if (value_steps > 0.5) {
		// Soft steps around the centre of each band, so darks do not become black.
		float x = l * value_steps - 0.5;
		float s = 0.5 * max(step_softness, 0.01);
		float lq = (floor(x) + smoothstep(0.5 - s, 0.5 + s, fract(x)) + 0.5) / value_steps;
		col = clamp(col * min(lq / max(l, 1e-3), 3.0), 0.0, 1.0);
		l = luma(col);
	}
	vec3 tone = mix(shadow_color, light_color, smoothstep(0.15, 0.75, l));
	col = mix(col, soft_light(col, tone), complement);

	// --- Light on the paint relief, and the canvas (on the world too) ---
	float grain = canvas_at(a_pix, s_a * 0.25);
	if (two) {
		grain = mix(grain, canvas_at(a_pix, s_b * 0.25), weight_b);
	}
	height += canvas_grain * 0.04 * grain;
	// Height change over half a stroke width, so the relief has the same
	// look at all resolutions. Screen mode: the stroke width at the default
	// zoom, so the relief does not get stronger when the camera zooms in.
	// Fine derivatives (one value for each pixel): the coarse ones are one
	// value for each 2 x 2 pixel block, which made a pattern of small stripes.
	float w_relief = cam_valid ? w : max(brush_size * res.y, 2.0);
	vec2 slope = vec2(dFdxFine(height), dFdyFine(height)) * w_relief * 0.5;
	slope *= min(1.0, 1.2 / max(length(slope), 1e-4)); // No spikes at stroke borders.
	slope *= impasto;
	float la = radians(light_angle);
	vec3 ldir = normalize(vec3(cos(la), sin(la), 1.2));
	// Not normalized on purpose: the shade is linear in the slope, so on
	// average the image does not get darker. 1.0 on a flat surface.
	// A narrow range and no specular highlight: wide light changes between
	// neighbour pixels flicker (see impasto).
	float diffuse = clamp(1.0 - dot(slope, ldir.xy) / ldir.z, 0.8, 1.2);
	col = col * diffuse;
	// Canvas colour: a little lighter and darker in the weave.
	if (quality > 0) {
		float tint = vnoise2(a_pix / (s_a * 0.36));
		if (two) {
			tint = mix(tint, vnoise2(a_pix / (s_b * 0.36)), weight_b);
		}
		col *= 1.0 + canvas_grain * 0.08 * (tint - 0.5);
	}

	vec3 result = mix(original, clamp(col, 0.0, 1.0), intensity);
	if (dynamic_debug && dyn_count > 0) {
		int k;
		result = mix(result, vec3(0.0, 0.4, 1.0), 0.35 * step(dyn_dist(pix, res, k), 0.0));
		result = mix(result, vec3(1.0, 0.0, 0.0), 0.6 * dyn_mask(pix, px, res));
	}
	COLOR = vec4(result, COLOR.a);
}
