shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
// Every Garden fight floor. The vertex colour is the floor's tone and its alpha picks the pattern (kind / 8).
// Warm stone, cool wet silt and pale roots sit underneath the brighter combat effects.
// Coordinates are in layout metres, with the ash road greying into the garden along -Z.
#include "res://game/campaign/surfaces/ground_detail.gdshaderinc"

const vec3 LIMESTONE = vec3(0.585, 0.546, 0.496);
const vec3 BARK = vec3(0.575, 0.530, 0.472);
const vec3 MINERAL = vec3(0.519, 0.534, 0.518);
const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);

uniform float garden_from = -30.0;
uniform float garden_to = -105.0;
uniform vec3 garden_tint : source_color = vec3(0.33, 0.37, 0.39);
uniform vec3 moss : source_color = vec3(0.17, 0.23, 0.22);

varying vec3 at;
varying vec3 normal_local;

// Seeded random texels (made by garden_art.gd): one fetch where a hash would cost several.
uniform sampler2D grain_map : filter_linear, repeat_enable;

float hash(vec2 p) {
	return texelFetch(grain_map, ivec2(floor(p)) & ivec2(255), 0).r;
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return textureLod(grain_map, (i + f + 0.5) / 256.0, 0.0).r;
}

float fbm(vec2 p) {
	return noise(p) * 0.57 + noise(p * 2.13 + 7.3) * 0.29 + noise(p * 4.41 + 17.9) * 0.14;
}

// Distance to the joint of the nearest cell (x) and that cell's random value (y): irregular stones.
vec2 cells(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float first = 8.0;
	float second = 8.0;
	float pick = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec4 seed = texelFetch(grain_map, ivec2(i + o) & ivec2(255), 0);
			vec2 r = o + seed.xy * 0.8 + 0.1 - f;
			float d = dot(r, r);
			if (d < first) {
				second = first;
				first = d;
				pick = seed.z;
			} else if (d < second) {
				second = d;
			}
		}
	}
	return vec2(sqrt(second) - sqrt(first), pick);
}


// Broken plates and shallow spalls on weathered limestone. The warp breaks
// the straight cell edges without adding a grid to the playable ground.
vec3 limestone_plates(vec2 p) {
	vec2 warp = vec2(noise(p * 1.67 + 14.3), noise(p * 1.91 - 22.1)) - 0.5;
	vec2 chip = vec2(noise(p * 6.7 + 71.0), noise(p * 7.6 + 46.0)) - 0.5;
	vec2 plate = cells(p * vec2(0.90, 0.75) + warp * 0.39 + chip * 0.091);
	float divide = smoothstep(0.28, 0.57, plate.y);
	float wear = fbm(p * 0.82 - 8.4);
	float crack = (1.0 - smoothstep(0.009, 0.043, plate.x)) * mix(0.25, 1.0, divide);
	float edge = smoothstep(0.020, 0.043, plate.x) * (1.0 - smoothstep(0.055, 0.102, plate.x));
	float patina = smoothstep(0.18, 0.84, plate.y * 0.61 + wear * 0.39);
	return vec3(crack * mix(0.57, 1.0, wear), edge * divide, patina);
}

// Mineral deposits split into thin rims where a pale shelf meets blue-green
// runoff. Distance along the sloping bank keeps the strata long and oblique.
vec3 terrace_strata(vec2 p, float centre, float width) {
	float spine = p.x - centre + sin(p.y * 0.48) * 0.69;
	float edge = smoothstep(width * 0.37, width * 0.96, abs(spine));
	vec2 bed = vec2(spine * 0.78 + p.y * 0.21, p.y * 0.33);
	float flow = fbm(bed * vec2(0.58, 0.93) + 46.0);
	float fault = fbm(bed * vec2(1.85, 1.36) - 17.3);
	float seams = flow * 0.74 + fault * 0.16 + edge * 0.24;
	float deposit = smoothstep(0.52, 0.63, seams);
	float band = 1.0 - smoothstep(0.010, 0.045, abs(seams - 0.554));
	float fine = 1.0 - smoothstep(0.005, 0.024, abs(seams - 0.611));
	return vec3(deposit, band, fine) * mix(0.62, 1.0, edge);
}

