// LEVEL TRANSITION: short, thick brush dabs paint the screen black, in a wave
// from the centre. Then a second wave of dabs removes the black.
// The dabs follow a swirl flow, like the strokes of painterly.gdshader.
// It does not read the screen. It only draws while a transition runs.
shader_type canvas_item;

// 0 = no paint, 1 = the screen is full of paint.
uniform float cover : hint_range(0.0, 1.0) = 0.0;
// 0 = the paint stays, 1 = the paint is removed.
uniform float reveal : hint_range(0.0, 1.0) = 0.0;
// A different value gives different dabs.
uniform float stroke_seed = 0.0;

// The number of dabs from the top to the bottom of the screen.
uniform float dabs_on_height : hint_range(4.0, 24.0, 1.0) = 9.0;
// Half of the length of a dab, and its radius (1 = one grid cell).
// Keep half_length + radius below 0.78, or the dabs get cut at cell borders.
uniform float half_length : hint_range(0.1, 0.55) = 0.5;
uniform float radius : hint_range(0.1, 0.4) = 0.23;
// How much a dab bends.
uniform float bend : hint_range(0.0, 1.5) = 0.7;
// How much the direction of the dabs turns across the screen.
uniform float swirl : hint_range(0.0, 3.0) = 1.5;
// The lightest grey of the paint (0 = pure black everywhere).
uniform float grey : hint_range(0.0, 0.2) = 0.07;

// The time line of a pass, in parts. SPREAD: the wave goes from the centre
// to the corners. LIFE: one dab grows. LATE: the latest start of a dab after
// the wave reaches it.
const float SPREAD = 0.7;
const float LIFE = 0.45;
const float LATE = 0.18;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
			mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x),
			f.y);
}

// When the wave reaches a point (0 = first, 1 = last). The front is uneven.
float wave(vec2 p, vec2 centre, float s) {
	return length(p - centre) / length(centre) * 0.8 + noise(p * 0.35 + s) * 0.2;
}

// One pass of dabs. p: the pixel in grid cells. amount: the progress (0 to 1).
// Returns x = how much paint is on the pixel (0 to 1), y = the grey of it.
vec2 dab_pass(vec2 p, vec2 centre, float amount, float s) {
	float t = amount * (SPREAD + LIFE + LATE + 0.1);
	// A flat fill comes after the dabs of a place are complete. It closes the
	// small holes between them, so at amount 1 the screen is 100% covered:
	// wave <= 1, so the fill starts at SPREAD + LATE + LIFE + 0.02 or before,
	// and it is complete 0.06 later = the end of the time line.
	float fill_start = wave(p, centre, s) * SPREAD + LATE + LIFE + 0.02;
	float alpha = smoothstep(0.0, 0.06, t - fill_start);
	float value = grey * 0.25;
	// Three grids of dabs. Each is moved a part of a cell and starts later.
	for (int layer = 0; layer < 3; layer++) {
		vec2 shift = float(layer) * vec2(0.37, 0.61);
		vec2 q = p + shift;
		vec2 cell = floor(q);
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec2 c = cell + vec2(float(i), float(j));
				vec2 id = c + s + float(layer) * 37.0;
				float h1 = hash(id);
				float h2 = hash(id + 11.3);
				float h3 = hash(id + 23.7);
				vec2 mid = c + 0.5 + (vec2(h1, h2) - 0.5) * 0.3;
				float start = wave(mid - shift, centre, s) * SPREAD + h3 * 0.1 + float(layer) * 0.05;
				float grow = clamp((t - start) / LIFE, 0.0, 1.0);
				if (grow <= 0.0) {
					continue;
				}
				// Fast at the start, slow at the end, like a brush that lands.
				grow = 1.0 - (1.0 - grow) * (1.0 - grow);
				// The direction follows a smooth swirl field.
				float angle = noise(mid * 0.18 + s) * TAU * swirl + (h3 - 0.5) * 0.6;
				vec2 dir = vec2(cos(angle), sin(angle));
				// The dab is a capsule. It starts at one end and grows to the other.
				vec2 across = vec2(-dir.y, dir.x);
				vec2 rel = q - (mid - dir * half_length);
				// A little bend: the middle of the dab moves to one side.
				float u = dot(rel, dir) / (2.0 * half_length);
				rel -= across * (h2 - 0.5) * bend * u * (1.0 - u);
				float along = clamp(dot(rel, dir), 0.0, 2.0 * half_length * grow);
				float dist = length(rel - dir * along);
				// Bristles: the edge and the grey change across the dab.
				float side = dot(rel, across);
				float bristle = noise(vec2(side * 16.0, h1 * 50.0));
				// The end of the dab is thinner and dry: the bristles leave gaps.
				float tail = smoothstep(0.5, 1.0, u);
				float r = radius * min(grow * 4.0, 1.0) * (1.0 - 0.4 * tail) * (0.8 + 0.2 * bristle);
				float dab = 1.0 - smoothstep(r - 0.04, r, dist);
				dab *= 1.0 - tail * smoothstep(0.45, 0.6, noise(vec2(side * 34.0, h2 * 50.0)));
				alpha = max(alpha, dab);
				value = mix(value, grey * (0.15 + 0.55 * h2 + 0.3 * bristle), dab);
			}
		}
	}
	return vec2(alpha, value);
}

void fragment() {
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 p = UV * vec2(aspect, 1.0) * dabs_on_height;
	vec2 centre = vec2(aspect, 1.0) * dabs_on_height * 0.5;
	vec2 paint = dab_pass(p, centre, cover, stroke_seed);
	float alpha = paint.x;
	if (reveal > 0.0) {
		alpha *= 1.0 - dab_pass(p, centre, reveal, stroke_seed + 17.0).x;
	}
	COLOR = vec4(vec3(paint.y), alpha);
}
