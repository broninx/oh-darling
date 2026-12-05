// ==============================================================================
//  FXAA  (anti-aliasing of the whole screen, after the painting)
// ==============================================================================
//  TASK
//    Smooth the small hard pixels that flicker, mostly the ones of the brush
//    strokes. FXAA finds the edges from the brightness of the pixels and
//    blurs them along the edge, not across it.
//
//  WHY NOT THE GODOT FXAA
//    The project setting "Screen Space AA" works only on the 3D image, BEFORE
//    the canvas layers. The painterly mood filter is a canvas layer, so the
//    Godot FXAA never sees the strokes. This shader runs AFTER them.
//
//  RULES
//    - It needs a BackBufferCopy (whole viewport) before it (fxaa_filter.tscn).
//    - It is under the UI (dialogue balloon, layer 10), so text stays sharp.
// ==============================================================================
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;

// 0 = off, 1 = full FXAA.
uniform float strength : hint_range(0.0, 1.0) = 1.0;
// A smaller value smooths more edges (and blurs more of the paint).
uniform float edge_threshold : hint_range(0.03, 0.35) = 0.125;
// Dark edges below this contrast stay as they are.
uniform float edge_threshold_min : hint_range(0.0, 0.1) = 0.0312;
// The longest blur along an edge, in pixels.
uniform float span_max : hint_range(1.0, 16.0) = 8.0;

const float REDUCE_MUL = 1.0 / 8.0;
const float REDUCE_MIN = 1.0 / 128.0;

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

vec3 tap(vec2 uv) {
	return textureLod(screen_tex, uv, 0.0).rgb;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = SCREEN_PIXEL_SIZE;
	vec3 rgb_m = tap(uv);
	float l_m = luma(rgb_m);
	float l_nw = luma(tap(uv + vec2(-1.0, -1.0) * px));
	float l_ne = luma(tap(uv + vec2(1.0, -1.0) * px));
	float l_sw = luma(tap(uv + vec2(-1.0, 1.0) * px));
	float l_se = luma(tap(uv + vec2(1.0, 1.0) * px));
	float l_min = min(l_m, min(min(l_nw, l_ne), min(l_sw, l_se)));
	float l_max = max(l_m, max(max(l_nw, l_ne), max(l_sw, l_se)));

	vec3 result = rgb_m;
	if (l_max - l_min >= max(edge_threshold_min, l_max * edge_threshold)) {
		// The direction of the edge.
		vec2 dir = vec2(-((l_nw + l_ne) - (l_sw + l_se)), (l_nw + l_sw) - (l_ne + l_se));
		float reduce = max((l_nw + l_ne + l_sw + l_se) * 0.25 * REDUCE_MUL, REDUCE_MIN);
		float rcp_min = 1.0 / (min(abs(dir.x), abs(dir.y)) + reduce);
		dir = clamp(dir * rcp_min, vec2(-span_max), vec2(span_max)) * px;
		// Two taps near the pixel, then two more further along the edge.
		vec3 rgb_a = 0.5 * (tap(uv + dir * (1.0 / 3.0 - 0.5)) + tap(uv + dir * (2.0 / 3.0 - 0.5)));
		vec3 rgb_b = rgb_a * 0.5 + 0.25 * (tap(uv - dir * 0.5) + tap(uv + dir * 0.5));
		float l_b = luma(rgb_b);
		// The far taps crossed another edge: use only the near ones.
		result = (l_b < l_min || l_b > l_max) ? rgb_a : rgb_b;
	}
	COLOR = vec4(mix(rgb_m, result, strength), 1.0);
}