// Distance in metres to the joint of running-bond slabs (x) and the slab's random value (y).
vec2 slabs(vec2 p, vec2 size) {
	vec2 g = p / size;
	g.x += 0.5 * mod(floor(g.y), 2.0);
	vec2 f = fract(g);
	vec2 border = min(f, 1.0 - f) * size;
	return vec2(min(border.x, border.y), hash(floor(g)));
}

float joint(float distance_m, float width) {
	return 1.0 - smoothstep(width, width + 0.03, distance_m);
}

// The broad bends follow the length of the root bridge. Fissures and smaller
// fibres come from the bark swatch at the scale of the walkable deck.
vec2 bark_metres(vec2 p, float y) {
	float bend = 0.58 * sin(p.y * 0.33 + p.x * 0.11) + 0.30 * sin(p.y * 0.63 + p.x * 0.27);
	return vec2(p.x + bend + y * 0.31, p.y * 0.78);
}

vec3 root_colour(vec2 p, vec3 base, float up, float relief) {
	vec3 wood = mix(base, vec3(dot(base, LUMA)), 0.49);
	float bankwood = smoothstep(0.021, 0.089, base.g - base.b);
	vec2 bed = p * vec2(0.86, 0.34);
	float moss_edge = noise(bed + 41.0) * 0.70 + noise(p * 1.8 + 17.0) * 0.30;
	float moss_mask = smoothstep(0.55 + 0.16 * up - bankwood * 0.19, 0.77 + 0.065 * up,
		moss_edge + (1.0 - relief) * 0.32 + bankwood * 0.18);
	return mix(wood, moss * vec3(0.74, 0.77, 0.66), moss_mask * 0.82);
}

vec2 mineral_metres(vec2 p) {
	float curl = (noise(p * 0.21 + 17.0) - 0.5) * 1.00;
	return vec2(p.x + p.y * 0.17, p.y - p.x * 0.19 + curl);
}

// Branches taper from the bank and spread into the reflected sky. Ripples
// shear the silhouettes laterally without breaking the quiet middle into lines.
float branch_shadow(vec2 p, float axis, float width, float start, float end) {
	float reach = clamp((p.x - start) / (end - start), 0.0, 1.0);
	float taper = width * mix(1.0, 0.12, reach);
	float branch = 1.0 - smoothstep(taper * 0.31, taper + 0.16, abs(p.y - axis));
	return branch * smoothstep(start - 0.6, start, p.x) * (1.0 - smoothstep(0.70, 1.0, reach));
}

float water_wave(vec2 p) {
	vec2 current = vec2(p.y + p.x * 0.39, p.x - p.y * 0.24);
	float drift = noise(current * vec2(0.73, 0.51) + 28.0);
	float bank = smoothstep(0.31, 0.70, noise(current * vec2(0.39, 1.1) + 16.5));
	return (sin(current.x * 8.15 + drift * 6.2) * 0.47
		+ sin(current.x * 16.3 + current.y * 1.48 + drift * 8.0) * 0.16) * bank;
}

float bank_canopy(vec2 p, vec2 root, float side, float extent) {
	vec2 q = (p - root) * vec2(side, 1.0);
	float wave = water_wave(p);
	q += vec2(wave * 0.28, wave * 0.24);
	float reach = q.x / extent;
	float envelope = smoothstep(-2.3, 0.74, q.x) * (1.0 - smoothstep(0.42, 1.02, reach));
	float fork = -0.22 * q.x - 0.58 * sin(q.x * 0.55);
	float trunk = branch_shadow(q, fork, 0.44, -0.1, extent);
	float limb = branch_shadow(q, fork + (q.x - 1.5) * 0.79, 0.27, 1.35, extent * 0.83);
	float twig = branch_shadow(q, fork - (q.x - 2.30) * 0.69, 0.23, 2.15, extent * 0.97);
	float spur = branch_shadow(q, fork + (q.x - 3.30) * 1.36, 0.18, 3.15, extent * 0.77);
	float crown = 1.0 - smoothstep(0.7, 4.6, abs(q.y - fork));
	vec2 dapple = vec2(q.x * 1.04 + q.y * 0.28, q.y * 0.90);
	float leaves = noise(dapple + vec2(13.0, 25.0)) * 0.71 + noise(dapple * 2.8 + 31.0) * 0.29;
	float foliage = smoothstep(0.35, 0.67, leaves) * crown * envelope;
	float branch = max(max(trunk, limb), max(twig, spur));
	branch *= (0.55 + 0.45 * smoothstep(0.25, 0.68, leaves)) * 0.87;
	return max(foliage * 0.92, branch);
}

