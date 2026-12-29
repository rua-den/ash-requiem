shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
// Every Garden fight floor. The vertex colour is the floor's tone and its alpha picks the pattern (kind / 8).
// Warm stone, cool wet silt and pale roots sit underneath the brighter combat effects.
// Object space = layout space, so the ash road greys into garden along -Z. Nothing moves.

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

// A fracture runs along a distorted ridge with periodic healed sections.
float fracture_field(vec2 p) {
	vec2 warp = vec2(noise(p * 1.6 + 18.0), noise(p * 1.8 + 37.0));
	vec2 seam_at = p * vec2(0.99, 1.26) + (warp - 0.5) * 0.50;
	return noise(seam_at) + (noise(p * 5.5 + 7.0) - 0.5) * 0.12;
}

float fracture_line(float field, float width) {
	float aa = clamp(fwidth(field) * 0.55, 0.004, 0.042);
	return 1.0 - smoothstep(width, width + aa, abs(field - 0.49));
}

vec3 broken_stone(vec2 p, vec3 base, bool slate) {
	float field = fracture_field(p * (slate ? 0.92 : 0.85));
	float fault = fracture_line(field, slate ? 0.019 : 0.015);
	float exposed = smoothstep(0.30, 0.63, noise(p * 0.79 + 19.0));
	float ledge = smoothstep(0.49, 0.52, field) - smoothstep(0.54, 0.59, field);
	// Narrow fissures end into the main cracks and leave some beds undamaged.
	float chips = fracture_line(fracture_field(vec2(p.y - p.x * 0.62, p.x + p.y * 0.35) * 1.59 + 13.0), 0.009);
	chips *= smoothstep(0.17, 0.43, field) * (1.0 - smoothstep(0.51, 0.66, field));
	float pits = smoothstep(0.68, 0.91, noise(p * 15.2 + 91.0));
	float flakes = noise((p + vec2(0.17 * p.y, 0.0)) * vec2(3.5, 7.2));
	float thin_bed = smoothstep(0.16, 0.69, noise(p * vec2(0.86, 1.45) + 13.5));
	vec3 body = slate ? vec3(1.00, 1.01, 1.00) : vec3(1.02, 0.98, 0.93);
	vec3 pale = slate ? vec3(1.12, 1.11, 1.13) : vec3(1.10, 1.05, 1.02);
	vec3 stone = base * mix(body, pale, thin_bed * 0.74);
	stone *= 0.94 + 0.12 * flakes + 0.085 * smoothstep(0.45, 0.58, field) - 0.20 * pits;
	stone *= 1.0 - fault * (0.045 + 0.31 * exposed) - chips * 0.18;
	return stone + base * ledge * exposed * vec3(0.15, 0.13, 0.11);
}

// Long carved strands pinch and diverge around grain knots instead of reading as brush strokes.
vec3 root_wood(vec2 p, vec3 base, float y, float up) {
	float sweep = sin(p.y * 0.25 + p.x * 0.12) * 1.30 + sin(p.y * 0.54 + p.x * 0.44) * 0.36;
	vec2 q = vec2(p.x + sweep + y * 0.42, p.y);
	vec2 knot_cell = floor(q / vec2(2.8, 5.2));
	vec2 eye = (fract(q / vec2(2.8, 5.2)) - 0.5) * vec2(1.9, 5.1);
	float knot = exp(-dot(eye, eye) * 3.7) * smoothstep(0.48, 0.85, hash(knot_cell + 19.0));
	float curl = noise(q * vec2(0.55, 0.31) + 26.5) * 1.25;
	q.x += curl + knot * (0.52 + eye.x) * 0.66;
	float fluting = sin(q.x * 8.9 + noise(q * vec2(0.7, 0.18)) * 2.0);
	float fibre = noise(q * vec2(6.65, 0.62) + 17.0);
	float whisker = noise(q * vec2(18.5, 1.72) + 33.0);
	float first = smoothstep(0.63, 0.89, fibre);
	float split = smoothstep(0.58, 0.87, noise(q * vec2(2.2, 0.39) + 6.8)) * first;
	float sheen = smoothstep(0.01, 0.36, fluting) * (1.0 - smoothstep(0.44, 0.85, fluting));
	float luma = dot(base, vec3(0.2126, 0.7152, 0.0722));
	vec3 wood = mix(base, vec3(luma), 0.38) * vec3(1.02, 1.01, 0.99);
	wood *= 0.94 + 0.035 * fluting + 0.068 * sheen + 0.17 * whisker;
	float grain_cut = smoothstep(0.60, 0.79, noise(q * vec2(15.6, 1.84) + 22.4));
	grain_cut *= smoothstep(0.36, 0.66, noise(q * vec2(0.94, 0.49) + 8.1));
	wood *= 1.0 - 0.16 * first - 0.27 * split - 0.20 * knot - 0.28 * grain_cut;
	float strand = noise(q * vec2(0.94, 0.39) + 41.0);
	float moss_edge = strand * 0.61 + noise(p * 2.7 + 17.0) * 0.23 + 0.16 * whisker;
	float bankwood = smoothstep(0.021, 0.089, base.g - base.b);
	float moss_mask = smoothstep(0.55 + 0.16 * up - bankwood * 0.19, 0.77 + 0.065 * up,
		moss_edge + first * 0.095 + bankwood * 0.18);
	vec3 cover = moss * vec3(0.79, 0.81, 0.72) * (0.57 + 0.36 * whisker + 0.26 * strand);
	return mix(wood, cover, moss_mask * 0.89);
}

