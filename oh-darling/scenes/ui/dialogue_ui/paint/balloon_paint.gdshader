// BALLOON PAINT: the dark background of the dialogue panel, as paint (D73).
// The panel is made of many brush strokes. At the open, each stroke paints
// itself along its length, one after the other, from the top to the bottom.
// The strokes stay visible in the finished panel (each one has its own tone
// and its bristle lines). The left edge is rough, with bristle tails, and it
// changes "boil_fps" times each second.
// dialogue_balloon.gd animates "progress" and sets "rect_size".
// The rect is wider than the panel: the panel starts at "edge", and the
// space at the left of it is for the rough edge.
shader_type canvas_item;

group_uniforms animation;
/// 0 = no paint, 1 = the panel is fully painted.
uniform float progress : hint_range(0.0, 1.0) = 1.0;
/// The part of the open that one stroke needs to paint itself.
uniform float stroke_duration : hint_range(0.05, 1.0) = 0.38;
/// The size of this rect in pixels. The script sets it.
uniform vec2 rect_size = vec2(960.0, 1080.0);
/// The place of the panel edge in this rect (0 = left border, 1 = right border).
uniform float edge : hint_range(0.0, 1.0) = 0.28;

group_uniforms colours;
uniform vec4 paint_color : source_color = vec4(0.04, 0.04, 0.05, 0.93);
uniform vec3 accent_color : source_color = vec3(0.98, 0.78, 0.459);
/// How different the tone of each stroke is. 0 = a flat panel.
uniform float stroke_contrast : hint_range(0.0, 0.2) = 0.03;
/// The lighter strokes are a little warm, the darker ones a little cool.
uniform float warmth : hint_range(0.0, 1.0) = 0.35;
/// The strength of the bristle lines in a stroke.
uniform float bristles : hint_range(0.0, 1.0) = 0.8;
/// The light rim at the head of a stroke while it paints.
uniform float wet_rim : hint_range(0.0, 0.5) = 0.14;
/// The thin gold line inside the edge. 0 = no line.
uniform float accent_opacity : hint_range(0.0, 1.0) = 0.45;

group_uniforms brush;
/// The length and the width of the space for one stroke (pixels). A stroke
/// is larger than its space, so the strokes overlap.
uniform vec2 stroke_size = vec2(250.0, 140.0);
/// How far the edge moves in and out (pixels).
uniform float edge_rough : hint_range(0.0, 60.0) = 14.0;
/// The longest bristle tail at the left of the edge (pixels).
uniform float tail_length : hint_range(0.0, 200.0) = 70.0;
/// The spatter dots at the left of the edge. 0 = no dots.
uniform float spatter : hint_range(0.0, 1.0) = 0.5;
/// The edge changes this many times each second. 0 = still.
uniform float boil_fps : hint_range(0.0, 12.0) = 3.0;
/// How far the boil moves the edge (pixels).
uniform float boil_amount : hint_range(0.0, 20.0) = 4.0;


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


// One layer of brush strokes: a grid of spaces, one stroke in each, with its
// own place, turn, size, tone and start time. A stroke is larger than its
// space, so the pixel also looks at the 8 spaces around its own.
// "cover" is how much paint is on the pixel, "tone" is the tone of the top
// stroke, "rim" is the wet rim of a stroke that paints now.
void add_strokes(vec2 px, float layer, float base_angle, inout float cover, inout float tone, inout float rim) {
	vec2 grid = px / stroke_size + layer * 0.5;
	vec2 base = floor(grid);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 cell = base + vec2(float(i), float(j));
			vec2 id = cell + layer * 17.0;
			float h1 = hash(id);
			float h2 = hash(id + 3.7);
			float h3 = hash(id + 8.1);
			float h4 = hash(id + 12.3);
			vec2 centre = (cell - layer * 0.5 + 0.5 + (vec2(h1, h2) - 0.5) * 0.5) * stroke_size;
			float turn = base_angle + (h3 - 0.5) * 0.4;
			vec2 d = px - centre;
			float c = cos(turn);
			float s = sin(turn);
			// x goes along the stroke, y goes across it.
			vec2 local = vec2(d.x * c + d.y * s, -d.x * s + d.y * c);
			float half_length = stroke_size.x * (0.55 + h4 * 0.2);
			float half_width = stroke_size.y * (0.32 + h1 * 0.15);

			// The start time: from the top to the bottom, a little from the
			// right to the left, and a little by chance.
			float order = clamp(centre.y / rect_size.y, 0.0, 1.0) * 0.6
					+ (1.0 - clamp(centre.x / rect_size.x, 0.0, 1.0)) * 0.15
					+ h2 * 0.25;
			float start = order * (1.0 - stroke_duration);
			float painted = clamp((progress - start) / stroke_duration, 0.0, 1.0);
			painted = 1.0 - (1.0 - painted) * (1.0 - painted);
			float head = -half_length + 2.0 * half_length * painted;

			// The shape: thinner at the two ends, with a rough side.
			float along = local.x / half_length;
			float taper = sqrt(max(1.0 - along * along * along * along * along * along, 0.0));
			float side = (value_noise(vec2(local.x * 0.035, h3 * 40.0)) - 0.5) * half_width * 0.45 * taper;
			float width = half_width * taper + side;
			// Bristle lines along the stroke.
			float streak = value_noise(vec2(local.y * 0.45 + h4 * 50.0, local.x * 0.006));
			// The head of a stroke that paints now is ragged: each bristle is
			// at a different place.
			float ragged_head = head + (streak - 0.5) * 70.0 * (1.0 - painted);
			float alpha = smoothstep(width, width - 3.0, abs(local.y))
					* smoothstep(ragged_head, ragged_head - 6.0, local.x)
					* step(0.001, painted);
			// Near its end the brush is dry: the dark lines become gaps.
			alpha *= 1.0 - smoothstep(0.45, 1.0, along) * step(streak, 0.45);

			float stroke_tone = (h2 - 0.5) * 2.0 * stroke_contrast
					+ (streak - 0.5) * 2.0 * stroke_contrast * bristles;
			tone = mix(tone, stroke_tone, alpha);
			cover = max(cover, alpha);
			rim = max(rim, alpha * smoothstep(60.0, 0.0, head - local.x) * (1.0 - painted));
		}
	}
}


