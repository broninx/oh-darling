shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform float blur_radius : hint_range(0.0, 12.0) = 4.5;
uniform vec4 tint_color : source_color = vec4(0.05, 0.04, 0.03, 0.45);

void fragment() {
	vec2 ps = SCREEN_PIXEL_SIZE * blur_radius;
	vec4 col = texture(screen_texture, SCREEN_UV);
	float total = 1.0;

	for (int i = 0; i < 8; i++) {
		float angle = float(i) * 0.78539816;
		vec2 dir = vec2(cos(angle), sin(angle));
		col += texture(screen_texture, SCREEN_UV + dir * ps * 0.5) * 0.85;
		col += texture(screen_texture, SCREEN_UV + dir * ps) * 0.5;
		total += 1.35;
	}

	col /= total;
	COLOR = vec4(mix(col.rgb, tint_color.rgb, tint_color.a), 1.0);
}