// The snow of the run (DESIGN.md, 6.1), drawn by RoadView.
//
// The view draws everything through this shader. The sun carries its UV
// around -OFFSET (-1..1 across its square, see RoadView._draw_sun), a ring of
// a booster around (0, -2 OFFSET) (see Drawings.booster_rings). The strips of the slope
// carry the world in their UV: x the metres across from the middle of the
// run, y the metres down the run, both plus OFFSET, so that the shader tells
// them from the other pictures (whose UV stays within 0..1). Their vertex
// colour carries the fog in red (0 near, up to 0.6 far).
//
// The snow is lit by the sun of the backdrop (ahead and to the right) and by
// the blue sky: skied snow on the piste, bumpy here and scraped to ice there,
// crossed by old tracks; drifts, pillows and wind-sculpted ridges in the deep
// snow beside it; a berm at the edge, and glitter where the crystals catch
// the sun.
//
// NOTE (mristin):
// The noise comes from tiling textures made once at the start (see
// RoadView.snow_textures): computing it for every pixel cost more than half
// of the frame rate on a laptop with Intel HD graphics (30 -> 13 frames a
// second). The mipmaps of the textures also keep the far snow from
// shimmering.

shader_type canvas_item;

const float OFFSET = 2000.0;

uniform float half_width = 11.0;
uniform vec4 haze : source_color = vec4(0.87, 0.91, 0.96, 1.0);
uniform float time = 0.0;

// 0: soft, 1: powder, 2: glacier (icy blue), 3: thin (grass and rock show
// beside the run), 4: indoor (even, no glitter), 5: spring (wet, grass).
uniform int snow_kind = 0;

// Smooth noise in four channels (large patches, 0..1).
uniform sampler2D macro : filter_linear_mipmap, repeat_enable;

// The normals of small bumps and clumps (the skied piste).
uniform sampler2D bumps : hint_normal, filter_linear_mipmap, repeat_enable;

// The normals of wind-sculpted ridges and pillows (the deep snow).
uniform sampler2D drifts : hint_normal, filter_linear_mipmap, repeat_enable;

// The sun: ahead (down the run, +y of the world), to the right and high.
const vec3 SUN_DIR = vec3(0.45, 0.62, 0.64);
const vec3 SUN = vec3(1.0, 0.97, 0.90);
const vec3 SKY = vec3(0.70, 0.80, 0.98);

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// A normal map sample as a tilt (x across, y down the run), scaled.
vec2 tilt(sampler2D map, vec2 uv, float strength) {
	return (texture(map, uv).xy * 2.0 - 1.0) * strength;
}

// Old ski tracks: wandering pairs of grooves which come and go; returns how
// much of a groove is here (0..1) and the side of its wall (-1..1).
vec2 tracks(vec2 p, float seed) {
	vec2 bend = (texture(macro, p * 0.013 + seed).ba - 0.5) * 18.0;
	float across = p.x + bend.x + sin(p.y * 0.05 + seed * 3.0) * 2.0;
	float lane = fract(across * 0.2 + seed) - 0.5;
	float d = abs(lane / 0.2) - 0.1;
	float w = 0.03 + fwidth(across) * 0.8;
	float groove = 1.0 - smoothstep(0.0, w, abs(d));
	// Each track runs for a while and then fades out.
	float id = floor(across * 0.2 + seed);
	float on = smoothstep(0.45, 0.6, texture(macro, vec2(id * 0.137 + seed, p.y * 0.004)).g);
	// Fine tracks vanish in the distance rather than shimmer.
	on *= 1.0 - smoothstep(0.02, 0.06, fwidth(across));
	return vec2(groove * on, sign(d) * sign(lane));
}

