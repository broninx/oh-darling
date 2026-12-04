// ==============================================================================
//  PAINTED BACKDROP  (the flat painted layer under everything, mode A)
// ==============================================================================
//  TASK
//    Where there is no geometry (the void around the rooms, the sky), show a
//    flat, dark 2D canvas with brush strokes in two mood colours. The edge
//    between the world and the canvas is ragged: whole brush strokes of the
//    canvas go a little over the edge of the world. The strokes are fixed in
//    the world, so the edge does not move. The painterly filter then paints
//    over all of it.
//
//  HOW IT WORKS
//    - A full-screen quad (painted_backdrop.gd makes it). It reads the depth
//      texture: depth 0 (reversed Z) = nothing there, the void.
//    - In the void: the full canvas.
//    - On the world: two layers of smaller strokes (edge_stroke_width, about
//      the size of the strokes of the painterly filter). A stroke shows only
//      if its centre is in the void (one depth read at the centre of each
//      stroke near the pixel). So a stroke is there as a whole, or not at
//      all. "edge_amount" is the part of the strokes that can do this.
//      A cheap test comes first (6 depth reads on a circle), because most
//      pixels of the world are far from the void.
//    - The canvas is FLAT (no perspective): it is a 2D plane that moves with
//      the image, so the painterly strokes do not slide on it.
//      Orthographic camera: the canvas is the view plane of the camera, in
//      metres (the same space as the strokes of painterly.gdshader). A point
//      of the canvas is the same for every camera position and zoom, so the
//      paint bake (paint_bake.gd) can keep it in its tiles.
//      Perspective camera: the canvas moves with the ground at the screen
//      centre.
//    - Strokes: two layers of single strokes on a jittered grid, turned by a
//      2D swirl field, each with one colour.
//    - With the paint bake: where a baked tile covers the pixel, the
//      painterly filter shows the tile and does not read this canvas. There
//      the shader draws one flat colour and skips the stroke maths. The
//      camera of the bake always gets the full canvas.
//
//  RULES
//    - Only painted_backdrop.gd sets the colours and the strength.
//    - It does not change the sky, so the light of the world does not change.
//    - The edge must stay fixed in the world. The first version had a soft
//      edge from 24 depth reads around each pixel, in screen space: strokes
//      came and went at the room corners when the camera moved, and it was
//      slow. Do not bring that back.
//    - A stroke with its centre out of the screen does not go over the world.
//      So in a band at the screen border (about 0.4 m) a stroke can appear
//      when the camera moves. The paint bake does not have this limit: its
//      tiles have a margin.
//    - The strokes also go over a character that is in front of the edge.
// ==============================================================================
shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled,
		fog_disabled, shadows_disabled;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;

// Set by painted_backdrop.gd.
uniform vec3 color_a : source_color = vec3(1.0, 0.8, 0.3);
uniform vec3 color_b : source_color = vec3(0.3, 0.5, 1.0);
// 0 = plain dark canvas, 1 = full mood colours.
uniform float strength : hint_range(0.0, 1.0) = 0.5;

group_uniforms look;
uniform vec3 canvas_color : source_color = vec3(0.07, 0.065, 0.06);
// The canvas is before the tonemapper. Low: the canvas is a dark ground
// under the world, not a light source.
uniform float brightness : hint_range(0.0, 4.0) = 0.22;
// 0 = grey, 1 = the full mood colours. Low, because the mood grades of the
// painterly filter add a lot of saturation after this.
uniform float saturation : hint_range(0.0, 1.0) = 0.4;
// The width of a stroke (metres of the flat canvas).
uniform float stroke_width : hint_range(0.1, 3.0) = 0.55;
// The length of a stroke, as a multiple of its width.
uniform float stroke_length : hint_range(1.5, 6.0) = 3.2;
// The size of one swirl (metres).
uniform float swirl_size : hint_range(1.0, 40.0) = 6.0;
// The size of the colour areas (metres).
uniform float band_size : hint_range(1.0, 60.0) = 9.0;
// Each stroke gets a slightly different value.
uniform float color_jitter : hint_range(0.0, 0.5) = 0.18;
// The ragged edge: the part of the edge strokes that go over the edge of
// the world. 0 = the clean edge of the geometry.
uniform float edge_amount : hint_range(0.0, 1.0) = 0.7;
// The width of a stroke of the ragged edge (metres).
uniform float edge_stroke_width : hint_range(0.05, 1.0) = 0.24;
group_uniforms;

