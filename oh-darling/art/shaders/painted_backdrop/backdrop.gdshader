// ==============================================================================
//  PAINTED BACKDROP  (the flat painted layer under everything, mode A)
// ==============================================================================
//  TASK
//    Where there is no geometry (the void around the rooms, the sky), show a
//    flat 2D canvas with brush strokes in two mood colours. The edge between
//    the world and the canvas is organic: the canvas bites a little into the
//    edges of the rooms, and the colours of the rooms run a little into the
//    canvas. The painterly filter then paints over all of it.
//
//  HOW IT WORKS
//    - A full-screen quad (painted_backdrop.gd makes it). It reads the depth
//      buffer: depth 0 (reversed Z) = nothing there.
//    - The canvas is FLAT (no perspective): it is a 2D plane that moves with
//      the ground at the screen centre, so the painterly strokes do not slide
//      on it. It does not lie on the floor: it has no perspective.
//    - Strokes: two layers of single strokes on a jittered grid, turned by a
//      2D swirl field, each with one colour.
//
//  RULES
//    - Only painted_backdrop.gd sets the colours and the strength.
//    - It does not change the sky, so the light of the world does not change.
// ==============================================================================
shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled,
		fog_disabled, shadows_disabled;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;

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
// The width of a stroke (metres of the flat canvas at the screen centre).
uniform float stroke_width : hint_range(0.1, 3.0) = 0.55;
// The length of a stroke, as a multiple of its width.
uniform float stroke_length : hint_range(1.5, 6.0) = 3.2;
// The size of one swirl (metres).
uniform float swirl_size : hint_range(1.0, 40.0) = 6.0;
// The size of the colour areas (metres).
uniform float band_size : hint_range(1.0, 60.0) = 9.0;
// Each stroke gets a slightly different value.
uniform float color_jitter : hint_range(0.0, 0.5) = 0.18;
group_uniforms;

group_uniforms edge;
// How far the edge is blended (part of the screen height).
uniform float edge_width : hint_range(0.0, 0.1) = 0.04;
// How ragged the edge is (0 = smooth, 1 = very ragged).
uniform float edge_rag : hint_range(0.0, 1.0) = 0.9;
// The height of the ground, for the movement of the canvas.
uniform float plane_height = 0.0;
group_uniforms;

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

// The swirl direction at b: along the contour lines of a noise.
vec2 swirl_dir(vec2 b) {
	vec2 p = b / swirl_size;
	float e = 0.05;
	float n = vnoise2(p) + 0.5 * vnoise2(p * 2.03 + 5.2);
	float nx = vnoise2(p + vec2(e, 0.0)) + 0.5 * vnoise2((p + vec2(e, 0.0)) * 2.03 + 5.2);
	float ny = vnoise2(p + vec2(0.0, e)) + 0.5 * vnoise2((p + vec2(0.0, e)) * 2.03 + 5.2);
	vec2 g = vec2(nx - n, ny - n);
	vec2 d = vec2(-g.y, g.x);
	return d / max(length(d), 1e-6);
}

vec3 band_color(vec2 b) {
	// Rotated octaves: value noise alone has square, axis-aligned shapes.
	const mat2 R1 = mat2(vec2(0.866, 0.5), vec2(-0.5, 0.866));
	const mat2 R2 = mat2(vec2(0.342, -0.94), vec2(0.94, 0.342));
	vec2 q = b / band_size;
	float n = 0.5 * vnoise2(R1 * q) + 0.3 * vnoise2(R2 * q * 2.1 + 7.1) + 0.2 * vnoise2(R1 * q * 4.3 + 3.3);
	return mix(color_a, color_b, smoothstep(0.3, 0.7, n));
}