// The shallow court reflects bare limbs behind a broken front layer of blossom.
vec2 reflected_crown(vec2 p, vec2 root, float side, float extent) {
	vec2 q = (p - root) * vec2(side, 1.0);
	float reach = q.x / extent;
	float axis = -0.34 * q.x - 0.65 * sin(q.x * 0.69);
	float stem = branch_shadow(q, axis, 0.55, -0.95, extent * 0.84);
	float limb = branch_shadow(q, axis + (q.x - 1.4) * 1.13, 0.30, 1.25, extent * 0.75);
	float fork = branch_shadow(q, axis - (q.x - 2.1) * 1.06, 0.24, 1.95, extent * 0.91);
	float twig = branch_shadow(q, axis + (q.x - 3.3) * 1.7, 0.16, 3.15, extent * 0.79);
	float wood = max(max(stem, limb), max(fork, twig));

	vec2 leaf = vec2(q.x * 0.96 + q.y * 0.21, q.y * 1.29);
	float mass = noise(leaf * 0.70 + vec2(13.0, 25.0));
	float gaps = noise(leaf * 2.95 + 31.0);
	float tips = noise(leaf * 5.7 - 32.0);
	float clusters = mass * 0.62 + gaps * 0.26 + tips * 0.12;
	float crown = 1.0 - smoothstep(1.2, 4.6, abs(q.y - axis * 0.76));
	crown *= smoothstep(-2.1, 0.30, q.x) * (1.0 - smoothstep(0.65, 1.03, reach));
	float leaves = smoothstep(0.39, 0.67, clusters) * crown;
	float blossoms = smoothstep(0.51, 0.73, clusters + 0.10 * gaps) * crown;
	return vec2(max(wood * 0.78, leaves), blossoms);
}

// A few shelves remain frozen across the shallows. Offset pockets of silt
// interrupt the curved edges and leave the reflected crowns visible between them.
vec3 ice_shelves(vec2 p) {
	vec2 q = vec2(p.x + p.y * 0.27, p.y - 0.17 * p.x);
	vec2 warp = vec2(fbm(q * 0.59 + 23.0), fbm(q * 0.52 - 14.9)) - 0.5;
	vec2 slab = cells(q * vec2(0.235, 0.39) + warp * 0.64);
	float silt = fbm(q * 2.7 + vec2(6.0, 37.0));
	float exposed = smoothstep(0.45, 0.77, slab.y);
	float melt = slab.x + (silt - 0.5) * 0.048 - 0.067;
	float ice = smoothstep(-0.012, 0.045, melt) * exposed;
	float wear = smoothstep(0.22, 0.68, fbm(p * 0.8 + 11.9));
	float rim = (1.0 - smoothstep(0.010, 0.042, abs(melt))) * exposed * wear;
	float inner = (1.0 - smoothstep(0.010, 0.029, abs(melt - 0.087))) * exposed;
	return vec3(ice, rim, inner * smoothstep(0.43, 0.72, silt));
}

vec3 margin_light(vec2 p, int kind) {
	float centre = -0.25;
	float width = 6.9;
	if (kind == 7) {
		centre = -14.4 - 1.04 * cos((p.y + 55.0) * 0.19);
		width = 5.35;
	} else if (kind == 3) {
		centre = 10.2 + 5.1 * (1.0 - smoothstep(5.2, 9.0, abs(p.y + 56.5)));
		width = 5.25;
	} else if (kind == 5) {
		centre = -1.5;
		width = 7.6;
	}
	float distance_to_middle = abs(p.x - centre);
	float edge = smoothstep(width * 0.53, width * 1.16, distance_to_middle);
	float curtain = noise(p * vec2(0.40, 0.73) + vec2(19.0, 8.0));
	float speckle = noise(p * vec2(1.45, 2.4) - 15.0);
	float dapple = smoothstep(0.37, 0.76, curtain * 0.79 + speckle * 0.21);
	float shade = edge * mix(0.31, 0.93, dapple);
	return mix(vec3(1.0), vec3(0.42, 0.52, 0.58), shade * 0.78);
}

