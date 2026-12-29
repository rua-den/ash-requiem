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

// Worn terrace joints and old water deposits. Also used where the pool joins the terrace.
vec3 terrace_strata(vec2 p, float grain, float patch, vec2 fracture) {
	float flow = p.x * 0.46 + sin(p.y * 0.29 + p.x * 0.20) * 0.52 + fbm(p * 0.26) * 2.9;
	float sheet = smoothstep(0.19, 0.75, 0.5 + 0.5 * sin(flow));
	vec2 c = cells(p * vec2(0.81, 0.68) + vec2(grain, patch) * 0.52 + fracture);
	float edge = (1.0 - smoothstep(0.009, 0.037, c.x)) * mix(0.39, 0.72, sheet);
	return vec3(edge, 0.9 + 0.16 * c.y, sheet);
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
		// Sweeping grain follows the length of the pale root bridge.
		float bend = sin(p.y * 0.21) * 1.32 + sin(p.y * 0.39 + p.x * 0.57) * 0.61;
		float curl = noise(p * vec2(0.22, 0.16) + 33.0) * 1.05;
		vec2 flow = vec2(p.x + bend + curl + at.y * 0.43, p.y + sin(p.x * 0.38));
		float knot = noise(flow * vec2(0.93, 0.24) + 18.0);
		float fibre = noise(flow * vec2(3.65, 0.29) + knot * 0.46);
		float vein = smoothstep(0.66, 0.89, fibre * 0.76 + knot * 0.24);
		float wood_strand = noise(flow * vec2(8.4, 0.96) + knot * vec2(1.35, 0.59));
		float split = smoothstep(0.68, 0.88, noise(flow * vec2(4.6, 0.45) + vec2(3.2, 9.3)));
		vec3 color = base * mix(vec3(0.90, 0.89, 0.87), vec3(1.15, 1.12, 1.1), knot);
		color *= (1.0 - 0.24 * vein - 0.20 * split) * (0.90 + 0.15 * wood_strand);
		float root_moss = smoothstep(0.44, 0.75, noise(flow * vec2(1.28, 0.34) + 41.0));
		color = mix(color, moss * 0.78, root_moss * mix(0.63, 0.23, smoothstep(0.18, 0.90, normal_local.y)));
		ALBEDO = color;
		EMISSION = color * 0.08;
		ROUGHNESS = 0.87;
		SPECULAR = 0.24;
	} else if (kind == 8) {
		// Lime deposits collect along the terraced cliff and basin lips.
		float stone = noise(p * 0.8 + at.y * 0.6);
		float shelf = noise(vec2(p.x * 0.28 + p.y * 0.65, at.y * 5.4));
		float strata = noise(vec2(p.x * 0.72 + p.y * 0.68, at.y * 9.2));
		float stains = smoothstep(0.44, 0.70, noise(p * 1.55 + at.y * 0.41));
		vec3 limestone = base * (0.64 + stone * 0.40 + shelf * 0.19 + strata * 0.34);
		ALBEDO = mix(limestone, moss * 0.71, stains * (0.22 + 0.48 * max(normal_local.y, 0.0)));
		ROUGHNESS = 0.82;
		SPECULAR = 0.25;
	} else {
		float grain = noise(p * vec2(1.35, 1.8));
		float grit = noise(p * 8.0 + 28.1);
		vec2 fracture = (vec2(noise(p * 2.16), noise(p * 2.43 + 9.7)) - 0.5) * 0.10;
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
			// Gate limestone: a few filled cracks bleed into a worn continuous surface.
			vec2 c = cells(p * 0.83 + vec2(grain, patch_tone) * 0.71 + fracture * 1.7);
			line = (1.0 - smoothstep(0.008, 0.026, c.x)) * mix(0.24, 0.57, patch_tone);
			tone = 0.94 + 0.11 * c.y;
			color = mix(color, base * vec3(0.80, 0.82, 0.81), patch_tone * 0.42);
		} else if (kind == 2 || kind == 3) {
			vec3 terrace = terrace_strata(p, grain, patch_tone, fracture);
			line = terrace.x;
			tone = terrace.y;
			color = mix(base * 1.10, base * vec3(0.70, 0.94, 1.03), terrace.z * 0.63);
			rough = mix(0.9, 0.62, terrace.z * float(kind == 3));
		} else if (kind == 4) {
			// Narrow setts: the shortcut and the fountain steps.
			vec2 s = slabs(p, vec2(0.92, 0.46));
			line = joint(s.x, 0.014);
			tone = 0.88 + 0.22 * s.y;
		} else if (kind == 5) {
			// Submerged limestone and silica deposits. The wet seams and glints are still, like the fountain.
			vec2 shore_at = p * vec2(0.23, 0.15) + vec2(patch_tone, grain) * 0.25;
			float shallow = noise(shore_at + vec2(20.9, 7.4)) * 0.61 + noise(shore_at * 1.56 + 18.0) * 0.39;
			bool reservoir = at.z >= -120.0;
			float basin_bank = abs(p.x + 1.3) / 10.4;
			if (reservoir) {
				float grade = p.x + p.y * 0.24 + 26.9 + (shallow - 0.5) * 7.4;
				shallow = mix(shallow, 0.18 + 0.63 * smoothstep(-6.0, 9.0, grade), 0.81);
			} else {
				float shoreline = basin_bank + (shallow - 0.5) * 0.34 + (grain - 0.5) * 0.055;
				shallow = mix(shallow, smoothstep(0.25, 0.99, shoreline), 0.59);
			}
			float water = smoothstep(0.35, 0.67, shallow);
			float seam = 1.0 - smoothstep(0.003, 0.022, abs(shallow - 0.52));
			float silt = seam * smoothstep(0.28, 0.68, patch_tone + 0.10 * grain);
			vec2 c = cells(p * 0.71 + fracture + vec2(grain, patch_tone) * 0.35);
			line = (1.0 - smoothstep(0.012, 0.047, c.x)) * mix(0.53, 0.15, water);
			vec3 dry = base * (reservoir ? vec3(1.19, 1.06, 1.22) : vec3(1.10, 1.08, 1.04));
			vec3 depth = base * (reservoir ? vec3(0.55, 0.89, 0.89) : vec3(0.49, 0.67, 0.79));
			color = mix(dry, depth, water * 0.84);
			color += base * silt * vec3(0.31, 0.29, 0.26);
			// Fractured reflections reach inward from the banks, with thin stems in a softer crown.
			float ripple = noise(p * vec2(1.12, 6.3) + grain * 0.63);
			vec2 reflection = vec2(p.y + p.x * 0.73 + ripple * 0.22, p.x);
			float leafy = smoothstep(0.36, 0.77, noise(reflection * vec2(1.7, 0.42)));
			float stem = smoothstep(0.59, 0.85, noise(reflection * vec2(3.1, 0.15) + 8.35));
			float rim_shade = smoothstep(reservoir ? 0.44 : 0.29, 1.04, basin_bank) * water;
			color = mix(color, depth * vec3(0.35, 0.38, 0.47), rim_shade * (leafy * 0.30 + stem * 0.34));
			float glint = smoothstep(0.66, 0.94, ripple) * water * (1.0 - patch_tone);
			color += glint * vec3(0.038, 0.057, 0.069);
			rough = mix(0.78, 0.25, water * 0.83);
			tone = 0.92 + 0.15 * c.y;
			if (reservoir) {
				float join = max(smoothstep(-92.5, -90.0, p.y), 1.0 - smoothstep(-106.0, -103.4, p.y));
				if (join > 0.0) {
					vec3 terrace = terrace_strata(p, grain, patch_tone, fracture);
					vec3 terrace_color = mix(base * 1.10, base * vec3(0.70, 0.94, 1.03), terrace.z * 0.63);
					color = mix(color, terrace_color, join);
					line = mix(line, terrace.x, join);
					tone = mix(tone, terrace.y, join);
					rough = mix(rough, 0.90, join);
				}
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
		if (face_up) {
			float cut_variation = noise(p * vec2(0.86, 0.35) + 9.0);
			color *= 0.99 + 0.12 * wear + 0.06 * cut_variation;
			color += color * dressed_edge * 0.12 * cut_variation;
		}
		color *= tone * (0.95 + 0.12 * grain) * (0.91 + 0.18 * patch_tone) * (0.95 + 0.10 * grit);
		float mossy = smoothstep(0.46, 0.68, fbm(p * 0.75 + 57.0));
		if (kind == 0) {
			mossy *= garden;
		} else if (kind == 4 || kind == 6) {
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
