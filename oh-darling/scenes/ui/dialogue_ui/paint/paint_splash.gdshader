// PAINT SPLASH for the UI: the splash of the move marker (D72), as a small
// icon (D73). A gold drop, and strokes that shoot outward, stay, fly off, and
// start again. It loops by itself. The dialogue balloon puts it next to
// CONTINUE.
shader_type canvas_item;

group_uniforms animation;
/// The time of one loop (paint, stay, fly off).
uniform float loop_time : hint_range(0.2, 5.0) = 0.9;
/// The part of the loop in which the strokes paint themselves.
uniform float paint_part : hint_range(0.05, 0.6) = 0.25;
/// The part of the loop, at the end, in which the strokes fly off.
uniform float fly_part : hint_range(0.05, 0.6) = 0.33;
/// The turn of the strokes around the centre (radians).
uniform float angle = 0.5;
uniform float seed = 0.0;

group_uniforms colours;
uniform vec3 paint_color : source_color = vec3(0.945, 0.937, 0.910);
uniform vec3 accent_color : source_color = vec3(0.980, 0.780, 0.459);
uniform float opacity : hint_range(0.0, 1.0) = 1.0;

group_uniforms shape;
/// The sizes are parts of the half width of the icon (1 = the border).
uniform float blob_radius : hint_range(0.0, 0.5) = 0.24;
uniform float ray_start : hint_range(0.0, 1.0) = 0.42;
uniform float ray_length : hint_range(0.0, 1.0) = 0.8;
uniform float short_ray : hint_range(0.3, 1.0) = 0.8;
uniform float ray_width : hint_range(0.0, 0.3) = 0.1;

group_uniforms brush;
uniform float roughness : hint_range(0.0, 0.5) = 0.12;
uniform float noise_scale : hint_range(0.5, 20.0) = 4.0;
uniform float edge_soft : hint_range(0.001, 0.2) = 0.06;
/// The rough edges change this many times each second. 0 = still.
uniform float boil_fps : hint_range(0.0, 12.0) = 4.0;

const float RAYS = 6.0;
const float FLY_DISTANCE = 0.15;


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
	vec2 p = (UV - 0.5) * 2.0;
	float time_step = floor(TIME * boil_fps) * 7.13 + seed;
	vec2 wobble = vec2(
		value_noise(p * noise_scale + time_step),
		value_noise(p * noise_scale + time_step + 31.7)) - 0.5;
	vec2 q = p + wobble * roughness;

	// The loop: paint, stay, fly off.
	float phase = fract(TIME / loop_time);
	float paint = clamp(phase / paint_part, 0.0, 1.0);
	paint = 1.0 - pow(1.0 - paint, 3.0);
	float fly = clamp((phase - (1.0 - fly_part)) / fly_part, 0.0, 1.0);
	fly *= fly;

	float radius = length(q);
	float a = atan(q.y, q.x) - angle;
	float sector = TAU / RAYS;
	float index = floor(a / sector + 0.5);
	float local = a - index * sector;
	float odd = mod(index, 2.0);
	float along = radius * cos(local);
	float across = radius * sin(local);
	float end = ray_length * mix(1.0, short_ray, odd);
	float width = ray_width * mix(1.0, 0.8, odd);
	float tail = mix(ray_start, end + FLY_DISTANCE, fly);
	float head = max(mix(ray_start, end, paint), tail);
	float nearest = clamp(along, tail, head);
	float ray = length(vec2(along - nearest, across)) - width;
	float ray_alpha = smoothstep(edge_soft, 0.0, ray) * (1.0 - fly);
	float blob_alpha = smoothstep(edge_soft, 0.0, radius - blob_radius);

	vec3 color = mix(paint_color, accent_color, blob_alpha);
	COLOR = vec4(color, max(ray_alpha, blob_alpha) * opacity);
}