// One layer of strokes. Keeps the stroke with the highest priority.
void stroke_layer(vec2 b, float w, float aa, vec2 seed, inout vec4 top, inout float top_p) {
	float len = w * stroke_length;
	float cell = len * 0.55;
	vec2 base = floor(b / cell);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 id = base + vec2(float(i), float(j));
			vec4 r = hash42(id + seed);
			vec2 c = (id + 0.5 + (r.xy - 0.5) * 0.7) * cell;
			vec2 dir = swirl_dir(c);
			vec2 d = b - c;
			float u = dot(d, dir);
			float v = dot(d, vec2(-dir.y, dir.x));
			float half_w = 0.5 * w * (0.8 + 0.4 * r.z);
			float t01 = clamp(u / len + 0.5, 0.0, 1.0);
			float hw = half_w * mix(1.0, 0.7, t01 * t01); // Thinner at the end.
			float dist = length(vec2(max(abs(u) - (0.5 * len - hw), 0.0), v)) - hw;
			float a = 1.0 - smoothstep(-aa, aa, dist);
			if (a > 0.0 && r.w > top_p) {
				vec3 col = band_color(c) * (1.0 + (r.z - 0.5) * 2.0 * color_jitter);
				top = vec4(col, a);
				top_p = r.w;
			}
		}
	}
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float aspect = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;

	// --- The flat canvas: a 2D plane that moves with the ground at the centre ---
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	vec3 fwd = -INV_VIEW_MATRIX[2].xyz;
	float tan_half = 1.0 / PROJECTION_MATRIX[1][1];
	float t = clamp((plane_height - cam.y) / min(fwd.y, -0.05), 0.5, 500.0);
	vec3 pc = cam + fwd * t;
	float screen_m = 2.0 * t * tan_half; // Metres per screen height at the centre.
	vec2 b = vec2(dot(pc, right), dot(pc, up))
			+ vec2((uv.x - 0.5) * aspect, 0.5 - uv.y) * screen_m;
	float aa = screen_m / VIEWPORT_SIZE.y;

	// --- The organic edge ---
	// The part of the void around this pixel: 1 centre sample and 3 rings of
	// 8, with smaller weights far away. Many samples and smooth weights: with
	// few samples the value jumps when the world moves by one pixel, and the
	// edge flickers.
	float here_void = textureLod(depth_tex, uv, 0.0).r <= 0.0 ? 1.0 : 0.0;
	float void_sum = here_void;
	float weight_sum = 1.0;
	vec3 world_sum = vec3(0.0);
	float world_n = 0.0;
	for (int k = 0; k < 24; k++) {
		int ring_i = k / 8;
		float ring = (float(ring_i) + 1.0) / 3.0;
		float ang = float(k % 8) * 0.7854 + float(ring_i) * 0.2618;
		float w = exp(-1.5 * ring * ring);
		vec2 off = vec2(cos(ang) / aspect, sin(ang)) * edge_width * ring;
		vec2 suv = clamp(uv + off, vec2(0.0), vec2(1.0));
		float v = textureLod(depth_tex, suv, 0.0).r <= 0.0 ? 1.0 : 0.0;
		void_sum += v * w;
		weight_sum += w;
		if (v < 0.5) {
			// A high mip: a soft colour that does not jump with each pixel.
			world_sum += textureLod(screen_tex, suv, 4.0).rgb * w;
			world_n += w;
		}
	}
	float void_soft = void_sum / weight_sum;
	if (void_soft <= 0.0) {
		discard; // Deep in the world: nothing to do.
	}

	// --- The canvas ---
	vec3 under = band_color(b);
	vec4 top = vec4(under, 0.0);
	float top_p = -1.0;
	stroke_layer(b, stroke_width, aa, vec2(0.0), top, top_p);
	stroke_layer(b + vec2(0.37, 0.61) * stroke_width * stroke_length, stroke_width * 0.8, aa,
			vec2(31.7, 17.3), top, top_p);
	vec3 paint = mix(under * 0.85, top.rgb, top.a);
	paint = mix(vec3(dot(paint, vec3(0.299, 0.587, 0.114))), paint, saturation);
	vec3 canvas = mix(canvas_color, paint, strength) * brightness;

	// The edge is made of whole strokes: each stroke has its own threshold,
	// so near the world some strokes of the canvas are there and some are not.
	float threshold = top.a > 0.5 ? mix(0.5 - 0.4 * edge_rag, 0.5 + 0.4 * edge_rag, fract(top_p * 7.31)) : 0.5;
	float mask = smoothstep(threshold - 0.12, threshold + 0.12, void_soft);

	// --- Mix ---
	// In the void near the world, the colours of the world run into the canvas.
	vec3 world_here = here_void > 0.5
			? (world_n > 0.0 ? world_sum / world_n : canvas)
			: textureLod(screen_tex, uv, 0.0).rgb;
	if (here_void > 0.5) {
		ALBEDO = mix(world_here, canvas, mask);
		ALPHA = 1.0;
	} else {
		ALBEDO = canvas;
		ALPHA = mask;
	}
}