// Closely spaced mineral fronts follow the shallow terrace's contours and feather away as they dry.
vec3 shell_layers(vec2 p, vec3 base) {
	vec2 fold = vec2(p.x * 0.86 + p.y * 0.13, p.y * 0.82);
	// A mineral shelf spreads outward from either bank and is wider where the water lingers.
	float west = length((fold - vec2(-20.5, -79.3)) * vec2(0.81, 0.55));
	float east = length((fold - vec2(-6.6, -81.2)) * vec2(0.94, 0.42));
	float shore = min(west, east) + sin(p.y * 0.84 + p.x * 0.49) * 0.52;
	shore += noise(p * vec2(0.71, 0.55) + 17.0) * 0.76;
	float front = shore + noise(p * 0.18 + 22.0) * 0.8;
	float shelf = smoothstep(2.3, 5.8, front);
	float shell = abs(sin(front * 5.6 + 0.81 * sin(front * 2.3)));
	float deposit = (1.0 - smoothstep(0.06, 0.26 + min(fwidth(shell), 0.27), shell));
	deposit *= (1.0 - smoothstep(2.7, 6.1, front)) * mix(0.26, 0.93, noise(p * 0.72 + 13.0));
	float flakes = noise(p * 9.2);
	float glaze = noise(p * vec2(0.23, 0.60) + 5.0);
	vec3 blue = base * vec3(0.78, 0.99, 1.00);
	vec3 pearl = base * vec3(1.12, 1.10, 1.06);
	vec3 stone = mix(blue, pearl, shelf * (0.64 + 0.27 * glaze));
	stone += base * vec3(0.43, 0.42, 0.36) * deposit;
	return stone * (0.98 + 0.07 * flakes + 0.07 * glaze);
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
	float bank = abs(p.x + 1.0) * 0.087 + sin(p.y * 0.69 + p.x * 0.41) * 0.11;
	vec2 across = vec2(p.x - p.y, p.y + p.x);
	float ripple = noise(across * vec2(0.91, 6.4) + 22.1);
	vec2 shade_at = vec2(p.x * 0.91 + 0.21 * p.y + (ripple - 0.5) * 0.31, p.y);
	float trunks = noise(shade_at * vec2(1.47, 0.16) + 31.0);
	float crown = noise(shade_at * vec2(0.58, 0.41) + 17.0);
	float reflection = smoothstep(0.37, 0.72, trunks) * (0.32 + 0.68 * crown);
	float depth = smoothstep(0.16, 0.92, bank);
	vec3 water = mix(base * vec3(0.92, 0.96, 0.99), base * vec3(0.50, 0.67, 0.75), depth);
	float canopy = smoothstep(0.47, 0.66, noise(shade_at * vec2(1.8, 0.41) + 7.2));
	water *= 0.99 + 0.08 * crown - (reflection + 0.22 * canopy) * (0.09 + 0.20 * depth);
	float left_crown = bank_canopy(p, vec2(-11.7, -136.9), 1.0, 9.2);
	float right_crown = bank_canopy(p, vec2(11.2, -144.0), -1.0, 8.9);
	float branches = max(left_crown, right_crown);
	water *= mix(vec3(1.0), vec3(0.45, 0.56, 0.62), branches);
	float shelf = smoothstep(0.24, 0.86, bank + (noise(p * 0.64) - 0.5) * 0.32);
	float contour = abs(sin((bank + noise(p * 0.47) * 0.24) * 14.0));
	float mineral = (1.0 - smoothstep(0.08, 0.24, contour)) * shelf * smoothstep(0.20, 0.69, crown);
	float glint = smoothstep(0.69, 0.94, ripple) * (0.25 + 0.75 * reflection);

	// The fountain's pale outer petals reflect into the edge of the court, broken up by still ripples.
	vec2 petal_at = p - vec2(0.84, -147.82);
	vec2 petal = vec2(petal_at.x - petal_at.y, petal_at.x + petal_at.y) * vec2(0.39, 0.54);
	petal.x += (ripple - 0.5) * 0.15;
	float angle = atan(petal.y, petal.x + 0.00001);
	float arc = length(petal) - (0.76 + 0.20 * sin(angle * 5.0 + 0.82));
	float petal_rim = (1.0 - smoothstep(0.024, 0.11, abs(arc))) * smoothstep(-0.52, 0.11, petal.y);
	float petal_shade = (1.0 - smoothstep(-0.21, 0.08, arc)) * smoothstep(-0.44, 0.47, petal.y);
	float lotus = (petal_shade * 0.25 + petal_rim * 0.94) * (0.34 + 0.66 * ripple);
	return water + base * (mineral * vec3(0.41, 0.37, 0.32) + glint * vec3(0.10, 0.14, 0.17)
		+ lotus * vec3(0.58, 0.48, 0.35));
}