void fragment() {
	vec2 px = UV * rect_size;
	float edge_px = edge * rect_size.x;
	float boil = floor(TIME * boil_fps) * 5.37;

	// The left edge of the paint: a slow wave, a boil, and bristle tails.
	float wave = (value_noise(vec2(px.y * 0.012, 1.3)) - 0.5) * 2.0 * edge_rough;
	float shiver = (value_noise(vec2(px.y * 0.05, boil)) - 0.5) * 2.0 * boil_amount;
	float bristle = value_noise(vec2(px.y * 0.42, 7.7));
	float tail = pow(bristle, 5.0) * tail_length + pow(value_noise(vec2(px.y * 0.11, 3.1)), 3.0) * tail_length * 0.35;
	float left = edge_px + wave + shiver - tail;
	float inside = smoothstep(left - 1.0, left + 1.0, px.x);

	// The brush strokes: one layer that is almost level, one that leans.
	float cover = 0.0;
	float tone = 0.0;
	float rim = 0.0;
	if (inside > 0.0) {
		add_strokes(px, 0.0, 0.06, cover, tone, rim);
		add_strokes(px, 1.0, -0.35, cover, tone, rim);
	}
	// At the end of the open, a flat layer closes the gaps between the strokes.
	float fill = smoothstep(0.6, 1.0, progress);
	vec3 color = paint_color.rgb + tone + vec3(tone, 0.0, -tone * 0.5) * warmth + rim * wet_rim;
	float alpha = paint_color.a * inside * max(cover, fill);

	// Spatter dots at the left of the edge. They come at the end.
	vec2 cell = floor(px / 46.0);
	vec2 dot_centre = (cell + vec2(0.25 + hash(cell + 3.0) * 0.5, 0.25 + hash(cell + 9.0) * 0.5)) * 46.0;
	float dot_radius = (2.0 + hash(cell + 5.0) * 5.0) * smoothstep(0.75, 1.0, progress);
	float is_dot = step(1.0 - spatter * 0.22, hash(cell))
			* step(px.x, edge_px + 10.0) * step(edge_px - 150.0, px.x);
	float dot_alpha = is_dot * smoothstep(dot_radius, dot_radius - 1.5, distance(px, dot_centre))
			* step(0.5, dot_radius) * paint_color.a;
	alpha = max(alpha, dot_alpha);

	// The thin gold line inside the edge. A dry brush: it has gaps. It paints
	// from the top in the second half of the open.
	float line_x = edge_px + edge_rough + 12.0 + (value_noise(vec2(px.y * 0.02, 5.5)) - 0.5) * 6.0;
	float line_width = 1.0 + value_noise(vec2(px.y * 0.07, 2.2)) * 1.8;
	float dry = smoothstep(0.3, 0.5, value_noise(vec2(px.y * 0.16, 8.8)));
	float line_painted = step(UV.y, smoothstep(0.55, 1.0, progress) * 1.05);
	float gold = smoothstep(line_width, line_width - 1.0, abs(px.x - line_x)) * dry * line_painted * accent_opacity;
	color = mix(color, accent_color, gold * inside * max(cover, fill));

	COLOR = vec4(color, alpha);
}
