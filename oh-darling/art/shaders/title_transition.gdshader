shader_type canvas_item;

uniform sampler2D next_texture : source_color, filter_linear;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float warp_strength : hint_range(0.0, 0.12) = 0.035;
uniform float blur_amount : hint_range(0.0, 0.06) = 0.022;
uniform float ink_melt : hint_range(0.0, 1.0) = 0.55;
uniform float wave_spread : hint_range(0.0, 0.6) = 0.4;
uniform float noise_scale : hint_range(1.0, 20.0) = 5.5;

varying vec4 v_modulate;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(i + vec2(0.0, 0.0)), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

// Two-octave smooth noise for organic flow and wave mask.
float fbm(vec2 p) {
	return value_noise(p) * 0.65 + value_noise(p * 2.1 + vec2(3.7, 9.2)) * 0.35;
}

bool in_bounds(vec2 uv) {
	return uv.x >= 0.0 && uv.x <= 1.0 && uv.y >= 0.0 && uv.y <= 1.0;
}

void vertex() {
	v_modulate = COLOR;
}

void fragment() {
	if (progress <= 0.0001) {
		COLOR = texture(TEXTURE, UV) * v_modulate;
	} else if (progress >= 0.9999) {
		COLOR = texture(next_texture, UV) * v_modulate;
	} else {
		float aspect = TEXTURE_PIXEL_SIZE.x / TEXTURE_PIXEL_SIZE.y;
		vec2 aspect_vec = vec2(aspect, 1.0);

		// Local transition progress driven by an organic noise wave (strictly 0..1 at ends).
		float mask = fbm(UV * noise_scale * 0.7);
		float local_p = clamp(progress * (1.0 + wave_spread) - mask * wave_spread, 0.0, 1.0);
		local_p = smoothstep(0.0, 1.0, local_p);
		float local_morph = sin(local_p * PI);

		vec2 flow = vec2(
			fbm(UV * noise_scale) - 0.5,
			fbm(UV * noise_scale + vec2(5.2, 1.3)) - 0.5
		) * 2.0;

		vec2 uv_a = UV + flow * warp_strength * aspect_vec * local_p;
		vec2 uv_b = UV - flow * warp_strength * aspect_vec * (1.0 - local_p);
		vec2 blur_radius = blur_amount * aspect_vec * local_morph;

		vec4 col_a = in_bounds(uv_a) ? texture(TEXTURE, uv_a) : vec4(0.0);
		vec4 col_b = in_bounds(uv_b) ? texture(next_texture, uv_b) : vec4(0.0);

		// Resolution-independent 2-ring blur with premultiplied alpha weighting.
		if (blur_radius.x > 0.00001 || blur_radius.y > 0.00001) {
			vec3 sum_rgb_a = col_a.rgb * col_a.a * 2.0;
			float sum_a_a = col_a.a * 2.0;
			vec3 sum_rgb_b = col_b.rgb * col_b.a * 2.0;
			float sum_a_b = col_b.a * 2.0;

			for (int i = 0; i < 8; i++) {
				float angle_in = float(i) * 0.78539816 + 0.39269908;
				vec2 off_in = vec2(cos(angle_in), sin(angle_in)) * blur_radius * 0.5;
				vec2 uv_a_in = uv_a + off_in;
				vec2 uv_b_in = uv_b + off_in;
				vec4 sa_in = in_bounds(uv_a_in) ? texture(TEXTURE, uv_a_in) : vec4(0.0);
				vec4 sb_in = in_bounds(uv_b_in) ? texture(next_texture, uv_b_in) : vec4(0.0);
				sum_rgb_a += sa_in.rgb * sa_in.a;
				sum_a_a += sa_in.a;
				sum_rgb_b += sb_in.rgb * sb_in.a;
				sum_a_b += sb_in.a;

				float angle_out = float(i) * 0.78539816;
				vec2 off_out = vec2(cos(angle_out), sin(angle_out)) * blur_radius;
				vec2 uv_a_out = uv_a + off_out;
				vec2 uv_b_out = uv_b + off_out;
				vec4 sa_out = in_bounds(uv_a_out) ? texture(TEXTURE, uv_a_out) : vec4(0.0);
				vec4 sb_out = in_bounds(uv_b_out) ? texture(next_texture, uv_b_out) : vec4(0.0);
				sum_rgb_a += sa_out.rgb * sa_out.a * 0.6;
				sum_a_a += sa_out.a * 0.6;
				sum_rgb_b += sb_out.rgb * sb_out.a * 0.6;
				sum_a_b += sb_out.a * 0.6;
			}

			float final_a_a = sum_a_a / 14.8;
			vec3 final_rgb_a = sum_a_a > 0.0001 ? (sum_rgb_a / sum_a_a) : vec3(0.0);
			col_a = vec4(final_rgb_a, final_a_a);

			float final_a_b = sum_a_b / 14.8;
			vec3 final_rgb_b = sum_a_b > 0.0001 ? (sum_rgb_b / sum_a_b) : vec3(0.0);
			col_b = vec4(final_rgb_b, final_a_b);
		}

		float w_a = 1.0 - local_p;
		float w_b = local_p;
		float out_a = col_a.a * w_a + col_b.a * w_b;
		vec3 out_rgb = out_a > 0.0001
			? (col_a.rgb * col_a.a * w_a + col_b.rgb * col_b.a * w_b) / out_a
			: vec3(0.0);

		// Tightens blurred alpha mid-transition for a liquid/metaball fusion look.
		float melt = ink_melt * local_morph;
		out_a = mix(out_a, smoothstep(0.32, 0.68, out_a), melt);

		COLOR = vec4(out_rgb, out_a) * v_modulate;
	}
}