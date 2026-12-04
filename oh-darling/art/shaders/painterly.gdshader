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
//    (the view plane and the quality). Do not set them by hand.
//
//  HOW IT WORKS (one pass, no extra viewport)
//    1. Underpainting: the image is smeared along the stroke direction.
//    2. Strokes: layers of single brush strokes on a jittered grid
//       (large strokes everywhere, small strokes only where there is detail).
//       Each stroke takes ONE colour from its centre, and turns with the
//       edges of the image and with a swirl field.
//    3. Outlines, colour (saturation, value steps, warm lights and cool
//       shadows), then light on the paint relief and the canvas grain.
//
//  THE STROKES LIVE ON THE VIEW PLANE (screen space)
//    The strokes are a flat 2D painting over the 3D image. The pattern lives
//    on the view plane of the camera, in metres: painterly_camera.gd sends
//    view_origin (where the camera looks, in metres along its right and up
//    axes) and view_height (the height of the view, in metres).
//      - Pan: the pattern moves with the image. The camera is orthographic
//        and never turns, so this is exact at every depth.
//      - Zoom: the strokes have a fixed size in metres, so they grow and
//        shrink with the image. brush_size is their size on screen when
//        view_height = ref_view_height (the default zoom).
//    The old mode "strokes on the ground" (anchor_to_world, two stroke
//    octaves that fade during a zoom) was removed on 2026-12-04 to make the
//    shader faster. It is in the Git history (commit ca888cd).
//
//  SIZES DO NOT DEPEND ON THE RESOLUTION
//    brush_size is a part of the SCREEN HEIGHT (0.01 = 1%). The direction
//    of a stroke comes from a mipmap level that matches the stroke size, so
//    the strokes do not flicker.
//
//  QUALITY (uniform "quality", set by painterly_camera.gd)
//    The GPU times are in D39 of documents/decisions.md.
//      0 low (default): 1 layer of large strokes, and small strokes near
//               detail. All strokes take the direction of the pixel ("fast"
//               mode: they bend along the flow).
//      1 medium: + a second layer of large strokes, ragged stroke edges,
//               canvas colour, a longer smear.
//      2 high:  + each stroke finds its own direction (3 texture reads for
//               each stroke near the pixel). This is the most expensive part.
//
//  WHAT MAKES IT FAST (keep these when you change it)
//    - Few texture reads for each pixel before the strokes: 1 sharp colour,
//      3 blurred reads in a triangle (edges, direction and the blurred colour
//      together), 2 for the smear (low). The original image is read only
//      while the mood fades (intensity < 1).
//    - A stroke is tested in this order, so the cheap tests come first:
//      it exists (density) -> it is near (circle) -> the pixel is in its box
//      -> the shape. Only strokes that touch the pixel read the screen.
//    - The direction of a pixel is computed once, without atan/cos/sin.
//
//  RULES
//    - It ends with COLOR = vec4(..., COLOR.a), so the mood fade works.
//    - The loops have a fixed size. Strokes that cannot touch the pixel are
//      skipped before any texture read.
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
// The size of one swirl on the view plane, in metres.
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

group_uniforms motion;
// The strokes change this many times per second (hand-drawn "boil"). 0 = still.
uniform float boil_fps : hint_range(0.0, 12.0) = 0.0;
group_uniforms;

// Set every frame by painterly_camera.gd. Do not set them by hand.
group_uniforms camera;
// 0 = low, 1 = medium, 2 = high. See QUALITY in the banner.
uniform int quality = 0;
// The view plane of the camera: the point at the screen centre (metres,
// along the camera right and up axes), the view height now, and the view
// height at the default zoom.
uniform vec2 view_origin = vec2(0.0);
uniform float view_height = 10.0;
uniform float ref_view_height = 10.0;
group_uniforms;