void vertex() {
	at = VERTEX;
	normal_local = NORMAL;
}

void fragment() {
	int kind = int(round(COLOR.a * 8.0));
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	vec2 p = at.xz;
	if (kind == 7) {
		vec3 color = root_wood(p, base, at.y, clamp(normal_local.y, 0.0, 1.0));
		ALBEDO = color;
		EMISSION = color * 0.08;
		ROUGHNESS = 0.87;
		SPECULAR = 0.24;
	} else if (kind == 8) {
		// Lime deposits collect along the terraced cliff and basin lips.
		float stone = noise(p * 0.8 + at.y * 0.6);
		float shelf = noise(vec2(p.x * 0.28 + p.y * 0.65, at.y * 5.4));
		float strata = noise(vec2(p.x * 0.72 + p.y * 0.68, at.y * 9.2));
		float stains = smoothstep(0.40, 0.75, noise(p * 1.55 + at.y * 0.41));
		vec3 limestone = base * (0.64 + stone * 0.40 + shelf * 0.19 + strata * 0.34);
		ALBEDO = mix(limestone, moss * 0.71, stains * (0.22 + 0.48 * max(normal_local.y, 0.0)));
		ROUGHNESS = 0.82;
		SPECULAR = 0.25;
	} else {
		float grain = noise(p * vec2(1.35, 1.8));
		float grit = noise(p * 8.0 + 28.1);
		float patch_tone = fbm(p * 0.22 + 3.7);
		float garden = smoothstep(0.0, 1.0, clamp((at.z - garden_from) / (garden_to - garden_from), 0.0, 1.0));
		float line = 0.0;
		float tone = 1.0;
		vec3 color = base;
		float rough = 0.92;
		if (normal_local.y < 0.6) {
			// Deck sides: plain masonry courses.
			vec2 s = slabs(vec2(at.x + at.z, at.y), vec2(1.1, 0.4));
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
			color = broken_stone(p, base, false);
		} else if (kind == 2 || kind == 3) {
			color = kind == 3 ? broken_stone(p, base, true) : shell_layers(p, base);
			rough = kind == 3 ? 0.79 : 0.66;
		} else if (kind == 4) {
			// Narrow setts: the shortcut and the fountain steps.
			vec2 s = slabs(p, vec2(0.92, 0.46));
			line = joint(s.x, 0.014);
			tone = 0.88 + 0.22 * s.y;
		} else if (kind == 5) {
			bool reservoir = at.z >= -120.0;
			if (reservoir) {
				color = shell_layers(p, base);
				float west = bank_canopy(p, vec2(-10.7, -99.3), 1.0, 8.8);
				float east = bank_canopy(p, vec2(7.2, -101.6), -1.0, 7.0);
				float overhang = max(west, east);
				color *= mix(vec3(0.95, 0.96, 0.97), vec3(0.52, 0.63, 0.65), overhang);
				rough = 0.66;
			} else {
				color = fountain_shallows(p, base);
				rough = 0.28;
			}
		} else {
			// Ramps: shallow steps that only look like steps.
			float step_at = at.z / 0.62;
			float f = fract(step_at);
			line = (1.0 - smoothstep(0.02, 0.09, f)) * 0.6;
			tone = 0.95 + 0.1 * smoothstep(0.55, 1.0, f) + 0.06 * hash(vec2(floor(at.x * 0.8), floor(step_at)));
		}
		// Broad worn faces and a shallow stone edge. The ash is brushed into
		// joints in patches rather than tracing every cobble at full contrast.
		bool face_up = normal_local.y >= 0.6;
		float dressed_edge = line * (1.0 - line) * 4.0;
		float wear = smoothstep(0.39, 0.69, noise(p * vec2(0.30, 0.18) + 13.0));
		if (face_up && kind != 2 && kind != 5) {
			float cut_variation = noise(p * vec2(0.86, 0.35) + 9.0);
			color *= 0.99 + 0.12 * wear + 0.06 * cut_variation;
			color += color * dressed_edge * 0.12 * cut_variation;
		}
		color *= tone * (0.98 + 0.08 * grain) * (0.97 + 0.06 * patch_tone) * (0.96 + 0.08 * grit);
		float mossy = smoothstep(0.46, 0.68, fbm(p * 0.75 + 57.0));
		if (kind == 0) {
			mossy *= garden;
		} else if (kind == 2 || kind == 4 || kind == 5 || kind == 6) {
			mossy *= 0.35;
		}
		color = mix(color, moss, mossy * (0.19 + 0.48 * line));
		float joint_depth = face_up ? mix(0.52, 0.32, wear) : 0.78;
		color = mix(color, base * 0.42, line * joint_depth);
		rough = mix(rough - 0.055 * wear, 1.0, line);
		ALBEDO = color;
		EMISSION = color * 0.05;
		ROUGHNESS = rough;
		SPECULAR = 0.25;
	}
}