vec3 snow_at(vec2 p) {
	vec4 m = texture(macro, p * 0.011);
	vec4 m_big = texture(macro, p * vec2(0.004, 0.0025) + 0.5);

	// How far into the deep snow (negative on the piste): the edge of the
	// groomed run wanders a little, as a real one does.
	float side = abs(p.x) - half_width + (m.r - 0.5) * 2.2;
	float on_piste = 1.0 - smoothstep(-0.2, 0.3, side);

	// The tilt of the snow: long waves, then the bumps of the piste or the
	// drifts of the deep snow, at two sizes each so that nothing repeats.
	vec2 slope = (m_big.rg - 0.5) * 0.25;
	float rough = smoothstep(0.35, 0.7, m.g);
	vec2 piste_tilt =
			tilt(bumps, p * 0.23, 0.35 + 0.5 * rough) + tilt(bumps, p * vec2(0.71, 0.53) + 0.3, 0.25);
	float powder = snow_kind == 1 ? 1.6 : 1.0;
	vec2 deep_tilt =
			tilt(drifts, p * vec2(0.07, 0.05), 0.65 * powder) + tilt(drifts, p * 0.17 + 0.7, 0.12);
	slope += mix(piste_tilt, deep_tilt, smoothstep(0.0, 2.0, side));

	// Old tracks on the piste, their walls lit or shaded.
	vec2 track_a = tracks(p, 0.0);
	vec2 track_b = tracks(p * vec2(1.0, 0.8) + vec2(3.0, 0.0), 0.37);
	slope.x += (track_a.x * track_a.y + track_b.x * track_b.y * 0.8) * 0.45 * on_piste;

	// The berm the groomer pushes up at the edge: its inside leans towards
	// the run, its outside away.
	float berm = exp(-side * side * 3.0);
	slope.x -= berm * sign(p.x) * clamp(side / 0.4, -1.0, 1.0) * 0.5;

	vec3 normal = normalize(vec3(-slope.x, 1.0, -slope.y));

	// Diffuse sun and blue sky light; the hollows turn blue.
	float sun = max(0.0, dot(normal, normalize(SUN_DIR)));
	float sky = 0.55 + 0.45 * normal.y;
	vec3 albedo = vec3(0.97, 0.98, 1.0);
	// Fresh and old snow, side by side: the white varies a little.
	albedo *= 0.955 + 0.06 * m_big.b;
	if (side < 0.0) {
		// The packed piste is a touch greyer, and polished to ice in patches.
		albedo *= vec3(0.98, 0.985, 0.995);
		float ice = smoothstep(0.66, 0.76, texture(macro, p * vec2(0.02, 0.008) + 0.2).a);
		albedo = mix(albedo, vec3(0.80, 0.87, 0.95), ice * 0.6);
	}
	if (snow_kind == 2) {
		albedo = mix(albedo, vec3(0.80, 0.90, 1.0), 0.35);
	}
	vec3 color = albedo * (SUN * sun * 0.62 + SKY * sky * 0.48);

	// Snow lets light in: a soft bluish glow in the shade (subsurface).
	color += vec3(0.02, 0.05, 0.10) * (1.0 - sun);

	// A sheen where the snow faces between the sun and the eye.
	vec3 half_vec = normalize(normalize(SUN_DIR) + vec3(0.0, 0.35, -1.0));
	float sheen = pow(max(0.0, dot(normal, half_vec)), 24.0);
	color += vec3(1.0, 0.98, 0.92) * sheen * (side < 0.0 ? 0.14 : 0.06);

	// Thin or spring snow: the ground shows in patches beside the run.
	if (snow_kind == 3 || snow_kind == 5) {
		float patch = smoothstep(0.62, 0.7, m.a);
		vec3 ground = snow_kind == 5 ? vec3(0.50, 0.60, 0.38) : vec3(0.52, 0.48, 0.44);
		ground *= 0.6 + 0.5 * sun;
		color = mix(color, ground, patch * smoothstep(1.0, 4.0, side));
	}
	if (snow_kind == 4) {
		// Indoors: even, made snow under lamps.
		color = mix(color, vec3(0.93, 0.95, 0.98), 0.5);
	}

	// The deep snow lies in the blue shade of the trees and the drifts, and
	// the groomer's edge casts a clear blue line on the piste side, so the
	// players always see where the run ends.
	color = mix(color, color * vec3(0.86, 0.91, 0.99), smoothstep(0.0, 1.5, side));
	float edge = exp(-pow((side + 0.3) / 0.45, 2.0));
	color = mix(color, vec3(0.62, 0.73, 0.89), 0.6 * edge);

	// Glitter: tiny crystals catch the sun, only near, mostly on the lit side.
	if (snow_kind != 4) {
		vec2 grid = p * 9.0;
		vec2 cell = floor(grid);
		float h = hash(cell);
		if (h > 0.965) {
			vec2 in_cell = fract(grid) - 0.5 - (vec2(hash(cell + 2.0), hash(cell + 5.0)) - 0.5) * 0.5;
			float spot = 1.0 - smoothstep(0.0, 0.12, length(in_cell));
			float twinkle = pow(max(0.0, sin(time * (2.0 + h * 5.0) + h * 90.0)), 8.0);
			float near = 1.0 - smoothstep(0.02, 0.05, fwidth(p.x));
			color += vec3(1.0, 0.98, 0.92) * spot * twinkle * (0.4 + 0.6 * sun) * near * 1.4;
		}
	}
	return color;
}

