shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
// Every Garden fight floor. The vertex colour is the floor's tone and its alpha picks the pattern (kind / 8).
// Warm stone, cool wet silt and pale roots sit underneath the brighter combat effects.
// Coordinates are in layout metres, with the ash road greying into the garden along -Z.
#include "res://game/campaign/surfaces/ground_detail.gdshaderinc"

const vec3 LIMESTONE = vec3(0.585, 0.546, 0.496);
const vec3 BARK = vec3(0.575, 0.530, 0.472);
const vec3 MINERAL = vec3(0.519, 0.534, 0.518);
const vec3 WATER = vec3(0.359, 0.407, 0.428);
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

// Leaning crowns break up the water reflections beside the real banks.
float branch_shadow(vec2 p, float axis, float span, float width) {
	float bark = 1.0 - smoothstep(width, width * 2.9 + 0.035, abs(p.y - axis));
	return bark * (1.0 - smoothstep(span * 0.52, span, p.x));
}

float bank_canopy(vec2 p, vec2 root, float side, float extent) {
	vec2 q = (p - root) * vec2(side, 1.0);
	float reach = q.x / extent;
	float envelope = smoothstep(-1.9, 0.10, q.x) * (1.0 - smoothstep(0.30, 1.08, reach));
	vec2 ripple_space = vec2(p.y * 0.44 + p.x * 0.27, p.x * 0.23 - p.y * 0.37);
	float distort = (noise(ripple_space * 4.9 + 17.3) - 0.5) * 0.28;
	q.y += distort + sin(q.x * 0.62) * 0.24;
	float fork = -0.27 * q.x - 0.36;
	float trunk = branch_shadow(q, fork, extent, mix(0.24, 0.035, clamp(reach, 0.0, 1.0)));
	float limb = branch_shadow(q, 0.73 * q.x - 1.67, extent * 0.79, 0.085) * smoothstep(0.8, 2.3, q.x);
	float twig = branch_shadow(q, -0.61 * q.x + 0.62, extent * 0.95, 0.052) * smoothstep(1.55, 3.1, q.x);
	float crown = exp(-abs(q.y - fork) * 0.19) * envelope;
	vec2 dapple = vec2(q.x * 0.68, q.y * 0.82) + vec2(q.y * 0.23, q.x * 0.24);
	float leaves = noise(dapple + vec2(13.0, 25.0)) * 0.69 + noise(dapple * 2.7 + 31.0) * 0.31;
	float clusters = smoothstep(0.39, 0.70, leaves) * crown;
	float veiled = 0.31 + 0.69 * smoothstep(0.22, 0.66, leaves);
	float twigs = max(trunk * veiled, max(limb * 0.81, twig * 0.73)) * envelope;
	return clamp(clusters * 0.71 + twigs * 0.38, 0.0, 1.0);
}

vec3 fountain_shallows(vec2 p, vec3 base) {
	float bank = abs(p.x + 1.0) * 0.087;
	float depth = smoothstep(0.16, 0.92, bank);
	vec3 water = mix(base * vec3(0.92, 0.96, 0.99), base * vec3(0.50, 0.67, 0.75), depth);
	float left_crown = bank_canopy(p, vec2(-11.7, -136.9), 1.0, 9.2);
	float right_crown = bank_canopy(p, vec2(11.2, -144.0), -1.0, 8.9);
	water *= mix(vec3(1.0), vec3(0.45, 0.56, 0.62), max(left_crown, right_crown));

	// A faint reflection of the fountain's outer petals beside the real statue.
	vec2 petal_at = p - vec2(0.84, -147.82);
	vec2 petal = vec2(petal_at.x - petal_at.y, petal_at.x + petal_at.y) * vec2(0.39, 0.54);
	petal.x += (noise(p * 2.5 + 22.1) - 0.5) * 0.16;
	float angle = atan(petal.y, petal.x + 0.00001);
	float arc = length(petal) - (0.76 + 0.20 * sin(angle * 5.0 + 0.82));
	float petal_rim = (1.0 - smoothstep(0.024, 0.11, abs(arc))) * smoothstep(-0.52, 0.11, petal.y);
	return water + base * petal_rim * vec3(0.32, 0.28, 0.20);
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
		detail = ground_detail(bark / 4.0, vec2(1.0, 1.0), BARK);
		color = root_colour(bark, base, max(normal_local.y, 0.0), dot(detail, LUMA));
		color *= vec3(0.98, 0.94, 0.91);
		strength = mix(0.74, 0.88, smoothstep(0.02, 0.09, base.g - base.b));
		displacement = 0.032;
	} else if (kind == 8) {
		// The coping wraps the raised edges. Project from the side on steep faces.
		vec3 face = abs(normal_local);
		vec2 metres = p;
		if (face.y < 0.6) {
			metres = vec2(face.x > face.z ? at.z : at.x, at.y * 1.25);
		}
		detail = ground_detail(metres / 3.4, vec2(2.0, 1.0), MINERAL);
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
			color *= vec3(1.10, 1.10, 1.06);
		} else if (kind == 2) {
			mineral = true;
			color *= vec3(1.10, 1.09, 1.07);
		} else if (kind == 3) {
			// Blue limestone forms the broad channel floor beneath its mineral lips.
			color *= vec3(1.19, 1.20, 1.12);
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
				color *= mix(vec3(1.15, 1.16, 1.12), vec3(0.63, 0.75, 0.75), overhang);
			} else {
				color = fountain_shallows(p, base) * vec3(1.08, 1.10, 1.05);
				tile = vec2(2.0, 2.0);
				mean_rgb = WATER;
				// Stretch the reflected wavelets along the court. Keep the darkest
				// part of the atlas soft so the nearby banks supply the tree shapes.
				metres = mineral_metres(p) * vec2(0.60, 1.0);
				strength = 0.52;
				displacement = 0.004;
				rough = 0.26;
				specular = 0.48;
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
			strength = mix(0.45, 0.83, outer);
			displacement = 0.012;
		}
		float spacing = mineral ? 5.8 : 3.25;
		detail = ground_detail(metres / spacing, tile, mean_rgb);
		if (rough < 0.30) {
			float luminance = dot(detail, LUMA);
			detail = mix(vec3(luminance), detail, 0.36);
			detail = 1.0 + (detail - 1.0) * mix(0.62, 0.76, smoothstep(0.65, 1.15, luminance));
		} else {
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
	ALBEDO = color * detail;
	EMISSION = ALBEDO * 0.05;
	ROUGHNESS = clamp(mix(rough + (1.0 - relief) * 0.16, 1.0, line), 0.16, 1.0);
	SPECULAR = specular;
}
