// The snow of the run (DESIGN.md, 6.1), drawn by RoadView.
//
// The view draws everything through this shader. The ramps of the kickers
// carry theirs around 4 OFFSET across (see kicker_at). The sun carries its UV
// around -OFFSET (-1..1 across its square, see RoadView._draw_sun), a ring of
// a booster around (0, -2 OFFSET) (see Drawings.booster_rings). The strips of the slope
// carry the world in their UV: x the metres across from the middle of the
// run, y the metres down the run, both plus OFFSET, so that the shader tells
// them from the other pictures (whose UV stays within 0..1). Their vertex
// colour carries the fog in red (0 near, up to 0.6 far).
//
// The streams are painted into the snow, as a part of the ground (see
// stream_at): drawn on top, a stream was cut off by the nearer strips.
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

// The UV of the pictures is this far down (RoadView.PICTURE_UV).
const float PICTURE_UV = 4.0;

// The colour of the corners as drawn: in the fragment, COLOR is already
// multiplied by the texture at UV, which for a picture in the fog is the
// clamped edge of the picture.
varying vec4 drawn;

void vertex() {
	drawn = COLOR;
}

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

// The streams in view (see RoadView._streams_in_view): x the middle across,
// y the metres down the run, z the half length across (where the stream
// goes under the snow at both ends), w a seed (its sign: the way it flows).
const int MAX_STREAMS = 4;
uniform vec4 streams[MAX_STREAMS];
uniform int stream_count = 0;

// The eye: where the camera is down the run, and how high it is above each
// stream, in metres.
uniform float eye_z = 0.0;
uniform float eye_heights[MAX_STREAMS];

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

// The snow of the banks in the shade.
const vec3 SHADE = vec3(0.74, 0.83, 0.96);

// A line [param x] = 0 blended over [param fw] (a pixel): 0 below, 1 above.
float soft(float x, float fw) {
	return smoothstep(-fw, fw, x);
}

// The water of a stream at [param q] (x along the stream from its middle,
// y across it from its centre line, both at the water, in metres; [param fw]
// a pixel there), between the banks at [param near] and [param far].
vec3 water_at(vec2 q, vec2 fw, float near, float far, float flow, float seed, float tan_eye) {
	float width = far - near;
	float middle = 1.0 - abs((q.y - near) / max(width, 0.01) * 2.0 - 1.0);
	vec3 shallow = vec3(0.40, 0.78, 0.92);
	vec3 deep = vec3(0.07, 0.38, 0.66);
	vec3 water = mix(shallow, deep, smoothstep(0.05, 0.85, middle));

	// The current: soft ripple lines along the flow, bent by slow noise and
	// drifting downstream, in two layers at their own speeds; a layer fades
	// out where its lines would be finer than the pixels.
	float x1 = q.x - time * 0.9 * flow;
	float x2 = q.x - time * 1.4 * flow;
	float bend1 = texture(macro, vec2(x1 * 0.08, q.y * 0.3) + seed).r;
	float bend2 = texture(macro, vec2(x2 * 0.14, q.y * 0.5) + seed * 1.7).g;
	float v1 = q.y * 6.0 + bend1 * 7.0;
	float v2 = q.y * 10.0 - bend2 * 9.0;
	float fw1 = fw.y * 6.0 + 0.02;
	float fw2 = fw.y * 10.0 + 0.02;
	float wave1 = sin(v1) * (1.0 - smoothstep(0.6, 1.6, fw1));
	float wave2 = sin(v2) * (1.0 - smoothstep(0.6, 1.6, fw2));
	water *= 1.0 + 0.07 * wave1 + 0.04 * wave2;
	float crest = smoothstep(0.55, 1.0, wave1) * 0.45 + smoothstep(0.65, 1.0, wave2) * 0.3;
	water = mix(water, vec3(0.82, 0.94, 1.0), crest * smoothstep(0.1, 0.45, middle));

	// The sky in the water, the more the flatter it is seen.
	water = mix(water, vec3(0.72, 0.86, 0.99), clamp(0.32 - tan_eye * 0.9, 0.0, 0.32));

	// The far bank shades the water under it (the sun is ahead, beyond it),
	// and the water foams a little along it.
	float under_far = 1.0 - smoothstep(0.0, 0.55, far - q.y);
	water = mix(water, water * vec3(0.6, 0.7, 0.88), under_far * 0.6);
	float foam_noise = texture(macro, vec2(x2 * 0.35, q.y * 1.5) + seed * 2.3).b;
	float foam = (1.0 - smoothstep(0.0, 0.22, far - q.y)) * smoothstep(0.42, 0.62, foam_noise);
	foam += (1.0 - smoothstep(0.0, 0.18, q.y - near)) * smoothstep(0.5, 0.7, foam_noise) * 0.7;
	water = mix(water, vec3(0.93, 0.97, 1.0), clamp(foam, 0.0, 1.0) * 0.75);

	// Glints of the sun on the crests, soft, only near.
	float near_eye = 1.0 - smoothstep(0.03, 0.08, fw.y);
	vec2 cell = vec2(x1 * 2.0, q.y * 5.0);
	vec2 id = floor(cell);
	float h = hash(id + seed);
	float spot = 1.0 - smoothstep(0.0, 0.35, length(fract(cell) - 0.5));
	float glint = step(0.88, h) * spot * pow(max(0.0, sin(time * (2.5 + h * 5.0) + h * 40.0)), 6.0);
	return water + vec3(1.0, 0.97, 0.88) * glint * 0.7 * near_eye;
}

