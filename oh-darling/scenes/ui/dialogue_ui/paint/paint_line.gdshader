// PAINT LINE: one rough horizontal brush line (D73).
// "progress" paints it from left to right. The dialogue balloon uses it for
// the line under the log and for the line under CONTINUE.
shader_type canvas_item;

/// 0 = no line, 1 = the full line.
uniform float progress : hint_range(0.0, 1.0) = 1.0;
uniform vec4 line_color : source_color = vec4(0.98, 0.78, 0.459, 0.7);
/// A different number gives a different line.
uniform float seed = 0.0;
/// The size of this rect in pixels. The script sets it.
uniform vec2 rect_size = vec2(400.0, 8.0);
/// How much the line goes up and down (part of the height).
uniform float wobble : hint_range(0.0, 0.5) = 0.18;
/// The gaps of a dry brush. 0 = a full line.
uniform float dryness : hint_range(0.0, 1.0) = 0.45;


float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}


float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x),
		f.y);
}


void fragment() {
	vec2 px = UV * rect_size;
	// The centre of the line goes up and down a little.
	float centre = 0.5 + (value_noise(vec2(px.x * 0.02, seed)) - 0.5) * 2.0 * wobble;
	// The line is thick at the start and thin at the end, like a brush that
	// runs out of paint.
	float thickness = (0.2 + 0.3 * value_noise(vec2(px.x * 0.05, seed + 4.0))) * mix(1.0, 0.45, UV.x);
	thickness *= smoothstep(0.0, 0.02, UV.x) * smoothstep(1.0, 0.94, UV.x);
	float shape = smoothstep(thickness, thickness - 1.2 / rect_size.y, abs(UV.y - centre));
	// The gaps of a dry brush: more of them toward the end.
	float gap = value_noise(vec2(px.x * 0.5, px.y * 0.9 + seed));
	float dry = smoothstep(dryness * UV.x * 0.9, dryness * UV.x * 0.9 + 0.15, gap);
	// The front is a little ragged.
	float front = progress * 1.04 + (value_noise(vec2(px.y * 1.3, seed + 9.0)) - 0.5) * 0.04;
	float painted = step(UV.x, front) * step(0.001, progress);
	COLOR = vec4(line_color.rgb, line_color.a * shape * dry * painted);
}