// The canvas was made with Forward Plus. The Compatibility renderer (D40)
// shows the same shader in a different way (measured in town_v3 on
// 2026-12-04, with test colours and a grey ramp in both renderers):
//   1. It does not change the "source_color" uniforms to linear light. So
//      the shader does it (to_linear).
//   2. It shows dark values much darker: all values below about 0.11 are
//      pure black, and the canvas is that dark. So the shader changes the
//      value v of the canvas to
//          compat_black + compat_gain * v / (1 + v / compat_knee)
// Then the canvas looks the same with both renderers. The numbers are for
// the Environment of town_v3 (tonemap ACES, exposure 0.6, contrast 0.85).
// Measure again if the Environment changes a lot.
group_uniforms compatibility;
uniform float compat_black : hint_range(0.0, 0.5) = 0.11;
uniform float compat_gain : hint_range(0.0, 10.0) = 3.1;
uniform float compat_knee : hint_range(0.01, 2.0) = 0.31;
group_uniforms;

group_uniforms perspective;
// The height of the ground, for the movement of the canvas. Only a
// perspective camera uses it.
uniform float plane_height = 0.0;
group_uniforms;

// Set by paint_bake.gd. The same data as in the group "bake" of
// painterly.gdshader. Do not set them by hand.
group_uniforms bake;
uniform bool bake_on = false;
uniform sampler2DArray bake_tiles : repeat_disable, filter_linear;
uniform float bake_tile_size = 10.0;
uniform ivec2 bake_window_origin = ivec2(0);
uniform int bake_layers[48];
uniform int bake_rect_count = 0;
uniform vec4 bake_rects[24];
// The full canvas is also drawn this far around the pixels that are painted
// live (a part of the screen height). The live strokes read the pixels near
// them.
uniform float bake_margin : hint_range(0.0, 0.3) = 0.08;
group_uniforms;

// The camera of the paint bake has this bit in its cull mask (paint_bake.gd).
const uint BAKE_CAMERA_BIT = 1048576u; // 1 << 20

// A colour uniform in linear light (see the group "compatibility").
vec3 to_linear(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, step(c, vec3(0.04045)));
#else
	return c;
#endif
}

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

float vnoise2(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), u.x),
			mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), u.x), u.y);
}

// Value noise and its gradient (xy), in one call.
vec3 vnoise2_grad(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	vec2 u = f * f * (3.0 - 2.0 * f);
	vec2 du = 6.0 * f * (1.0 - f);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	float bottom = mix(a, b, u.x);
	float top = mix(c, d, u.x);
	return vec3(du.x * mix(b - a, d - c, u.y), du.y * (top - bottom), mix(bottom, top, u.y));
}

// The swirl direction at b: along the contour lines of a noise (two octaves).
vec2 swirl_dir(vec2 b) {
	vec2 p = b / swirl_size;
	vec2 g = vnoise2_grad(p).xy + 0.5 * 2.03 * vnoise2_grad(p * 2.03 + 5.2).xy;
	vec2 d = vec2(-g.y, g.x);
	return d / max(length(d), 1e-6);
}

// The colour area at b: 0 = colour A, 1 = colour B.
float band(vec2 b) {
	// Rotated octaves: value noise alone has square, axis-aligned shapes.
	const mat2 R1 = mat2(vec2(0.866, 0.5), vec2(-0.5, 0.866));
	const mat2 R2 = mat2(vec2(0.342, -0.94), vec2(0.94, 0.342));
	vec2 q = b / band_size;
	float n = 0.5 * vnoise2(R1 * q) + 0.3 * vnoise2(R2 * q * 2.1 + 7.1) + 0.2 * vnoise2(R1 * q * 4.3 + 3.3);
	return smoothstep(0.3, 0.7, n);
}

