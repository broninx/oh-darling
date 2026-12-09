shader_type canvas_item;

uniform vec4 outline_color : source_color = vec4(1.0, 0.85, 0.2, 1.0);
uniform float outline_width : hint_range(0.0, 30.0) = 10.0;
uniform float hover_amount : hint_range(0.0, 1.0) = 0.0;
uniform float alpha_threshold : hint_range(0.0, 1.0) = 0.1;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);

	if (hover_amount <= 0.001 || outline_width <= 0.001) {
		COLOR = tex;
	} else {
		float max_alpha = 0.0;
		vec2 step_size = TEXTURE_PIXEL_SIZE * outline_width;

		// Due anelli da 8 direzioni per un contorno pieno e senza buchi anche su immagini grandi
		for (int i = 0; i < 8; i++) {
			float angle = float(i) * 0.78539816;
			vec2 dir = vec2(cos(angle), sin(angle));

			vec2 uv_outer = UV + dir * step_size;
			if (uv_outer.x >= 0.0 && uv_outer.x <= 1.0 && uv_outer.y >= 0.0 && uv_outer.y <= 1.0) {
				max_alpha = max(max_alpha, texture(TEXTURE, uv_outer).a);
			}

			vec2 uv_inner = UV + dir * step_size * 0.5;
			if (uv_inner.x >= 0.0 && uv_inner.x <= 1.0 && uv_inner.y >= 0.0 && uv_inner.y <= 1.0) {
				max_alpha = max(max_alpha, texture(TEXTURE, uv_inner).a);
			}
		}

		float outline_a = smoothstep(alpha_threshold, alpha_threshold + 0.1, max_alpha) * outline_color.a * hover_amount;

		// Fusione pulita dell'immagine sopra il contorno senza aloni scuri sui bordi
		float out_a = tex.a + outline_a * (1.0 - tex.a);
		vec3 out_rgb = out_a > 0.0001
			? (tex.rgb * tex.a + outline_color.rgb * outline_a * (1.0 - tex.a)) / out_a
			: vec3(0.0);

		COLOR = vec4(out_rgb, out_a);
	}
}