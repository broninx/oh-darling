shader_type canvas_item;

uniform float corner_radius : hint_range(0.0, 0.5) = 0.15;
uniform float fade_size : hint_range(0.001, 0.5) = 0.15;
uniform float spread : hint_range(0.2, 5.0) = 2.0;
uniform float edge_margin : hint_range(0.0, 0.1) = 0.01;

void fragment() {
	vec2 tex_size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 scale = tex_size / min(tex_size.x, tex_size.y);
	vec2 p = (UV - 0.5) * scale;
	vec2 half_size = 0.5 * scale;

	float r = min(corner_radius, 0.5);
	vec2 q = abs(p) - (half_size - vec2(r));
	float dist = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;

	float alpha = 1.0 - smoothstep(-(fade_size + edge_margin), -edge_margin, dist);
	alpha = alpha <= 0.0 ? 0.0 : pow(alpha, spread);

	COLOR.a *= alpha;
}