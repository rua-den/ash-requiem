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

// A filtered crest stays readable in the orthographic camera as the ice recedes.
float frost_crest(float phase, float width) {
	float crest = abs(fract(phase) - 0.5);
	float pixel = min(fwidth(phase) * 0.72, 0.25);
	return 1.0 - smoothstep(width, width + pixel + 0.045, crest);
}

float ice_riffles(vec2 p, float silt) {
	vec2 flow = vec2(p.x * 0.67 + p.y, p.x - p.y * 0.28);
	float bend = fbm(flow * vec2(0.32, 0.19));
	float trace = flow.x * 2.17 + bend * 3.2 + sin(flow.y * 0.77 + bend * 4.3) * 0.79;
	float fracture = flow.x * 4.27 + flow.y * 0.73 + 1.25 * noise(flow * vec2(0.52, 0.28) + 29.0);
	float grain = noise(flow * vec2(1.16, 0.68) + 4.6);
	float patches = smoothstep(0.41, 0.73, grain);
	return frost_crest(trace, 0.022) * patches * 0.60
		+ frost_crest(fracture, 0.016) * smoothstep(0.37, 0.72, silt) * (1.0 - patches) * 0.37;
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
	float depth = smoothstep(2.3, 11.0, abs(p.x + 0.9) + noise(p * 0.24) * 1.7);
	float sky = fbm(p * 0.26 + vec2(23.0, 8.0));
	float silt = fbm(p * 1.9 + vec2(6.0, 37.0));
	float bank = abs(p.x + 0.6 + 1.73 * sin(p.y * 0.37)) + 0.58 * sin(p.y * 1.67);
	float shelf = smoothstep(5.39, 5.92, bank) * (1.0 - smoothstep(6.25, 6.70, bank));
	vec2 shoal = (p - vec2(0.1, -133.1)) * vec2(0.27, 0.53);
	float lip = length(shoal) - 1.0 - 0.15 * sin(atan(shoal.y, shoal.x + 0.001) * 7.0);
	float shoal_rim = (1.0 - smoothstep(0.019, 0.12, abs(lip))) * smoothstep(-0.41, 0.49, shoal.y);
	float shallows = smoothstep(4.45, 8.7, bank);
	float bed = fbm(p * 0.68 + vec2(34.0, 23.0));
	float submerged = smoothstep(0.34, 0.68, bed);
	float silt_edge = 1.0 - smoothstep(0.012, 0.089, abs(bed - 0.48));
	vec3 water = mix(base * vec3(0.92, 1.02, 1.09), base * vec3(0.57, 0.70, 0.79), depth);
	water *= mix(0.87, 1.10, sky) * mix(0.93, 1.065, silt);
	water += base * (submerged * 0.085 + shelf * mix(0.055, 0.26, silt)
		+ silt_edge * shallows * 0.12 + shoal_rim * mix(0.04, 0.15, silt)) * vec3(1.04, 1.05, 0.85);
	water *= mix(1.0, 0.88 + 0.17 * silt, shallows * submerged);
	float west = max(bank_canopy(p, vec2(-11.0, -135.1), 1.0, 8.9),
		bank_canopy(p, vec2(-11.9, -143.0), 1.0, 8.5));
	float east = max(bank_canopy(p, vec2(11.8, -139.6), -1.0, 8.4),
		bank_canopy(p, vec2(10.1, -145.9), -1.0, 8.8));
	float canopy = max(west, east);
	water *= mix(vec3(1.0), vec3(0.53, 0.61, 0.67), canopy);
	float haze = (1.0 - smoothstep(-149.6, -134.2, p.y)) * smoothstep(0.33, 0.80, sky);
	water = mix(water, base * vec3(0.81, 1.03, 1.15), haze * 0.21);

	// A warm, broken outline under the stone petals and only in their lee.
	vec2 petal_at = p - vec2(0.84, -147.82);
	vec2 petal = vec2(petal_at.x - petal_at.y, petal_at.x + petal_at.y) * vec2(0.39, 0.54);
	petal.x += water_wave(p) * 0.14;
	float angle = atan(petal.y, petal.x + 0.00001);
	float arc = length(petal) - (0.76 + 0.20 * sin(angle * 5.0 + 0.82));
	float petal_rim = (1.0 - smoothstep(0.024, 0.11, abs(arc))) * smoothstep(-0.52, 0.11, petal.y);
	float wave = water_wave(p);
	float riffle = ice_riffles(p, silt);
	water *= 1.0 + wave * mix(0.065, 0.11, canopy);
	water += base * vec3(0.47, 0.61, 0.68) * riffle * mix(0.50, 0.33, canopy);
	return water * vec3(1.0, 0.976, 0.96) + base * petal_rim * vec3(0.30, 0.24, 0.17);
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
	vec3 color = base;
	float rough = 0.88;
	float specular = 0.27;
	if (kind == 7) {
		vec2 bark = bark_metres(p, at.y);
		detail = ground_detail(bark / 3.7, vec2(1.0, 1.0), BARK);
		float ridges = noise(bark * vec2(4.5, 0.43) + vec2(29.0, 7.0));
		detail *= mix(0.83, 1.12, smoothstep(0.28, 0.74, ridges));
		color = root_colour(bark, base, max(normal_local.y, 0.0), dot(detail, LUMA));
		color *= vec3(0.98, 0.94, 0.91);
		strength = mix(0.74, 0.88, smoothstep(0.02, 0.09, base.g - base.b));
		displacement = 0.035;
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
			color *= vec3(1.13, 1.10, 1.03);
			float gate = 1.0 - smoothstep(-111.5, -100.0, p.y);
			float calm = 1.0 - smoothstep(2.6, 6.3, abs(p.x + 0.3));
			strength = mix(strength, mix(0.68, 0.46, calm), gate);
			vec3 stone_tint = mix(vec3(0.93, 0.96, 1.008), vec3(0.993, 1.01, 1.035), calm);
			color *= mix(vec3(1.0), stone_tint, gate);
		} else if (kind == 2) {
			mineral = true;
			color *= vec3(1.10, 1.09, 1.07);
		} else if (kind == 3) {
			// Blue limestone forms the broad channel floor beneath its mineral lips.
			color *= vec3(1.16, 1.18, 1.16);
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
				color *= mix(vec3(1.12, 1.13, 1.10), vec3(0.69, 0.77, 0.79), overhang);
				// The raised rectangular pool has a worn flagstone apron.
				vec2 pool = abs(p - vec2(-7.6, -98.0));
				float margin = max(pool.x - 1.85, pool.y - 4.0);
				float apron = 1.0 - smoothstep(0.42, 1.19, margin + fbm(p * 1.34) * 0.37);
				vec2 flag = slabs(p + vec2(0.03, 0.16) * noise(p * 0.74), vec2(0.62, 1.07));
				float seams = joint(flag.x, 0.009);
				vec3 stones = base * vec3(0.82, 0.88, 0.81) * (0.82 + flag.y * 0.27 - seams * 0.16);
				color = mix(color, stones, apron * 0.83);
			} else {
				color = fountain_shallows(p, base) * vec3(1.035, 1.028, 0.982);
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
		float spacing = mineral ? 5.8 : 3.25;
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
	float height = displacement * (relief - 1.0) - 0.011 * line;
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
