// Draws a texture with alpha = 1 (the background cache keeps data in alpha).
shader_type canvas_item;
render_mode unshaded, blend_disabled;

void fragment() {
	COLOR = vec4(texture(TEXTURE, UV).rgb, 1.0);
}