// The far wall of the channel, [param down] metres under the snow (0 at
// the top, [param deep] at the water): snow in the shade, bright at its
// rounded lip, bluer and wet towards the water.
vec3 wall_at(float along, float down, float deep, float seed) {
	float f = clamp(down / deep, 0.0, 1.0);
	vec3 wall = mix(vec3(0.86, 0.91, 0.99), vec3(0.60, 0.72, 0.90), smoothstep(0.0, 1.0, f));
	float grain = texture(macro, vec2(along * 0.2, f * 0.5) + seed).b;
	wall *= 0.96 + 0.06 * grain;
	wall = mix(wall, vec3(0.98, 0.99, 1.0), (1.0 - smoothstep(0.0, 0.25, f)) * 0.6);
	return mix(wall, vec3(0.38, 0.52, 0.70), smoothstep(0.7, 1.0, f) * 0.55);
}

// A stream across the run at the world position [param p] ([param fw] a
// pixel there; seen with the eye [param tan_eye] steep, from
// [param eye_height] above), over the
// [param snow]: a channel cut 0.3 m into the snow, winding across the run
// between rounded lips of snow and going under the snow at its ends;
// through the opening the eye sees down to the flowing water, and further
// on the far wall of the channel (it looks along the ground: what lies
// deeper shows further away). No outlines: every edge is blended over a
// pixel (2026-12-08: the cartoon outlines and the icicles aliased into
// zigzags).
vec3 stream_at(vec2 p, vec2 fw, vec3 snow, vec4 s, float tan_eye, float eye_height) {
	const float DEEP = 0.3;
	float along = p.x - s.x;
	float flow = s.w < 0.0 ? -1.0 : 1.0;
	float seed = abs(s.w);
	// The centre line winds, the width breathes, and the ends close under
	// snow bridges; each lip wanders on its own.
	float centre = 0.25 * sin(along * 0.17 + seed * 5.0) + 0.12 * sin(along * 0.43 + seed * 9.0);
	float w = 1.5 + 0.2 * sin(along * 0.31 + seed * 7.0) + 0.1 * sin(along * 0.9 + seed * 3.0);
	w *= smoothstep(s.z + 0.5, s.z - 2.5, abs(along));
	float near = -w + 0.06 * sin(along * 2.3 + seed * 17.0);
	float far = w + 0.05 * sin(along * 2.1 + seed * 23.0);
	float d = p.y - s.y - centre;
	if (d < near - 0.6 || d > far + 0.6 || w < 0.03) {
		return snow;
	}
	float aa = fw.y * 1.2 + 0.003;

	// The snow beside it: blue in the hollow of the near bank, and a lit,
	// rounded lip on the far one (it faces the sun).
	float gap_near = near - d;
	float gap_far = d - far;
	vec3 outside = mix(snow, snow * SHADE, (1.0 - smoothstep(0.0, 0.5, gap_near)) * 0.4);
	outside = mix(outside, snow * SHADE, (1.0 - smoothstep(0.0, 0.35, gap_far)) * 0.25);

	// The eye goes on down: deeper by DEEP, it is further by DEEP / tan_eye.
	// If the far wall comes first, it sees the wall.
	float reach = d + DEEP / max(tan_eye, 0.02);
	// reach = d + DEEP * (distance to the eye) / eye_height, so it changes
	// by 1 + DEEP / eye_height for every metre down the run.
	float fw_reach = fw.y * (1.0 + DEEP / max(eye_height, 0.5)) + 0.003;
	vec3 wall = wall_at(along, (far - d) * tan_eye, DEEP, seed);
	vec3 water = water_at(vec2(along, min(reach, far)), vec2(fw.x, fw_reach), near, far, flow, seed, tan_eye);
	// A soft dark seam where the water meets the wall.
	float seam = 1.0 - smoothstep(0.0, 0.12 + fw_reach * 2.0, far - reach);
	water = mix(water, vec3(0.20, 0.34, 0.52), seam * step(reach, far) * 0.5);
	vec3 inside = mix(water, wall, soft(reach - far, fw_reach));

	// The near bank shades the water just beyond it, and its lip rounds
	// over the opening: a soft shaded band.
	inside *= 1.0 - (1.0 - smoothstep(0.0, 0.35, d - near)) * 0.25;
	float lip = 1.0 - smoothstep(0.0, 0.08 + aa, d - near);
	inside = mix(inside, snow * SHADE * 0.92, lip * 0.8);

	float in_opening = soft(d - near, aa) * (1.0 - soft(d - far, aa));
	return mix(outside, inside, in_opening);
}