// True if there is no geometry at the canvas point c (the void). "uv" is the
// screen position of the canvas point b. A point out of the screen: false.
bool void_at(vec2 c, vec2 b, vec2 uv, vec2 m_to_uv) {
	vec2 suv = uv + (c - b) * m_to_uv;
	if (suv.x < 0.0 || suv.x > 1.0 || suv.y < 0.0 || suv.y > 1.0) {
		return false;
	}
	return textureLod(depth_tex, suv, 0.0).r <= 0.0;
}

// One layer of strokes. Keeps the stroke with the highest priority:
// top = (centre of the stroke, its random value, its alpha).
// on_world: the pixel is on the world. Then only the strokes of the ragged
// edge count: a part of the strokes (edge_amount) with their centre in the
// void.
void stroke_layer(vec2 b, float w, float aa, vec2 seed, bool on_world, vec2 uv, vec2 m_to_uv,
		inout vec4 top, inout float top_p) {
	float len = w * stroke_length;
	float cell = len * 0.55;
	float reach = 0.5 * len + aa;
	vec2 base = floor(b / cell);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 id = base + vec2(float(i), float(j));
			vec4 r = hash42(id + seed);
			vec2 c = (id + 0.5 + (r.xy - 0.5) * 0.7) * cell;
			vec2 d = b - c;
			// The cheap tests come first: a stroke under the one we have, or a
			// stroke that is too far away (a stroke is never longer than "reach").
			if (r.w <= top_p || dot(d, d) > reach * reach) {
				continue;
			}
			if (on_world && (fract(r.w * 13.7 + r.z * 5.3) >= edge_amount || !void_at(c, b, uv, m_to_uv))) {
				continue;
			}
			vec2 dir = swirl_dir(c);
			float u = dot(d, dir);
			float v = dot(d, vec2(-dir.y, dir.x));
			float half_w = 0.5 * w * (0.8 + 0.4 * r.z);
			float t01 = clamp(u / len + 0.5, 0.0, 1.0);
			float hw = half_w * mix(1.0, 0.7, t01 * t01); // Thinner at the end.
			float dist = length(vec2(max(abs(u) - (0.5 * len - hw), 0.0), v)) - hw;
			float a = 1.0 - smoothstep(-aa, aa, dist);
			if (a > 0.0) {
				top = vec4(c, r.z, a);
				top_p = r.w;
			}
		}
	}
}