vec3 fountain_shallows(vec2 p, vec3 base) {
	float depth = smoothstep(2.0, 10.0, abs(p.x + 0.9) + noise(p * 0.24) * 1.7);
	float sky = fbm(p * 0.26 + vec2(23.0, 8.0));
	float silt = fbm(p * 1.9 + vec2(6.0, 37.0));
	float specks = noise(p * 8.9 + vec2(18.0, 5.0));
	vec3 shelves = ice_shelves(p);
	vec3 water = mix(base * vec3(0.94, 1.03, 1.09), base * vec3(0.65, 0.72, 0.88), depth);
	water *= mix(0.84, 1.17, sky) * mix(0.88, 1.12, silt);
	water += base * smoothstep(0.52, 0.94, specks) * 0.10;

	// A wide, scalloped shelf keeps the centre quiet. Water takes on the colour
	// of the sky in the gaps and breaks the tree silhouettes at the shelf lip.
	float side = sign(p.x + 0.35);
	vec2 along_bank = vec2(p.y * 0.58, side * 2.4);
	float cut = noise(along_bank + 29.0);
	float grain = noise(p * vec2(2.37, 3.24) + 54.0);
	float bank = abs(p.x + 0.35) - (6.45 + (cut - 0.5) * 4.2 + (sky - 0.5) * 2.7);
	bank += (grain - 0.5) * 0.54;
	float open_water = smoothstep(-0.58, 0.31, bank);
	float shelf_lip = (1.0 - smoothstep(0.045, 0.22, abs(bank + 0.24)))
		* smoothstep(0.37, 0.69, grain * 0.48 + silt * 0.52);
	water = mix(water, base * vec3(0.83, 0.87, 1.09) * mix(0.72, 1.05, sky), open_water * 0.80);
	water += base * vec3(0.31, 0.31, 0.23) * shelf_lip;

	float wave = water_wave(p);
	vec2 reflected_at = p + vec2(wave * 0.65, wave * 0.42);
	reflected_at += vec2(silt - 0.5, sky - 0.5) * 0.72;
	vec2 west = max(reflected_crown(reflected_at, vec2(-10.6, -134.8), 1.0, 8.1),
		reflected_crown(reflected_at, vec2(-10.8, -142.4), 1.0, 7.2));
	vec2 east = max(reflected_crown(reflected_at, vec2(10.2, -138.5), -1.0, 8.3),
		reflected_crown(reflected_at, vec2(9.9, -145.9), -1.0, 7.6));
	vec2 canopy = max(west, east);
	float clear_lane = smoothstep(2.1, 5.6, abs(p.x + 0.30));
	float clarity = clear_lane * mix(0.35, 0.96, open_water) * (1.0 - shelves.x * 0.31);
	water *= mix(vec3(1.0), vec3(0.29, 0.33, 0.42), canopy.x * clarity);
	water += base * vec3(0.47, 0.19, 0.37) * canopy.y * clarity;
	water = mix(water, base * vec3(1.06, 1.12, 1.13) * mix(0.66, 1.08, silt),
		shelves.x * mix(0.38, 0.14, open_water));
	water += base * vec3(0.36, 0.34, 0.24) * (shelves.y * mix(0.21, 0.72, silt) + shelves.z * 0.29);

	// Tarnished gold caught directly below the lotus. A single displaced
	// silhouette ties the bright sculpture to the still plane beneath it.
	vec2 petal_at = p - vec2(0.84, -146.85);
	vec2 petal = vec2(petal_at.x - petal_at.y, petal_at.x + petal_at.y) * vec2(0.36, 0.43);
	petal.x += wave * 0.12;
	float angle = atan(petal.y, petal.x + 0.00001);
	float arc = length(petal) - (0.84 + 0.24 * sin(angle * 5.0 + 0.82));
	float reflected = smoothstep(-0.027, 0.23, -arc) * smoothstep(-0.52, 0.11, petal.y);
	float petal_rim = (1.0 - smoothstep(0.015, 0.088, abs(arc))) * smoothstep(-0.52, 0.11, petal.y);
	return water + base * (reflected * vec3(0.09, 0.07, 0.08) + petal_rim * vec3(0.35, 0.27, 0.18));
}

void vertex() {
	at = VERTEX;
	normal_local = NORMAL;
}