// The sun, on its square of -1..1: a white-hot disc with a warm rim, a
// corona of slowly turning rays and a soft halo fading into the sky.
vec4 sun_at(vec2 q) {
	// In radii of the disc; the square holds the halo, SUN_SPAN radii wide.
	const float SUN_SPAN = 4.0;
	vec2 p = q * SUN_SPAN;
	float d = length(p);
	float aa = fwidth(d) * 1.5;
	float disc = 1.0 - smoothstep(1.0 - aa, 1.0 + aa, d);
	// Brighter in the middle, warmer to the rim.
	vec3 face = mix(vec3(1.0, 1.0, 0.97), vec3(1.0, 0.88, 0.55), smoothstep(0.2, 1.0, d * d));
	float a = atan(p.y, p.x);
	float rays = 0.55 + 0.25 * sin(a * 12.0 + time * 0.25) + 0.2 * sin(a * 7.0 - time * 0.17);
	float out_d = max(d - 1.0, 0.0);
	float halo = exp(-out_d * 1.1) * 0.55;
	float corona = exp(-out_d * 3.0) * 0.6 * rays;
	// A faint ring around the halo, as a sun in thin cloud.
	float ring = exp(-pow((d - 2.4) * 3.0, 2.0)) * 0.08;
	float glow = (halo + corona + ring) * (1.0 - smoothstep(SUN_SPAN * 0.6, SUN_SPAN, d));
	vec3 glow_color = vec3(1.0, 0.95, 0.78);
	float alpha = disc + glow * (1.0 - disc);
	vec3 color = (face * disc + glow_color * glow * (1.0 - disc)) / max(alpha, 0.001);
	return vec4(color, clamp(alpha, 0.0, 1.0));
}

// The ring of a booster on the snow around the skier, on its square of -1..1
// (the ring at 1/1.3 of it): it glows in its [param color], its lit arc
// shows the [param share] of its time left, clockwise from behind the
// skier, sparks run around it, and it blinks in its last seconds.
vec4 ring_at(vec2 q, vec3 color, float share) {
	float r = length(q) * 1.3;
	float a = atan(q.x, -q.y);
	float around = fract(a / 6.2831853 + 1.0);
	float lit = 1.0 - smoothstep(share - 0.01, share + 0.01, around);
	float band = exp(-pow((r - 1.0) / 0.07, 2.0));
	float glow = exp(-abs(r - 1.0) * 7.0);
	float inside = (1.0 - smoothstep(0.2, 1.0, r)) * 0.18;
	float sparks = pow(0.5 + 0.5 * sin(a * 7.0 - time * 5.0), 12.0)
		+ pow(0.5 + 0.5 * sin(a * 11.0 + time * 3.3 + 1.7), 16.0);
	float blink = share < 0.17 ? 0.55 + 0.45 * sin(time * 14.0) : 1.0;
	float strength = mix(0.22, 1.0, lit) * blink;
	float alpha = (band * 0.85 + glow * 0.45 + sparks * band * 0.6) * strength + inside * lit;
	vec3 tint = mix(color, vec3(1.0), clamp(band * 0.35 + sparks * band * 0.8, 0.0, 1.0));
	return vec4(tint, clamp(alpha, 0.0, 1.0));
}

void fragment() {
	if (UV.y < -OFFSET * 1.5) {
		COLOR = ring_at(UV + vec2(0.0, 2.0 * OFFSET), COLOR.rgb, COLOR.a);
	} else if (UV.x < -OFFSET * 0.5) {
		COLOR = sun_at(UV + vec2(OFFSET));
	} else if (UV.x > OFFSET * 0.5) {
		vec2 p = UV - vec2(OFFSET);
		vec3 color = snow_at(p);
		color = mix(color, haze.rgb, COLOR.r);
		COLOR = vec4(color, 1.0);
	} else {
		COLOR *= texture(TEXTURE, UV);
	}
}
