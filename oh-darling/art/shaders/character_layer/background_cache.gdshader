// ==============================================================================
//  BACKGROUND CACHE  (character_layer.gd, D36)
// ==============================================================================
//  TASK
//    Keep an image of the world WITHOUT the characters. Where there is no
//    character, it is the real 3D image. Where there is a character (the
//    mask), it keeps the background that it saw there in earlier frames,
//    moved with the camera (pan and zoom).
//
//  HOW IT WORKS
//    Two SubViewports take turns (character_layer.gd): each frame, one of
//    them draws this ColorRect and reads the other one (prev_tex), which has
//    the cache of the last frame. Alpha = 1 where the
//    background is known, 0 where it is not known yet (a character stood
//    there since the start, or an NPC that never moves). There it blends the
//    nearest pixels around the character (inpaint()).
// ==============================================================================
shader_type canvas_item;
render_mode unshaded, blend_disabled;

// The cache of the last frame (the other cache viewport).
uniform sampler2D prev_tex : filter_linear, repeat_disable;
// The real 3D image, and the character mask (alpha).
uniform sampler2D raw_tex : filter_linear, repeat_disable;
uniform sampler2D mask_tex : filter_linear, repeat_disable;
// Where the content of a pixel was in the last frame:
// prev_uv = (uv - 0.5) * prev_scale + 0.5 + prev_shift.
uniform float prev_scale = 1.0;
uniform vec2 prev_shift = vec2(0.0);
// true = forget the cache (first frame, new size, camera cut).
uniform bool reset = true;

// The mask, a little larger than the character (the mask is half size).
float mask_wide(vec2 uv, vec2 texel) {
	float m = texture(mask_tex, uv).a;
	m = max(m, texture(mask_tex, uv + vec2(texel.x, 0.0)).a);
	m = max(m, texture(mask_tex, uv - vec2(texel.x, 0.0)).a);
	m = max(m, texture(mask_tex, uv + vec2(0.0, texel.y)).a);
	m = max(m, texture(mask_tex, uv - vec2(0.0, texel.y)).a);
	return m;
}

// The nearest pixels outside the mask, to the left, right, up and down,
// blended by the inverse of their distance.
vec3 inpaint(vec2 uv, vec2 texel, vec3 fallback) {
	const vec2 DIRS[4] = vec2[](vec2(1.0, 0.0), vec2(-1.0, 0.0), vec2(0.0, 1.0), vec2(0.0, -1.0));
	vec3 sum = vec3(0.0);
	float weight = 0.0;
	for (int d = 0; d < 4; d++) {
		vec2 step_uv = DIRS[d] * texel * 2.0;
		for (int k = 1; k <= 32; k++) {
			vec2 q = uv + step_uv * float(k);
			if (any(lessThan(q, vec2(0.0))) || any(greaterThan(q, vec2(1.0)))) {
				break;
			}
			if (mask_wide(q, texel) < 0.02) {
				float w = 1.0 / float(k);
				sum += texture(raw_tex, q + step_uv).rgb * w;
				weight += w;
				break;
			}
		}
	}
	return weight > 0.0 ? sum / weight : fallback;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 texel = 1.0 / vec2(textureSize(mask_tex, 0));
	vec3 raw = texture(raw_tex, uv).rgb;
	float m = smoothstep(0.02, 0.3, mask_wide(uv, texel * 1.5));
	if (m <= 0.0) {
		COLOR = vec4(raw, 1.0);
	} else {
		vec2 prev_uv = (uv - 0.5) * prev_scale + 0.5 + prev_shift;
		bool inside = all(greaterThanEqual(prev_uv, vec2(0.0))) && all(lessThanEqual(prev_uv, vec2(1.0)));
		vec4 prev = (reset || !inside) ? vec4(0.0) : texture(prev_tex, prev_uv);
		vec3 fill = raw;
		if (prev.a < 0.99) {
			// Not known yet: blend the nearest pixels that are not a
			// character, in 4 directions (a smooth fill, no streaks).
			fill = inpaint(uv, texel, raw);
		}
		vec3 bg = mix(fill, prev.rgb, prev.a);
		COLOR = vec4(mix(raw, bg, m), mix(1.0, prev.a, m));
	}
}