// The cache layer of the baked tile at b. -1 = no tile.
int bake_layer(vec2 tile) {
	ivec2 ti = ivec2(tile) - bake_window_origin;
	if (ti.x < 0 || ti.x >= 8 || ti.y < 0 || ti.y >= 6) {
		return -1;
	}
	return bake_layers[ti.y * 8 + ti.x];
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float aspect = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;

	// --- The flat canvas ---
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	float screen_m; // Metres per screen height.
	vec2 centre; // The canvas point at the screen centre.
	if (PROJECTION_MATRIX[3][3] > 0.5) {
		// Orthographic: the view plane of the camera.
		screen_m = 2.0 / abs(PROJECTION_MATRIX[1][1]);
		centre = vec2(dot(cam, right), dot(cam, up));
	} else {
		// Perspective: the plane moves with the ground at the screen centre.
		vec3 fwd = -INV_VIEW_MATRIX[2].xyz;
		float t = clamp((plane_height - cam.y) / min(fwd.y, -0.05), 0.5, 500.0);
		vec3 pc = cam + fwd * t;
		screen_m = 2.0 * t / abs(PROJECTION_MATRIX[1][1]);
		centre = vec2(dot(pc, right), dot(pc, up));
	}
	vec2 b = centre + vec2((uv.x - 0.5) * aspect, 0.5 - uv.y) * screen_m;
	float aa = screen_m / VIEWPORT_SIZE.y;
	// From metres of the canvas to screen UV.
	vec2 m_to_uv = vec2(1.0 / (aspect * screen_m), -1.0 / screen_m);
	bool on_world = textureLod(depth_tex, uv, 0.0).r > 0.0;
	if (on_world) {
		// Most pixels of the world are far from the void. A cheap test first:
		// 6 depth reads on a circle as large as the longest edge stroke. If
		// none is in the void, no stroke comes here.
		float reach = 0.5 * edge_stroke_width * stroke_length;
		bool near_void = false;
		for (int k = 0; k < 6 && !near_void; k++) {
			float ang = float(k) * 1.0472;
			near_void = void_at(b + vec2(cos(ang), sin(ang)) * reach, b, uv, m_to_uv);
		}
		if (!near_void || edge_amount <= 0.0) {
			discard;
		}
	}

	// --- With the paint bake: is the pixel under a baked tile? ---
	bool baked = false;
	if (bake_on && (CAMERA_VISIBLE_LAYERS & BAKE_CAMERA_BIT) == 0u && PROJECTION_MATRIX[3][3] > 0.5) {
		// The tiles at the 4 corners of a square around the pixel must all be
		// there. (The square is smaller than a tile.)
		float m = bake_margin * screen_m;
		vec2 t0 = floor((b - m) / bake_tile_size);
		vec2 t1 = floor((b + m) / bake_tile_size);
		baked = bake_layer(t0) >= 0 && bake_layer(t1) >= 0
				&& bake_layer(vec2(t0.x, t1.y)) >= 0 && bake_layer(vec2(t1.x, t0.y)) >= 0;
		if (baked) {
			// A hole in the tile (the player was there) is painted live.
			vec2 tile = floor(b / bake_tile_size);
			vec2 f = b / bake_tile_size - tile;
			baked = texture(bake_tiles, vec3(f.x, 1.0 - f.y, float(bake_layer(tile)))).a > 0.999;
		}
		// The rectangles that are painted live (characters, usable objects).
		for (int i = 0; i < bake_rect_count && baked; i++) {
			vec4 r = bake_rects[i];
			vec2 d = min(uv - r.xy, r.zw - uv) * vec2(aspect, 1.0);
			baked = min(d.x, d.y) < -bake_margin;
		}
	}

	vec3 col_a = to_linear(color_a);
	vec3 col_b = to_linear(color_b);
	vec3 paint = vec3(0.0);
	float alpha = 1.0;
	if (baked && on_world) {
		discard;
	}
	if (baked) {
		// The painterly filter shows the tile here and does not read this
		// pixel. So: the mean colour of the canvas, without the stroke maths.
		paint = 0.46 * (col_a + col_b);
	} else {
		// --- The canvas ---
		vec4 top = vec4(0.0);
		float top_p = -1.0;
		// The strokes of the ragged edge are smaller than the strokes of the canvas.
		float w = on_world ? edge_stroke_width : stroke_width;
		stroke_layer(b, w, aa, vec2(0.0), on_world, uv, m_to_uv, top, top_p);
		stroke_layer(b + vec2(0.37, 0.61) * w * stroke_length, w * 0.8, aa,
				vec2(31.7, 17.3), on_world, uv, m_to_uv, top, top_p);
		if (on_world) {
			// The ragged edge: only the stroke shows, the world is around it.
			if (top.w <= 0.0) {
				discard;
			}
			alpha = top.w;
			top.w = 1.0;
		} else {
			paint = mix(col_a, col_b, band(b)) * 0.85;
		}
		if (top.w > 0.0) {
			// The colour of the stroke on top: the colour area at its centre.
			vec3 col = mix(col_a, col_b, band(top.xy)) * (1.0 + (top.z - 0.5) * 2.0 * color_jitter);
			paint = mix(paint, col, top.w);
		}
	}
	paint = mix(vec3(dot(paint, vec3(0.299, 0.587, 0.114))), paint, saturation);
	vec3 canvas = mix(to_linear(canvas_color), paint, strength) * brightness;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	canvas = compat_black + compat_gain * canvas / (1.0 + canvas / compat_knee);
#endif
	ALBEDO = canvas;
	// Alpha is always written, so the quad is drawn after the sky and the
	// world (transparent pass).
	ALPHA = alpha;
}
