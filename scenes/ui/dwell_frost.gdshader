// Frost and snow on the card under a hand while the hand holds still to
// click it (see DwellButton): frost creeps around the card, clockwise from
// the top left, in little ice crystals, and closes at the click; its head
// glitters. Inside, snow piles up from the bottom in a soft drift, with
// flakes falling onto it, and fills the card at the click. The rectangle is
// the card grown by [margin] on every side, so that the frost has room.
shader_type canvas_item;

// How far the dwell is, from 0 (the hand just came) to 1 (the click).
uniform float progress : hint_range(0.0, 1.0) = 0.0;
// The size of the rectangle, in pixels.
uniform vec2 size = vec2(400.0, 100.0);
uniform float margin = 26.0;

const vec3 ICE = vec3(0.72, 0.88, 1.0);
const vec3 ICE_DEEP = vec3(0.35, 0.6, 0.9);
const vec3 SNOW = vec3(0.97, 0.99, 1.0);
const vec3 SNOW_SHADE = vec3(0.7, 0.82, 0.96);
const vec3 INK = vec3(0.12, 0.2, 0.35);
// Outside the gold border of a lit card (grown by 6 px, 6 px thick).
const float FROST_FROM = 9.0;
const float FROST_WIDTH = 13.0;
const float CRYSTAL = 13.0;
const float SNOW_ALPHA = 0.32;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float box(vec2 p, vec2 half_size) {
	vec2 q = abs(p) - half_size;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
}

// Where along the edge of the box the point lies, from 0 at the top left,
// clockwise, to 1 back there.
float along_edge(vec2 p, vec2 h) {
	float perimeter = 4.0 * (h.x + h.y);
	float s;
	if (h.y - abs(p.y) < h.x - abs(p.x)) {
		s = p.y < 0.0 ? p.x + h.x : 2.0 * h.x + 2.0 * h.y + (h.x - p.x);
	} else {
		s = p.x > 0.0 ? 2.0 * h.x + (p.y + h.y) : 4.0 * h.x + 2.0 * h.y + (h.y - p.y);
	}
	return clamp(s / perimeter, 0.0, 1.0);
}

// A six-armed ice crystal in a cell of the grid: how much of it is here.
float crystal(vec2 p) {
	vec2 cell = floor(p / CRYSTAL);
	vec2 at = (vec2(hash(cell), hash(cell + 5.3)) * 0.5 + 0.25) * CRYSTAL;
	vec2 q = p - cell * CRYSTAL - at;
	float r = length(q);
	float reach = CRYSTAL * (0.35 + 0.3 * hash(cell + 2.1));
	float turn = hash(cell + 9.7) * 1.05;
	float a = atan(q.y, q.x) + turn;
	float arms = pow(abs(cos(3.0 * a)), 40.0);
	// Little side branches on the arms.
	float twigs = pow(abs(cos(3.0 * a + 0.52)), 60.0) * step(reach * 0.45, r);
	float body = max(arms, twigs * 0.8) * (1.0 - smoothstep(reach * 0.8, reach, r));
	return clamp(body + (1.0 - smoothstep(0.0, 2.0, r)), 0.0, 1.0);
}

vec4 over(vec4 below, vec4 above) {
	float alpha = above.a + below.a * (1.0 - above.a);
	if (alpha <= 0.0) {
		return vec4(0.0);
	}
	vec3 rgb = (above.rgb * above.a + below.rgb * below.a * (1.0 - above.a)) / alpha;
	return vec4(rgb, alpha);
}

void fragment() {
	vec2 p = (UV - 0.5) * size;
	vec2 h = size * 0.5 - margin;
	float d = box(p, h);
	vec4 colour = vec4(0.0);

	// The snow inside: it piles up from the bottom in a drift whose top
	// waves and drifts slowly, and reaches the top at the click.
	if (d < 0.0) {
		float x = p.x + h.x;
		float from_bottom = h.y - p.y;
		float wave = sin(x * 0.045 + TIME * 0.6) * 4.0 + sin(x * 0.11 - TIME * 0.9) * 2.0;
		float level = progress * (2.0 * h.y + 10.0) - 6.0 + wave * min(1.0, progress * 4.0);
		float depth = level - from_bottom;
		float snow = smoothstep(-1.0, 1.0, depth) * step(0.001, progress);
		// Lit on the crest, shaded blue below it.
		vec3 tint = mix(SNOW, SNOW_SHADE, smoothstep(2.0, 26.0, depth) * 0.6);
		tint = mix(tint, vec3(1.0), exp(-abs(depth - 1.5) * 0.6) * 0.8);
		colour = vec4(tint, snow * SNOW_ALPHA);
		// Flakes falling onto the drift.
		vec2 fall = vec2(x + sin(TIME * 1.3 + from_bottom * 0.05) * 6.0, p.y - TIME * 40.0);
		vec2 cell = floor(fall / 22.0);
		vec2 in_cell = fract(fall / 22.0) - 0.5;
		vec2 spot = (vec2(hash(cell), hash(cell + 1.7)) - 0.5) * 0.6;
		float flake = (1.0 - smoothstep(0.06, 0.12, length(in_cell - spot)))
			* step(hash(cell + 3.3), 0.4) * step(depth, 0.0) * step(0.001, progress);
		colour = over(colour, vec4(SNOW, flake * 0.85));
	}

	// The frost around the card, laid as far as the dwell came.
	float band = smoothstep(FROST_FROM - 1.0, FROST_FROM, d)
		* (1.0 - smoothstep(FROST_FROM + FROST_WIDTH - 1.0, FROST_FROM + FROST_WIDTH, d));
	float where = along_edge(p, h);
	float edge = 1.5 / (4.0 * (h.x + h.y));
	float laid = (1.0 - smoothstep(progress - edge, progress + edge, where)) * step(0.001, progress);
	if (band > 0.0 && progress > 0.0) {
		float ice = crystal(p);
		vec3 frost = mix(ICE_DEEP, SNOW, ice);
		// The head of the frost glitters.
		float head = exp(-abs(where - progress) * 260.0);
		float twinkle = 0.6 + 0.4 * sin(TIME * 14.0 + hash(floor(p / 4.0)) * 6.28);
		frost = mix(frost, vec3(1.0), head * twinkle);
		float alpha = band * mix(0.06, mix(0.55, 1.0, ice), laid);
		alpha = max(alpha, band * head);
		colour = over(colour, vec4(frost, alpha));
	}

	// A thin dark line on both sides of the frost, so that it reads on the
	// white of the snow and of the cards (faint ahead of the frost).
	float line = exp(-abs(d - FROST_FROM) / 0.7) + exp(-abs(d - FROST_FROM - FROST_WIDTH) / 0.7);
	colour = over(colour, vec4(INK, clamp(line, 0.0, 1.0) * mix(0.08, 0.5, laid) * step(0.001, progress)));

	COLOR = colour;
}