void fragment() {
	int kind = int(round(COLOR.a * 8.0));
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	vec2 p = at.xz;
	vec3 detail = vec3(1.0);
	float strength = 0.64;
	float displacement = 0.014;
	float line = 0.0;
	float surface_relief = 0.0;
	vec3 color = base;
	float rough = 0.88;
	float specular = 0.27;
	if (kind == 7) {
		vec2 bark = bark_metres(p, at.y);
		float bend = fbm(bark * vec2(0.52, 0.22) + 3.8);
		bark.x += (bend - 0.5) * 0.76;
		detail = ground_detail(bark / 3.7, vec2(1.0, 1.0), BARK);
		float ridges = noise(bark * vec2(5.3, 0.55) + vec2(29.0, 7.0));
		float fibres = noise(bark * vec2(15.2, 1.88) + vec2(63.0, 32.0));
		float checks = smoothstep(0.58, 0.73, ridges) * smoothstep(0.28, 0.65, fibres);
		detail = mix(vec3(1.0), detail, 0.73) * (mix(0.90, 1.13, fibres) - 0.27 * checks);
		color = root_colour(bark, base, max(normal_local.y, 0.0), dot(detail, LUMA));
		color *= vec3(1.02, 0.98, 0.93);
		strength = mix(0.74, 0.88, smoothstep(0.02, 0.09, base.g - base.b));
		displacement = 0.033;
	} else if (kind == 8) {
		// The coping wraps the raised edges. Project from the side on steep faces.
		vec3 face = abs(normal_local);
		vec2 metres = p;
		if (face.y < 0.6) {
			metres = vec2(face.x > face.z ? at.z : at.x, at.y * 1.25);
		}
		detail = ground_detail(metres / 3.4, vec2(2.0, 1.0), MINERAL);
		float earth = smoothstep(0.41, 0.74, fbm(p * 1.14 + vec2(3.0, 47.0)));
		float sod = smoothstep(0.012, 0.13, base.g - base.b);
		float seam = sin(at.y * 21.0 + noise(metres * 1.63) * 3.2 + sin(p.y * 1.15) * 1.3);
		float exposed = smoothstep(0.15, 0.72, 1.0 - face.y) * smoothstep(0.015, 0.16, base.r - base.b);
		color *= 1.0 - smoothstep(0.12, 0.91, seam) * exposed * 0.24;
		color = mix(color, moss * vec3(0.75, 0.76, 0.64), earth * sod * 0.66);
		rough = 0.74;
	} else {
		float garden = smoothstep(0.0, 1.0, clamp((at.z - garden_from) / (garden_to - garden_from), 0.0, 1.0));
		float tone = 1.0;
		vec2 metres = p;
		vec2 tile = vec2(0.0, 1.0);
		vec3 mean_rgb = LIMESTONE;
		bool mineral = false;
		if (normal_local.y < 0.6) {
			// Deck sides: plain masonry courses.
			metres = vec2(abs(normal_local.x) > abs(normal_local.z) ? at.z : at.x, at.y);
			vec2 s = slabs(metres, vec2(1.1, 0.4));
			color = base * 0.55;
			line = joint(s.x, 0.012);
			tone = 0.88 + 0.22 * s.y;
		} else if (kind == 0) {
			// The ash road: broken cobbles, ash drifted over them, turning into mossed garden flags to the north.
			vec2 c = cells(p * 1.15 + (vec2(noise(p * 0.9), noise(p * 0.9 + 4.0)) - 0.5) * 0.45);
			vec2 s = slabs(p, vec2(1.9, 1.9));
			float to_flags = step(noise(p * 0.55 + 11.0) * 0.72 + 0.14, garden);
			line = mix(1.0 - smoothstep(0.03, 0.085, c.x), joint(s.x, 0.02), to_flags);
			tone = mix(0.86 + 0.26 * c.y, 0.92 + 0.14 * s.y, to_flags);
			color = mix(base, garden_tint, garden);
			float drift = smoothstep(0.52, 0.76, fbm(p * vec2(0.62, 0.95) + 31.0)) * (1.0 - garden);
			color = mix(color, base * 1.28, drift * 0.55);
			line *= 1.0 - drift * 0.7;
			if (p.y > garden_from) {
				// Ash piles up along the garden banks. Two broken furrows pass through the deposits toward the cart.
				float entrance = smoothstep(garden_from, garden_from + 4.5, p.y);
				float flurry = fbm(p * vec2(1.0, 0.45) + 22.5);
				float shoulder = smoothstep(3.52, 4.58, abs(p.x) + (flurry - 0.5) * 2.5);
				float deposit = shoulder * entrance * mix(0.32, 0.98, flurry);
				color = mix(color, base * vec3(1.94, 1.72, 1.55), deposit);
				line *= 1.0 - deposit * 0.94;
				float pull = mix(-1.5, -3.65, smoothstep(-2.0, 25.0, -p.y)) + 0.13 * sin(p.y * 0.55);
				float cross_pull = p.x - pull + (noise(vec2(7.0, p.y * 2.8)) - 0.5) * 0.16;
				float furrows = min(abs(cross_pull - 0.22), abs(cross_pull + 0.31 + 0.09 * sin(p.y * 1.1)));
				float broken = smoothstep(0.23, 0.55, noise(vec2(9.3 + step(pull, p.x) * 3.0, p.y * 1.1)));
				float scrape = (1.0 - smoothstep(0.045, 0.15, furrows)) * broken * entrance;
				float smear = (1.0 - smoothstep(0.13, 0.69, abs(cross_pull))) * smoothstep(0.23, 0.68, flurry) * entrance;
				color = mix(color, base * 1.5, smear * 0.60);
				color = mix(color, base * 0.46, scrape * 0.65);
				line *= 1.0 - max(scrape, smear) * 0.58;
			}
		} else if (kind == 1) {
			color *= vec3(1.12, 1.12, 1.06);
			float gate = 1.0 - smoothstep(-111.5, -100.0, p.y);
			float calm = 1.0 - smoothstep(2.6, 6.3, abs(p.x + 0.3));
			strength = mix(strength, mix(0.73, 0.62, calm), gate);
			vec3 stone_tint = mix(vec3(0.93, 0.96, 1.008), vec3(0.993, 1.01, 1.035), calm);
			color *= mix(vec3(1.0), stone_tint, gate);
		} else if (kind == 2) {
			mineral = true;
			color *= vec3(1.05, 1.03, 1.02);
		} else if (kind == 3) {
			// Blue limestone forms the broad channel floor beneath its mineral lips.
			color *= vec3(1.19, 1.19, 1.13);
			rough = 0.78;
		} else if (kind == 4) {
			// Narrow setts: the shortcut and the fountain steps.
			vec2 s = slabs(p, vec2(0.92, 0.46));
			line = joint(s.x, 0.014);
			tone = 0.88 + 0.22 * s.y;
		} else if (kind == 5) {
			bool reservoir = at.z >= -120.0;
			if (reservoir) {
				mineral = true;
				float west = bank_canopy(p, vec2(-10.7, -99.3), 1.0, 8.8);
				float east = bank_canopy(p, vec2(7.2, -101.6), -1.0, 7.0);
				float overhang = max(west, east);
				color *= mix(vec3(1.04, 1.04, 1.04), vec3(0.65, 0.72, 0.75), overhang);
				// The raised rectangular pool has a worn flagstone apron.
				vec2 pool = abs(p - vec2(-7.6, -98.0));
				float margin = max(pool.x - 1.85, pool.y - 4.0);
				float apron = 1.0 - smoothstep(0.42, 1.19, margin + fbm(p * 1.34) * 0.37);
				vec2 flag = slabs(p + vec2(0.03, 0.16) * noise(p * 0.74), vec2(0.62, 1.07));
				float seams = joint(flag.x, 0.009);
				vec3 stones = base * vec3(0.82, 0.88, 0.81) * (0.82 + flag.y * 0.27 - seams * 0.16);
				color = mix(color, stones, apron * 0.83);
			} else {
				color = fountain_shallows(p, base) * vec3(1.13, 1.11, 1.01);
				// The reflected crowns carry the low-frequency detail of the court.
				// Limestone chips and fibre swatches would read as white scratches here.
				strength = 0.0;
				displacement = 0.0;
				rough = 0.58;
				specular = 0.13;
			}
		} else if (kind == 6) {
			// Ramps: shallow steps that only look like steps.
			float step_at = at.z / 0.62;
			float f = fract(step_at);
			line = (1.0 - smoothstep(0.02, 0.09, f)) * 0.6;
			tone = 0.95 + 0.1 * smoothstep(0.55, 1.0, f) + 0.06 * hash(vec2(floor(at.x * 0.8), floor(step_at)));
		}
		if (mineral) {
			tile = vec2(2.0, 1.0);
			mean_rgb = MINERAL;
			metres = mineral_metres(p);
			rough = 0.66;
			// Exposed mineral rims stay visible while the worn centre reads as one shelf.
			float centre = -1.1 + 1.0 * sin(p.y * 0.38);
			float outer = smoothstep(3.1, 8.2, abs(p.x - centre));
			strength = mix(0.30, 0.69, outer);
			displacement = 0.012;
		}
		if (normal_local.y > 0.6 && (kind == 1 || kind == 3)) {
			vec3 plate = limestone_plates(p);
			float sand = kind == 3 ? smoothstep(0.40, 0.84, plate.z) : plate.z;
			sand = mix(0.50, sand, 0.63);
			float chalk = noise(p * 11.8 + 23.0) * 0.72 + noise(p * 5.6 + 7.9) * 0.28;
			color *= mix(vec3(0.90, 0.93, 0.995), vec3(1.13, 1.08, 0.99), sand);
			color *= 1.0 - plate.x * 0.29 + plate.y * 0.031 + (chalk - 0.5) * 0.19;
			surface_relief -= plate.x * 0.004;
			surface_relief += plate.y * 0.002;
			float margin = abs(p.x - (kind == 3 ? 15.2 : -0.18));
			float moss_bed = smoothstep(0.38, 0.71, fbm(p * 1.31 + 39.2));
			float moss_inset = smoothstep(3.7, 6.9, margin) * moss_bed * (0.37 + plate.x * 0.47);
			color = mix(color, moss * vec3(0.68, 0.64, 0.50), moss_inset * 0.46);
		}
		if (normal_local.y > 0.6 && (kind == 3 || (kind == 5 && mineral))) {
			float axis = kind == 3
				? 10.2 + 5.1 * (1.0 - smoothstep(5.2, 9.0, abs(p.y + 56.5))) : -1.35;
			vec3 strata = terrace_strata(p, axis, kind == 3 ? 5.3 : 8.0);
			color *= mix(vec3(1.0), vec3(0.76, 1.02, 1.04), strata.x * (kind == 3 ? 0.53 : 0.92));
			float chalk_rim = kind == 3 ? 0.71 : 1.0;
			color += base * vec3(0.38, 0.31, 0.23) * (strata.y + strata.z * 0.38) * chalk_rim;
			float pores = noise(mineral_metres(p) * vec2(9.4, 12.0) + 86.0);
			color *= 1.0 + (pores - 0.5) * 0.19;
			surface_relief += strata.y * 0.009 * chalk_rim;
		}
		float spacing = mineral ? 4.5 : 3.25;
		if (strength > 0.0) {
			detail = ground_detail(metres / spacing, tile, mean_rgb);
			float mossy = smoothstep(0.55, 0.75, fbm(p * 0.56 + 57.0));
			mossy *= kind == 0 ? garden : 0.40;
			color = mix(color, moss, mossy * (0.30 + 0.48 * line));
		}
		color = mix(color * tone, base * 0.44, line * (normal_local.y >= 0.6 ? 0.46 : 0.72));
	}

	detail = mix(vec3(1.0), clamp(detail, vec3(0.36), vec3(1.73)), strength);
	float relief = dot(detail, LUMA);
	float height = displacement * (relief - 1.0) - 0.011 * line + surface_relief;
	vec3 u = cross(dFdy(VERTEX), NORMAL);
	vec3 v = cross(NORMAL, dFdx(VERTEX));
	float det = dot(dFdx(VERTEX), u);
	NORMAL = normalize(max(abs(det), 0.000001) * NORMAL -
		sign(det) * (dFdx(height) * u + dFdy(height) * v));
	// The lit texture supplies the chips and fissures, with highlights staying
	// softer on mineral shelves or still water than on dry rock.
	if (normal_local.y > 0.35 && (kind == 1 || kind == 3 || kind == 5 || kind == 7)) {
		color *= margin_light(p, kind);
	}
	ALBEDO = color * detail;
	EMISSION = ALBEDO * 0.05;
	ROUGHNESS = clamp(mix(rough + (1.0 - relief) * 0.16, 1.0, line), 0.16, 1.0);
	SPECULAR = specular;
}
