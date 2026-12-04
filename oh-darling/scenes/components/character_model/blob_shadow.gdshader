// ==============================================================================
//  BLOB SHADOW  (CharacterModel)
// ==============================================================================
//  TASK
//    A soft dark disc under a character. It replaces the real shadow of
//    the character, so the painterly filter can paint it with the
//    character (D36). CharacterModel makes the disc and sets this shader.
// ==============================================================================
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// How dark the centre of the disc is.
uniform float opacity : hint_range(0.0, 1.0) = 0.5;
uniform vec3 color : source_color = vec3(0.04, 0.05, 0.1);

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = color;
	ALPHA = opacity * (1.0 - smoothstep(0.3, 1.0, d));
}
