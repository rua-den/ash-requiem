shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
// Every Garden fight floor. The vertex colour is the floor's tone and its alpha picks the pattern (kind / 8).
// Kept mid-dark, cool and low in contrast: red fans, lanes, rims and the yellow way out are read on top of it.
// Object space = layout space, so the ash road greys into garden along -Z. Nothing moves.

uniform float garden_from = -30.0;
uniform float garden_to = -105.0;
uniform vec3 garden_tint : source_color = vec3(0.33, 0.37, 0.39);
uniform vec3 moss : source_color = vec3(0.17, 0.23, 0.22);
uniform vec3 court_center = vec3(0.0, 5.0, -138.0);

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

void vertex() {
	at = VERTEX;
	normal_local = NORMAL;
}

void fragment() {
	int kind = int(round(COLOR.a * 8.0));
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	vec2 p = at.xz;
	float grain = noise(p * vec2(1.35, 1.8));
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
		// Garden flags: the gate yard and the paths under the arch.
		vec2 s = slabs(p, vec2(1.6, 1.6));
		line = joint(s.x, 0.022);
		tone = 0.9 + 0.17 * s.y;
		float ring = 1.0 - smoothstep(0.05, 0.11, abs(length(p - vec2(0.0, -113.0)) - 4.6));
		color = mix(color, base * 1.35, ring * 0.45);
	} else if (kind == 2) {
		// Terrace slabs: large, worn, a darker chequer now and then.
		vec2 s = slabs(p, vec2(2.15, 1.45));
		line = joint(s.x, 0.016);
		tone = 0.9 + 0.16 * s.y - step(0.83, s.y) * 0.1;
	} else if (kind == 3) {
		// The dry channel: cracked silt with old tide lines.
		vec2 c = cells(p * 0.95 + (vec2(noise(p * 1.4), noise(p * 1.4 + 9.0)) - 0.5) * 0.5);
		line = (1.0 - smoothstep(0.02, 0.06, c.x)) * 0.85;
		tone = 0.9 + 0.18 * c.y;
		float tide = 0.5 + 0.5 * sin(p.x * 2.4 + fbm(p * 0.5) * 5.0);
		tone *= 1.0 - smoothstep(0.86, 1.0, tide) * 0.14;
	} else if (kind == 4) {
		// Narrow setts: the shortcut and the fountain steps.
		vec2 s = slabs(p, vec2(0.92, 0.46));
		line = joint(s.x, 0.014);
		tone = 0.88 + 0.22 * s.y;
	} else if (kind == 5) {
		// The fountain court: rings and spokes around the middle, so distance can be judged in the fight.
		vec2 from = p - court_center.xz;
		float r = length(from);
		float ring_at = r / 2.4;
		float ring_line = (0.5 - abs(fract(ring_at) - 0.5)) * 2.4;
		float spokes = 8.0 + 8.0 * step(2.0, floor(ring_at)) + 16.0 * step(4.0, floor(ring_at));
		float turn = atan(from.y, from.x) / TAU * spokes + 0.5 * mod(floor(ring_at), 2.0);
		float spoke_line = (0.5 - abs(fract(turn) - 0.5)) * TAU * r / spokes;
		line = joint(min(ring_line, r > 1.2 ? spoke_line : 1.0), 0.018);
		tone = 0.9 + 0.17 * hash(vec2(floor(ring_at), floor(turn)));
		float inlay = 1.0 - smoothstep(0.07, 0.13, abs(r - 7.2));
		inlay = max(inlay, (1.0 - smoothstep(0.05, 0.1, abs(r - 4.8))) * 0.7);
		float flower = 1.0 - smoothstep(0.05, 0.11, abs(r - 2.3 - 1.5 * abs(cos(atan(from.y, from.x) * 4.0))));
		color = mix(color, base * 1.5, max(inlay, flower * 0.7) * 0.6);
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
	color *= tone * (0.95 + 0.12 * grain) * (0.91 + 0.18 * patch_tone);
	float mossy = smoothstep(0.46, 0.68, fbm(p * 0.75 + 57.0));
	if (kind == 0) {
		mossy *= garden;
	} else if (kind == 4 || kind == 6) {
		mossy *= 0.35;
	}
	color = mix(color, moss, mossy * (0.13 + 0.48 * line));
	float joint_depth = face_up ? mix(0.52, 0.32, wear) : 0.78;
	color = mix(color, base * 0.42, line * joint_depth);
	rough = mix(rough - 0.055 * wear, 1.0, line);
	ALBEDO = color;
	ROUGHNESS = rough;
	SPECULAR = 0.25;
}