// The ramp of a kicker (see RoadView._draw_ramps and SkiRun.ramp_at; the
// numbers are the same): [param q] across (-1..1) and up (0 at its foot, 1
// at its lip), [param lip_half] its half width at the lip over 0.9. Groomed
// snow on a concave curve, lit by the sun as it faces, with the corduroy of
// the groomer, a blue line of dye below the lip and a bright, rounded rim;
// its edges blend into the snow.
const float KICKER_LENGTH = 4.5;
const float KICKER_LIP = 0.8;

float ramp_shoulder(float u) {
	float a = abs(u);
	return a <= 0.55 ? 1.0 : (a >= 1.0 ? 0.0 : 0.5 + 0.5 * cos(3.14159265 * (a - 0.55) / 0.45));
}

vec4 kicker_at(vec2 q, float radius) {
	float u = q.x;
	float t = clamp(q.y, 0.0, 1.0);
	float half_w = radius * (1.15 - 0.25 * t);
	float a = abs(u);
	float shoulder = ramp_shoulder(u);
	float d_shoulder = a <= 0.55 || a >= 1.0 ? 0.0
			: -0.5 * sin(3.14159265 * (a - 0.55) / 0.45) * 3.14159265 / 0.45 * sign(u);
	float along = KICKER_LIP * 2.0 * t / KICKER_LENGTH * shoulder;
	float across = KICKER_LIP * t * t * d_shoulder / half_w;

	// The corduroy of the groomer, along the ramp; it fades out before it
	// would be finer than the pixels.
	float x_m = u * half_w;
	float v = x_m * 9.0;
	float fv = fwidth(v);
	float cord = sin(v * 6.2831853) * (1.0 - smoothstep(0.1, 0.3, fv));
	vec4 m = texture(macro, vec2(x_m, t * KICKER_LENGTH) * 0.09 + 0.31);
	vec3 normal = normalize(vec3(-across - cord * 0.12 + (m.r - 0.5) * 0.1, 1.0, -along));

	float sun = max(0.0, dot(normal, normalize(SUN_DIR)));
	float sky = 0.55 + 0.45 * normal.y;
	vec3 albedo = vec3(0.97, 0.98, 1.0) * (0.96 + 0.05 * m.b);
	vec3 color = albedo * (SUN * sun * 0.7 + SKY * sky * 0.5);
	color += vec3(0.02, 0.05, 0.10) * (1.0 - sun);
	// The rounded shoulders and the foot lie in a soft blue shade.
	color = mix(color, color * vec3(0.84, 0.9, 0.99), smoothstep(0.6, 1.0, a) * 0.6);
	color = mix(color, color * vec3(0.9, 0.94, 1.0), (1.0 - smoothstep(0.0, 0.15, t)) * 0.4);

	// The blue line of dye below the lip, a little uneven, and the rim of
	// the lip, lit.
	float ft = fwidth(t) + 0.002;
	float uneven = (m.g - 0.5) * 0.02;
	float dye = smoothstep(0.86 - ft, 0.86 + ft, t + uneven) * (1.0 - smoothstep(0.93 - ft, 0.93 + ft, t + uneven));
	color = mix(color, vec3(0.20, 0.45, 0.86), dye * 0.9 * (1.0 - smoothstep(0.85, 1.0, a)));
	float rim = smoothstep(0.95, 0.995, t);
	color = mix(color, vec3(1.0, 0.99, 0.96), rim * 0.55);

	// The edges: the shoulders and the foot meet the snow at its height, so
	// they fade into it over a band, wider than a pixel; the lip stands out
	// against the snow behind it and blends over two pixels.
	float fu = fwidth(u) + 0.002;
	float sides = 1.0 - smoothstep(max(0.8, 1.0 - fu * 4.0), 1.0, a);
	float foot = smoothstep(0.0, max(0.12, ft * 4.0), t);
	float lip = 1.0 - smoothstep(1.0 - ft * 2.5, 1.0, t);
	float alpha = sides * foot * lip;
	return vec4(color, alpha);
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
	if (UV.x > OFFSET * 3.0) {
		vec4 ramp = kicker_at(UV - vec2(4.0 * OFFSET, 0.0), COLOR.g * 10.0);
		COLOR = vec4(mix(ramp.rgb, haze.rgb, COLOR.r), ramp.a);
	} else if (UV.y < -OFFSET * 1.5) {
		COLOR = ring_at(UV + vec2(0.0, 2.0 * OFFSET), COLOR.rgb, COLOR.a);
	} else if (UV.x < -OFFSET * 0.5) {
		COLOR = sun_at(UV + vec2(OFFSET));
	} else if (UV.x > OFFSET * 0.5) {
		vec2 p = UV - vec2(OFFSET);
		vec3 color = snow_at(p);
		// A pixel on the ground, taken here: a derivative inside a branch
		// that differs from pixel to pixel is undefined.
		vec2 fw = fwidth(p);
		for (int k = 0; k < MAX_STREAMS; k++) {
			if (k < stream_count && abs(p.y - streams[k].y) < 3.5) {
				float tan_eye = eye_heights[k] / max(p.y - eye_z, 0.5);
				color = stream_at(p, fw, color, streams[k], tan_eye, eye_heights[k]);
			}
		}
		color = mix(color, haze.rgb, COLOR.r);
		COLOR = vec4(color, 1.0);
	} else if (UV.y > PICTURE_UV - 0.5) {
		// A picture (see RoadView.draw_picture): the fog in the
		// red, the fade in the alpha. A tint alone cannot wash it out.
		vec4 picture = texture(TEXTURE, UV - vec2(0.0, PICTURE_UV));
		// NOTE (mristin):
		// As the other pictures below: their COLOR already holds the
		// texture, and it is multiplied by it once more, so they show
		// squared, a little darker and richer than painted. The same here,
		// so that a picture looks the same in and out of the fog.
		picture *= picture;
		COLOR = vec4(mix(picture.rgb, haze.rgb, drawn.r), picture.a * drawn.a);
	} else {
		COLOR *= texture(TEXTURE, UV);
	}
}
