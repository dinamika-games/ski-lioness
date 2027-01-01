// The face of a card of the screens (see DwellButton), drawn behind its
// title: a sheet of warm paper with rounded corners and a soft shadow, a
// faint grain of the paper, a cap of snow along its top edge (over the band
// of the card's colour, when it has one) and a dark outline. Under a hand,
// the card lifts: its shadow grows, its rim glows gold and a gleam of light
// sweeps slowly across the paper. A card which cannot be pressed is grey.
// The rectangle is the card grown by [margin] on every side, so that the
// shadow and the glow have room.
shader_type canvas_item;

// The size of the rectangle, in pixels.
uniform vec2 size = vec2(400.0, 200.0);
uniform float margin = 24.0;
// How far the card is lit by a hand, from 0 to 1 (eased by the card).
uniform float lit : hint_range(0.0, 1.0) = 0.0;
// 1 when the card can be pressed, 0 when it is grey.
uniform float enabled : hint_range(0.0, 1.0) = 1.0;
// The colour of the band at the top; transparent for none.
uniform vec4 band = vec4(0.0);
// A seed of the card, so that the snow caps of the cards differ.
uniform float seed = 0.0;

const vec3 PAPER_TOP = vec3(1.0, 0.988, 0.955);
const vec3 PAPER_BOTTOM = vec3(0.98, 0.945, 0.88);
const vec3 PAPER_OFF = vec3(0.83, 0.81, 0.77);
const vec3 INK = vec3(0.118, 0.165, 0.227);
const vec3 GOLD = vec3(0.949, 0.757, 0.306);
const vec3 GOLD_DEEP = vec3(0.82, 0.55, 0.12);
const vec3 SNOW = vec3(0.98, 0.99, 1.0);
const vec3 SNOW_SHADE = vec3(0.68, 0.8, 0.95);
const float RADIUS = 16.0;
// The card grows by this many pixels to each side when lit.
const float GROW = 6.0;
const float BAND = 26.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

// The signed distance to a box with rounded corners.
float rounded_box(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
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
	vec2 h = size * 0.5 - margin + GROW * lit;
	float d = rounded_box(p, h, RADIUS);
	vec4 colour = vec4(0.0);

	// The shadow: soft, below and to the right, farther when the card lifts.
	vec2 drop = vec2(4.0, 7.0) + vec2(2.0, 5.0) * lit;
	float blur = 7.0 + 6.0 * lit;
	float shade = rounded_box(p - drop, h, RADIUS);
	colour = vec4(vec3(0.05, 0.08, 0.16), (1.0 - smoothstep(-blur, blur, shade)) * 0.38);

	// The glow around a lit card.
	float pulse = 0.85 + 0.15 * sin(TIME * 3.0);
	float glow = exp(-max(d, 0.0) / 7.0) * step(0.0, d) * lit * pulse;
	colour = over(colour, vec4(GOLD, glow * 0.7));

	if (d < 1.0) {
		// The paper: lighter at the top, with a faint grain and darker corners.
		float from_top = p.y + h.y;
		float down = clamp(from_top / (2.0 * h.y), 0.0, 1.0);
		vec3 paper = mix(PAPER_TOP, PAPER_BOTTOM, down);
		float grain = noise(p * 0.35) * 0.6 + noise(p * 1.3) * 0.4;
		paper *= 0.975 + 0.035 * grain;
		paper *= 1.0 - 0.06 * smoothstep(-40.0, 0.0, d);
		paper = mix(PAPER_OFF * (0.97 + 0.03 * grain), paper, enabled);

		// The band of the card's colour at the top.
		float in_band = (1.0 - smoothstep(BAND - 1.0, BAND, from_top)) * band.a;
		paper = mix(paper, band.rgb * (0.92 + 0.08 * grain), in_band);

		// A gleam of light sweeping across a lit card.
		float sweep = fract(TIME * 0.35);
		float across = (p.x + p.y * 0.6) / (2.0 * (h.x + 0.6 * h.y)) + 0.5;
		float gleam = exp(-pow((across - mix(-0.3, 1.3, sweep)) * 9.0, 2.0));
		paper = mix(paper, vec3(1.0, 0.98, 0.9), gleam * lit * 0.35);

		colour = over(colour, vec4(paper, 1.0 - smoothstep(-0.5, 0.5, d)));
	}

	// The outline: dark ink, or thicker gold when lit.
	float width = mix(3.0, 6.0, lit);
	float rim = 1.0 - smoothstep(width * 0.5 - 0.75, width * 0.5 + 0.75, abs(d + width * 0.5));
	vec3 rim_colour = mix(INK, mix(GOLD_DEEP, GOLD, 0.5 + 0.5 * pulse), lit);
	rim_colour = mix(mix(INK, PAPER_OFF, 0.4), rim_colour, max(enabled, lit));
	colour = over(colour, vec4(rim_colour, rim));

	// The pillow of snow lying on the top edge: it bulges above the card and
	// hangs over its edge in soft waves, with a few drips, lit on top and
	// shaded blue below, with its own outline. It tapers off at the corners.
	float from_top = p.y + h.y;
	float x = p.x + seed * 97.0;
	float reach = h.x + 3.0;
	float taper = smoothstep(reach, reach - 26.0, abs(p.x));
	float bulge = (3.0 + 7.0 * noise(vec2(x * 0.03, seed + 2.0))) * taper;
	float lip = (5.0 + 4.0 * noise(vec2(x * 0.05, seed)) + 2.0 * noise(vec2(x * 0.15, seed + 4.0)))
		* taper;
	float drip = pow(max(0.0, sin(x * 0.07 + seed * 3.0)), 24.0) * 7.0;
	lip += drip * step(0.55, noise(vec2(x * 0.02, seed + 9.0))) * taper;
	float outside = max(max(-bulge - from_top, from_top - lip), abs(p.x) - reach);
	if (taper > 0.0 && outside < 2.5) {
		float inside = 1.0 - smoothstep(-0.6, 0.6, outside);
		float depth = clamp((from_top + bulge) / max(bulge + lip, 1.0), 0.0, 1.0);
		vec3 snow = mix(SNOW, SNOW_SHADE, smoothstep(0.35, 1.0, depth) * 0.85);
		snow = mix(snow, vec3(1.0), exp(-(from_top + bulge) * 0.5) * 0.7);
		snow = mix(snow * 0.92, snow, enabled);
		colour = over(colour, vec4(snow, inside));
		float line = 1.0 - smoothstep(0.6, 1.8, abs(outside - 0.6));
		colour = over(colour, vec4(INK, line * mix(0.55, 0.85, enabled)));
	}

	COLOR = colour;
}
