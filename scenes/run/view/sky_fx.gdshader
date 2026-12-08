// The air over the run (DESIGN.md, 6.1), laid over RoadView: falling snow,
// the glare of the sun on the snow and a soft vignette. It draws only light
// on top and reads nothing of the screen, so it costs little on a small
// laptop (the vision needs the processor).
//
// The flakes fall in three layers, the near ones bigger, faster and blurrier;
// they drift with the [code]wind[/code] (the curves and the skier's turns)
// and rush past faster at [code]speed[/code], as if she skied into them.

shader_type canvas_item;

uniform float time = 0.0;

// How thickly it snows: 0 not at all, 1 a powder day.
uniform float snowfall = 0.3;

// Sideways drift of the flakes, about -1..1.
uniform float wind = 0.0;

// The skier's speed as a share of her top speed, 0..1.
uniform float speed = 0.0;

// The glare of the sun: 0 indoors or under clouds, 1 a bright day.
uniform float sun = 1.0;

// The width over the height of the view.
uniform float aspect = 1.777;

// The horizon, as a share of the height of the view.
uniform float horizon = 0.3;

// How deep the skier is in a patch of fog (DESIGN.md, 7.2): 0 clear, 1 in its
// middle. The fog of the distance is painted by RoadView; here a veil over
// everything near, with wisps drifting past, and the glare of the sun gone.
uniform float fog = 0.0;
uniform vec4 fog_color : source_color = vec4(0.9, 0.93, 0.97, 1.0);

float hash(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x),
		u.y);
}

// Soft wisps of fog, stretched sideways, rushing past at the skier's speed.
float wisps(vec2 uv) {
	vec2 p = uv * vec2(aspect * 1.6, 4.0);
	p.y -= time * (0.25 + 1.2 * speed);
	p.x += time * (0.08 + 0.3 * wind);
	float sum = 0.0;
	float amp = 0.5;
	for (int k = 0; k < 4; k++) {
		sum += amp * value_noise(p);
		p = p * 2.07 + vec2(3.1, 1.7);
		amp *= 0.5;
	}
	return sum;
}

// One layer of flakes: [param density] of the cells hold a flake.
float flakes(vec2 uv, float cells, float fall, float size, float density, float blur) {
	vec2 p = uv * vec2(cells * aspect, cells);
	p.y -= time * fall;
	p.x -= time * wind * fall * 0.6;
	// The flakes sway a little as they fall.
	p.x += sin(p.y * 0.7 + time * 0.8) * 0.25;
	vec2 cell = floor(p);
	vec2 in_cell = fract(p) - 0.5;
	float h = hash(cell);
	if (h > density) {
		return 0.0;
	}
	vec2 at = vec2(hash(cell + 3.1), hash(cell + 7.7)) - 0.5;
	at *= 0.6;
	float r = size * (0.6 + 0.4 * hash(cell + 1.3));
	float d = length(in_cell - at);
	return 1.0 - smoothstep(r * (1.0 - blur), r, d);
}

void fragment() {
	vec2 uv = UV;
	vec3 light = vec3(0.0);
	float alpha = 0.0;

	// The glare of the sun of the backdrop (upper right), and a soft shine over the
	// snow towards the bottom.
	vec2 sun_at = vec2(0.82, 0.075);
	vec2 to_sun = (uv - sun_at) * vec2(aspect, 1.0);
	float glow = exp(-dot(to_sun, to_sun) * 1.6) * 0.45;
	float angle = atan(to_sun.y, to_sun.x);
	float rays = pow(max(0.0, sin(angle * 9.0 + 0.6)), 8.0) * exp(-length(to_sun) * 2.2) * 0.18;
	float shine = smoothstep(horizon, 1.0, uv.y) * 0.06;
	float glare = (glow + rays + shine) * sun * (1.0 - 0.9 * fog);
	light += vec3(1.0, 0.97, 0.88) * glare;
	alpha += glare;

	// The falling snow; faster past the skier at speed.
	if (snowfall > 0.0) {
		float rush = 1.0 + speed * 2.5;
		float far = flakes(uv, 26.0, 1.4 * rush, 0.10, 0.35 * snowfall, 0.3);
		float mid = flakes(uv + 0.37, 14.0, 2.2 * rush, 0.12, 0.30 * snowfall, 0.5);
		float near = flakes(uv + 0.71, 7.0, 3.4 * rush, 0.10, 0.22 * snowfall, 0.8);
		float flake = max(far * 0.55, max(mid * 0.8, near * 0.7));
		float cover = flake * 0.9;
		light = light * (1.0 - cover) + vec3(cover);
		alpha = alpha * (1.0 - cover) + cover;
	}

	// The veil of the fog: thin over the skier, with wisps drifting past,
	// thicker towards the top and the edges, where the eye looks far.
	if (fog > 0.0) {
		float far = 1.0 - smoothstep(0.0, 0.75, uv.y);
		float edge = smoothstep(0.25, 0.5, abs(uv.x - 0.5));
		float veil = fog * clamp(0.12 + 0.3 * far + 0.15 * edge + 0.35 * (wisps(uv) - 0.4), 0.0, 0.8);
		light = light * (1.0 - veil) + fog_color.rgb * veil;
		alpha = alpha * (1.0 - veil) + veil;
	}

	// A soft cool vignette, darker at the corners; the fog washes it out.
	vec2 off = (uv - 0.5) * vec2(aspect / 1.777, 1.0);
	float vignette = smoothstep(0.45, 0.95, length(off)) * 0.28 * (1.0 - 0.7 * fog);
	// The light (premultiplied by its alpha) over the dark corners.
	alpha = clamp(alpha, 0.0, 1.0);
	float out_alpha = alpha + vignette * (1.0 - alpha);
	vec3 dark = vec3(0.12, 0.18, 0.32);
	vec3 color = light + dark * vignette * (1.0 - alpha);
	COLOR = vec4(color / max(out_alpha, 0.001), out_alpha);
}