// Baked tiles (D41). Set by paint_bake.gd. Do not set them by hand.
// A tile is a square of the view plane that was painted before, with this
// shader, and saved. A pixel with a tile shows the tile and skips all the
// work below. Pixels in a "live" rectangle (characters, usable objects) and
// pixels without a tile are painted as before.
group_uniforms bake;
uniform bool bake_on = false;
// One layer for each tile in the cache. Alpha 0 = not baked (the void).
uniform sampler2DArray bake_tiles : repeat_disable, filter_linear;
// The side of a tile on the view plane, in metres.
uniform float bake_tile_size = 10.0;
// A window of 8 x 6 tiles around the camera: the tile index of its corner,
// and the cache layer of each tile (-1 = no tile).
uniform ivec2 bake_window_origin = ivec2(0);
uniform int bake_layers[48];
// Screen rectangles (uv: min x, min y, max x, max y) that are always live.
uniform int bake_rect_count = 0;
uniform vec4 bake_rects[24];
// The width of the soft border of a live rectangle, as a part of the
// screen height. Inside it, the live paint and the tile are mixed.
uniform float bake_blend : hint_range(0.001, 0.1) = 0.03;
// 1 = show the baked pixels in green (test).
uniform float bake_debug = 0.0;
// The screen height (pixels) for the stroke grid. 0 = this screen. The bake
// uses the height of the game screen, so the baked strokes are in the same
// places as the live strokes.
uniform float grid_res_y = 0.0;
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

// --- Helpers ----------------------------------------------------------------
// "Anchor space" is the view plane in metres. Anchor x goes right and
// anchor y goes UP (screen y goes down). With ppm = pixels per metre =
// res.y / view_height, the screen pixel p is the anchor point
// (p.x - res.x / 2, res.y / 2 - p.y) / ppm + view_origin.
// So an anchor offset d is the screen offset (d.x, -d.y) * ppm.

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
// pixel, not once for each stroke.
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
	// Half of the doubled angle, without atan/cos/sin: the half angle of the
	// unit vector n has the direction of n + (1, 0).
	vec2 n = d2 / max(length(d2), 1e-6);
	vec2 h = vec2(n.x + 1.0, n.y);
	float h_len = length(h);
	return h_len > 1e-4 ? h / h_len : vec2(0.0, 1.0);
}

// The canvas weave and bumps at the anchor point a, for a weave cell of
// "cell" metres.
float canvas_at(vec2 a, float cell) {
	vec2 gp = a / cell;
	return sin(gp.x * PI) * sin(gp.y * PI) + vnoise2(gp * 1.4) - 0.5;
}

