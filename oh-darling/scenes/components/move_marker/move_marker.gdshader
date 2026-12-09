// MOVE MARKER: a splash of paint on the ground (D72).
// A drop of paint in the centre, and strokes that shoot outward from it.
// The shape is made in the shader (no texture). The edges are rough, and they
// change "boil_fps" times each second, like the strokes of the paint filter.
// move_marker.gd animates "progress", "ray_progress", "fly" and "opacity".
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

group_uniforms animation;
/// 0 = no drop, 1 = the drop has its full size. Above 1 it is a little larger (the pop).
uniform float progress : hint_range(0.0, 1.5) = 1.0;
/// 0 = no strokes, 1 = the strokes are fully painted.
uniform float ray_progress : hint_range(0.0, 1.0) = 1.0;
/// 0 = the strokes are on the ground, 1 = they flew off outward and faded.
uniform float fly : hint_range(0.0, 1.0) = 0.0;
uniform float opacity : hint_range(0.0, 1.0) = 1.0;
/// A different number gives different rough edges. The script sets it at each click.
uniform float seed = 0.0;
/// The turn of the strokes around the centre (radians). The script sets it at each click.
uniform float angle = 0.0;

group_uniforms colours;
uniform vec3 paint_color : source_color = vec3(0.945, 0.937, 0.910);
uniform vec3 streak_color : source_color = vec3(0.706, 0.698, 0.663);
uniform vec3 accent_color : source_color = vec3(0.980, 0.780, 0.459);
uniform vec3 under_color : source_color = vec3(0.173, 0.173, 0.165);
/// The dark paint under the strokes.
uniform float under_opacity : hint_range(0.0, 1.0) = 0.5;

group_uniforms shape;
/// The sizes are parts of the half width of the marker (1 = the border).
uniform float blob_radius : hint_range(0.0, 0.5) = 0.2;
uniform float ray_start : hint_range(0.0, 1.0) = 0.36;
uniform float ray_length : hint_range(0.0, 1.0) = 0.84;
/// Each second stroke is shorter by this factor.
uniform float short_ray : hint_range(0.3, 1.0) = 0.8;
uniform float ray_width : hint_range(0.0, 0.3) = 0.085;
/// The dark paint is larger than the strokes by this much, and moved by "under_offset".
uniform float under_grow : hint_range(0.0, 0.2) = 0.04;
uniform vec2 under_offset = vec2(0.05, 0.03);

group_uniforms brush;
/// How far the noise moves the edges.
uniform float roughness : hint_range(0.0, 0.5) = 0.13;
uniform float noise_scale : hint_range(0.5, 20.0) = 4.0;
uniform float edge_soft : hint_range(0.001, 0.2) = 0.03;
/// The strength of the bristle lines in the strokes.
uniform float bristles : hint_range(0.0, 1.0) = 0.6;
/// The rough edges change this many times each second. 0 = still.
uniform float boil_fps : hint_range(0.0, 12.0) = 4.0;

const float RAYS = 6.0;
// The strokes fly this far past their end.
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


// The distance to the strokes (x) and to the drop (y). Below 0 is inside.
vec2 splash_distance(vec2 p, float grow) {
	float radius = length(p);
	float a = atan(p.y, p.x) - angle;
	float sector = TAU / RAYS;
	float index = floor(a / sector + 0.5);
	float local = a - index * sector;
	float odd = mod(index, 2.0);
	float along = radius * cos(local);
	float across = radius * sin(local);
	float end = ray_length * mix(1.0, short_ray, odd);
	float width = ray_width * mix(1.0, 0.8, odd) + grow;
	// The paint goes on from the start to the end. In the fly-off, the tail
	// follows the head outward.
	float tail = mix(ray_start, end + FLY_DISTANCE, fly);
	float head = max(mix(ray_start, end, ray_progress), tail);
	float nearest = clamp(along, tail, head);
	float ray = length(vec2(along - nearest, across)) - width;
	ray = mix(1.0, ray, step(0.001, ray_progress));
	float blob = radius - (blob_radius * progress + grow);
	blob = mix(1.0, blob, step(0.001, progress));
	return vec2(ray, blob);
}


void fragment() {
	// -1 to 1 on the marker. +X of the world is +x here.
	vec2 p = (UV - 0.5) * 2.0;
	float time_step = floor(TIME * boil_fps) * 7.13 + seed;
	vec2 wobble = vec2(
		value_noise(p * noise_scale + time_step),
		value_noise(p * noise_scale + time_step + 31.7)) - 0.5;
	vec2 q = p + wobble * roughness;

	vec2 top = splash_distance(q, 0.0);
	vec2 under = splash_distance(q - under_offset, under_grow);
	// The strokes fade while they fly off. The drop stays.
	float fly_fade = 1.0 - fly;
	float ray_cover = smoothstep(edge_soft, 0.0, top.x);
	float ray_alpha = ray_cover * fly_fade;
	float blob_alpha = smoothstep(edge_soft, 0.0, top.y);
	float under_alpha = max(
		smoothstep(edge_soft, 0.0, under.x) * fly_fade,
		smoothstep(edge_soft, 0.0, under.y)) * under_opacity;

	// Bristle lines: they follow the strokes, because the strokes go outward.
	float streak = value_noise(vec2(atan(q.y, q.x) * 14.0, seed));
	vec3 ray_color = mix(paint_color, streak_color, streak * bristles);

	vec3 color = under_color;
	color = mix(color, ray_color, ray_cover);
	color = mix(color, accent_color, blob_alpha);
	ALBEDO = color;
	ALPHA = max(under_alpha, max(ray_alpha, blob_alpha)) * opacity;
}