// Paints one layer of strokes of width sm (metres). The grid is in anchor
// space, so the strokes move with the image.
// It keeps the two strokes with the highest priority that touch this
// pixel: top_* and sec_* (colour + alpha, and priority + paint height).
// fast = true (low, medium): each stroke uses the direction of the flow at
//   this pixel (dir_pix). The strokes bend along the flow.
// fast = false (high): each stroke reads the image at its centre to find its
//   own direction (3 texture reads for each stroke near the pixel).
// In both modes, only strokes that touch the pixel read their colour (1 read).
void paint_layer(vec2 pix, vec2 a_pix, vec2 px, float ppm, float ppm_grid, float sm,
		vec2 seed, vec2 shift, float prio_add, float density_flat,
		float density_detail, float layer_alpha, vec3 local, vec2 flow2,
		bool fast, vec2 dir_pix, float pix_detail,
		inout vec4 top_c, inout vec2 top_ph, inout vec4 sec_c, inout vec2 sec_ph) {
	// The farthest that any stroke can reach from its centre (half length +
	// ragged edge + antialiasing), with a small margin. ppm_grid does not
	// change with the zoom, so the grid does not jump during a zoom.
	float reach_m = (0.5 * sm * stroke_length * (1.0 + 0.2 * stroke_jitter) + 0.125 * sm) * 1.05
			+ 1.5 / ppm_grid;
	// The cell is large enough that only the 3 x 3 cells around the pixel
	// can have a stroke that touches it.
	float cell = reach_m / (1.5 - CELL_JITTER);
	vec2 base = floor((a_pix + shift) / cell);
	float clip = mix(1.2, 0.15, edge_respect) / max(1.0 - paint_over, 0.01);

	// The same for all the strokes of the layer (in pixels).
	float w = sm * ppm; // Stroke width.
	float len = w * stroke_length;
	float rag_max = quality > 0 ? 0.125 * w : 0.0;
	float half_len_max = 0.5 * len * (1.0 + 0.2 * stroke_jitter);
	float half_w_max = 0.5 * w * (1.0 + 0.2 * stroke_jitter);
	float reach_px = half_len_max + 0.125 * w + 1.0;
	float reach_px2 = reach_px * reach_px;
	vec2 to_pix = vec2(ppm, -ppm); // Anchor offset -> screen offset.
	float lod_stroke = log2(max(w * 0.2, 1.0));
	// Fast mode: the density at this pixel is known, so strokes that cannot
	// exist here are skipped before any other work.
	float density_fast = mix(density_flat, density_detail, pix_detail);
	float r_max = fast ? min(density_fast + 0.08, density_detail) : density_detail;

	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 id = base + vec2(float(i), float(j));
			vec4 r1 = hash42(id + seed);
			// Skip strokes that do not exist, before any other work.
			if (r1.z >= r_max) {
				continue;
			}
			vec2 center_a = (id + 0.5 + (r1.xy - 0.5) * 2.0 * CELL_JITTER * stroke_jitter) * cell - shift;
			vec2 d = (a_pix - center_a) * to_pix; // From the stroke centre to this pixel.
			// Skip strokes that cannot touch this pixel, before any texture read.
			if (dot(d, d) > reach_px2) {
				continue;
			}
			vec2 center = pix - d;

			vec2 dir;
			float density_alpha = 1.0;
			if (fast) {
				dir = dir_pix;
				// Small strokes: the stroke fades softly with the density at
				// this pixel (a hard test would cut the stroke).
				if (density_fast < 1.0) {
					density_alpha = smoothstep(-0.08, 0.08, density_fast - r1.z);
				}
			} else {
				// The direction comes from a blurred image (stable).
				float lod = log2(max(w * 0.5, 1.0));
				float step_px = w * 0.6;
				vec3 c0 = screen_at(center, px, lod);
				vec3 gx = screen_at(center + vec2(step_px, 0.0), px, lod) - c0;
				vec3 gy = screen_at(center + vec2(0.0, step_px), px, lod) - c0;
				float detail = smoothstep(0.05, 0.22, length(gx) + length(gy));
				// Small strokes: few in flat areas, many where there is detail.
				if (r1.z >= mix(density_flat, density_detail, detail)) {
					continue;
				}
				dir = stroke_dir(flow2, gx, gy);
			}

			float ang = (r1.w - 0.5) * 2.0 * angle_jitter;
			float ca = cos(ang);
			float sa = sin(ang);
			dir = vec2(dir.x * ca - dir.y * sa, dir.x * sa + dir.y * ca);
			vec2 perp = vec2(-dir.y, dir.x);
			float u = dot(d, dir);
			float v = dot(d, perp);
			// Skip strokes when the pixel is out of their box, before the
			// other hashes. The random flip below does not change |u| and |v|.
			if (abs(u) > half_len_max + rag_max + 0.75 || abs(v) > half_w_max + rag_max + 0.75) {
				continue;
			}
			vec4 r2 = hash42(id + seed + vec2(19.19, 7.31));
			vec4 r3 = hash42(id + seed + vec2(3.71, 41.3));
			if (r2.x < 0.5) {
				// The thick start of the stroke is on a random side.
				u = -u;
				v = -v;
			}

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
			a *= (1.0 - dry * (1.0 - smoothstep(0.3, 0.55, bristle))) * layer_alpha * density_alpha;
			if (a <= 0.002) {
				continue;
			}
			// The colour of the stroke (from a nearly sharp image: clean colours,
			// thin things keep theirs). Read only for strokes that touch the pixel.
			vec3 c_stroke = screen_at(center, px, lod_stroke);
			// The stroke does not paint over a very different colour.
			a *= 1.0 - smoothstep(clip * 0.5, clip, color_diff(c_stroke, local));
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

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec2 res = 1.0 / px;
	vec2 pix = SCREEN_UV * res; // This pixel, in pixels.

	float t = TIME * swirl_speed;
	float boil = boil_fps > 0.0 ? mod(floor(TIME * boil_fps), 61.0) : 0.0;
	vec2 seed = vec2(boil * 7.31, boil * 3.17);

	// --- Anchor space (see Helpers) ---
	float ppm = res.y / view_height; // Pixels per metre now.
	vec2 a_pix = vec2(pix.x - 0.5 * res.x, 0.5 * res.y - pix.y) / ppm + view_origin;
	// The large stroke width in metres: brush_size on screen at the default zoom.
	float s_a = brush_size * ref_view_height;
	// The pixels per metre for the size of the stroke grid cells. It must not
	// change with the zoom, or the grid changes and all the strokes jump
	// during a zoom. 2x the default view height gives a margin that is large
	// enough for the zoom-out range.
	float ppm_grid = (grid_res_y > 0.0 ? grid_res_y : res.y) / (2.0 * ref_view_height);

	// --- Baked tile (D41): show it, and skip the rest ---
	// live_w: 1 = paint this pixel live, 0 = show the baked tile. Between
	// the two (the border of a live rectangle), both are mixed, so the
	// border does not show.
	// The 4 pixels of each 2 x 2 block get the same live_w: the relief light
	// (dFdx) needs the paint height of the neighbour pixels in the block.
	// (A shader cannot use "return" in fragment(), so the live work is in the
	// block "if (live_w > 0.0)" below.)
	float live_w = 1.0;
	vec3 baked_rgb = vec3(0.0);
	if (bake_on) {
		vec2 to_block = floor(FRAGCOORD.xy * 0.5) * 2.0 + 1.0 - FRAGCOORD.xy;
		to_block.y *= sign(dFdy(SCREEN_UV.y)); // The frame buffer y can be flipped.
		vec2 pix_b = pix + to_block; // The centre of the block.
		vec2 a_b = vec2(pix_b.x - 0.5 * res.x, 0.5 * res.y - pix_b.y) / ppm + view_origin;
		vec2 tile_b = floor(a_b / bake_tile_size);
		ivec2 ti = ivec2(tile_b) - bake_window_origin;
		if (ti.x >= 0 && ti.x < 8 && ti.y >= 0 && ti.y < 6) {
			int layer = bake_layers[ti.y * 8 + ti.x];
			if (layer >= 0) {
				vec2 f_b = a_b / bake_tile_size - tile_b;
				if (texture(bake_tiles, vec3(f_b.x, 1.0 - f_b.y, float(layer))).a > 0.999) {
					vec2 f = clamp(a_pix / bake_tile_size - tile_b, vec2(0.0), vec2(1.0));
					// Next to a hole (alpha 0, black), the texture filter mixes
					// some black into the colour. Dividing by alpha removes it.
					vec4 baked = texture(bake_tiles, vec3(f.x, 1.0 - f.y, float(layer)));
					baked_rgb = baked.rgb / max(baked.a, 0.25);
					baked_rgb = mix(baked_rgb, vec3(0.0, 1.0, 0.0), bake_debug * 0.35);
					// Inside a live rectangle: 0 at its border, 1 after bake_blend.
					live_w = 0.0;
					vec2 uv_b = pix_b * px;
					for (int i = 0; i < bake_rect_count; i++) {
						vec4 r = bake_rects[i];
						vec2 d = min(uv_b - r.xy, r.zw - uv_b) * res;
						live_w = max(live_w, clamp(min(d.x, d.y) / (bake_blend * res.y), 0.0, 1.0));
					}
					live_w = smoothstep(0.0, 1.0, live_w);
				}
			}
		}
	}
	if (live_w > 0.0) {

	float w = max(s_a * ppm, 2.0); // Large stroke width here, in pixels.
	// The "nearly sharp" mip level: 0 at 1080p, 1 at 4K (the same part of the
	// screen). Not more: Godot blurs the 2D screen mipmaps with a Gaussian, so
	// level 1 at 1080p already mixes a bright outline into a thin dark body.
	float lod_fine = log2(max(res.y / 1080.0, 1.0)) + soften;

	// --- Direction and edges at this pixel ---
	// The nearly sharp colour of this pixel. Strokes of a very different
	// colour do not paint here, so thin things (lamp posts, people) stay.
	vec3 local = screen_at(pix, px, lod_fine);
	// Three blurred reads in a triangle around the pixel (radius sp). They
	// give the colour change along x and y (least squares; gx and gy are the
	// change over 2 * sp, like a central difference) and the blurred colour.
	float lod_c = log2(max(w * 0.5, 1.0));
	float sp = w * 0.6;
	vec3 t1 = screen_at(pix + vec2(0.0, sp), px, lod_c);
	vec3 t2 = screen_at(pix + vec2(-0.866, -0.5) * sp, px, lod_c);
	vec3 t3 = screen_at(pix + vec2(0.866, -0.5) * sp, px, lod_c);
	vec3 gx = 1.1547 * (t3 - t2);
	vec3 gy = 1.3333 * (t1 - 0.5 * (t2 + t3));
	vec3 blurred = (t1 + t2 + t3) * (1.0 / 3.0);
	float edge_mag = length(gx) + length(gy);
	vec2 flow2 = flow2_at(a_pix, t);
	vec2 dir_p = stroke_dir(flow2, gx * 0.5, gy * 0.5);
	// Small detail: the sharp colour is far from the blurred colour.
	float small_detail = smoothstep(0.08, 0.25, color_diff(local, blurred));
	float coarse_alpha = 1.0 - detail_keep * small_detail;
	// Small strokes only near detail or edges (not on flat ground). They fade
	// out softly toward flat ground.
	float fine_alpha = fine_strokes > 0.0 ? max(smoothstep(0.02, 0.06, edge_mag), small_detail) : 0.0;
	bool fast = quality < 2;
	float pix_detail = max(smoothstep(0.1, 0.44, edge_mag), small_detail);

	// --- 1. Underpainting: smear along the stroke direction ---
	// Colour weights fall off with the colour difference, so the smear
	// does not cross edges. The streak lines are in anchor space.
	vec3 under = local;
	float wsum = 1.0;
	float edge_stop = 12.0 * (1.0 - smear_cross_edges);
	float len_u = w * stroke_length * 0.5 * underpaint_smear;
	vec2 sa = vec2(1.0 / (s_a * 0.3));
	float streak = vnoise2(a_pix * sa);
	// Samples on each side: high 3, medium 2, low 1.
	int steps = quality + 1;
	for (int k = 1; k <= steps; k++) {
		float o = float(k) / float(steps) * len_u;
		float kw = 1.0 - float(k) / float(steps) * 0.6;
		vec2 off = dir_p * o;
		vec3 ca = screen_at(pix + off, px, lod_fine);
		vec3 cb = screen_at(pix - off, px, lod_fine);
		float wa = kw * exp(-dot(ca - local, ca - local) * edge_stop);
		float wb = kw * exp(-dot(cb - local, cb - local) * edge_stop);
		under += ca * wa + cb * wb;
		wsum += wa + wb;
		vec2 off_a = vec2(off.x, -off.y) / ppm;
		streak += vnoise2((a_pix + off_a) * sa) + vnoise2((a_pix - off_a) * sa);
	}
	under /= wsum;
	// Lines along the smear. The average of fewer samples has more contrast,
	// so the gain goes with sqrt(samples): the same look as 7 samples.
	float n_streak = float(1 + 2 * steps);
	streak = clamp((streak / n_streak - 0.5) * 2.5 * sqrt(n_streak / 7.0) + 0.5, 0.0, 1.0);
	float under_h = 0.25 + 0.35 * streak;

	// --- The painted layer under everything (wash) ---
	// Large swirls of two mood colours, with the streaks of the smear. It
	// colours the underpainting (between the strokes), and a little of
	// everything at the end.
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
	// Large strokes (all qualities).
	paint_layer(pix, a_pix, px, ppm, ppm_grid, s_a, seed, vec2(0.0),
			0.0, 1.0, 1.0, coarse_alpha, local, flow2,
			fast, dir_p, pix_detail, top_c, top_ph, sec_c, sec_ph);
	// A second layer of large strokes, shifted (medium and high).
	if (quality > 0) {
		paint_layer(pix, a_pix, px, ppm, ppm_grid, s_a, seed + vec2(113.0, 71.0),
				vec2(0.5, 0.37) * s_a * stroke_length, 0.0, 1.0, 1.0, coarse_alpha, local, flow2,
				fast, dir_p, pix_detail, top_c, top_ph, sec_c, sec_ph);
	}
	// Small strokes, only near detail and edges (all qualities).
	if (fine_alpha > 0.0) {
		paint_layer(pix, a_pix, px, ppm, ppm_grid, s_a * 0.55, seed + vec2(37.0, 191.0), vec2(0.0),
				1.0, fine_strokes * 0.25, fine_strokes, fine_alpha, local, flow2,
				fast, dir_p, pix_detail, top_c, top_ph, sec_c, sec_ph);
	}

	vec3 col = mix(under, sec_c.rgb, sec_c.a);
	float height = mix(under_h, sec_ph.y, sec_c.a);
	col = mix(col, top_c.rgb, top_c.a);
	height = mix(height, top_ph.y, top_c.a);
	if (backdrop_amount > 0.0) {
		col = mix(col, soft_light(clamp(col, 0.0, 1.0), wash), backdrop_amount * 0.35);
	}

	// --- 3. Outlines, broken like a brush line ---
	float line = smoothstep(outline_threshold, outline_threshold * 2.5, edge_mag) * outline;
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

	// --- Light on the paint relief, and the canvas ---
	height += canvas_grain * 0.04 * canvas_at(a_pix, s_a * 0.25);
	// Height change over half a stroke width at the default zoom, so the
	// relief has the same look at all resolutions, and it does not get
	// stronger when the camera zooms in.
	// Fine derivatives (one value for each pixel): the coarse ones are one
	// value for each 2 x 2 pixel block, which made a pattern of small stripes.
	// The Compatibility renderer (web) has no fine derivatives: it uses the
	// normal ones (the GPU chooses, often coarse).
	float w_relief = max(brush_size * res.y, 2.0);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec2 slope = vec2(dFdx(height), dFdy(height)) * w_relief * 0.5;
#else
	vec2 slope = vec2(dFdxFine(height), dFdyFine(height)) * w_relief * 0.5;
#endif
	slope *= min(1.0, 1.2 / max(length(slope), 1e-4)); // No spikes at stroke borders.
	slope *= impasto;
	float la = radians(light_angle);
	vec3 ldir = normalize(vec3(cos(la), sin(la), 1.2));
	// Not normalized on purpose: the shade is linear in the slope, so on
	// average the image does not get darker. 1.0 on a flat surface.
	// A narrow range and no specular highlight: wide light changes between
	// neighbour pixels flicker (see impasto).
	float diffuse = clamp(1.0 - dot(slope, ldir.xy) / ldir.z, 0.8, 1.2);
	col = clamp(col * diffuse, 0.0, 1.0);
	// Canvas colour: a little lighter and darker in the weave (not in low).
	if (quality > 0) {
		col = clamp(col * (1.0 + canvas_grain * 0.08 * (vnoise2(a_pix / (s_a * 0.36)) - 0.5)), 0.0, 1.0);
	}

	// The original image is read only during a mood fade.
	if (intensity < 1.0) {
		col = mix(textureLod(screen_tex, SCREEN_UV, 0.0).rgb, col, intensity);
	}
	COLOR = vec4(mix(baked_rgb, col, live_w), COLOR.a);
	} else {
		COLOR = vec4(baked_rgb, COLOR.a);
	}
}
