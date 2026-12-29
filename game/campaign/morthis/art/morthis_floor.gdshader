shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
// Morthis: wind-blown ash over fractured slate. The vertex colour is the floor's tone and its alpha picks the pattern
// (kind / 8). Mid-dark and unsaturated, so red warnings and dark bodies both read on it. Object space = layout space.

uniform vec3 court_center = vec3(2.0, 0.0, -100.0);
uniform vec3 sheen : source_color = vec3(0.93, 0.86, 0.7);

// Where Kane's feet are (layout space): the wet stones round him hold more of the pale sky, so his dark armour
// stands clear of them. Far below every floor until the art names him.
uniform vec3 hero_foot = vec3(0.0, -100.0, 0.0);

varying vec3 at;
varying vec3 normal_local;

// Seeded random texels (made by morthis_art.gd): one fetch where a hash would cost several.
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

// Distance in metres to the joint of running-bond stones (x) and the stone's random value (y).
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
	// Warped strata follow the street instead of tracing the rectangular deck.
	float drift = fbm(p * vec2(0.34, 0.18));
	float grain = noise(p * 4.4);
	float ridge = drift + 0.035 * grain;
	float line = 0.0;
	float tone = 1.0;
	vec3 color = base;
	if (normal_local.y < 0.6) {
		vec2 s = slabs(vec2(at.x + at.z, at.y), vec2(1.1, 0.4));
		color = base * 0.55;
		line = joint(s.x, 0.012);
		tone = 0.85 + 0.3 * s.y;
	} else if (kind == 1) {
		float f = fract(at.z / 0.55);
		line = (1.0 - smoothstep(0.03, 0.12, f)) * 0.9;
		tone = 0.9 + 0.3 * smoothstep(0.68, 0.9, f);
	} else {
		float crosswind = p.x * 0.38 + sin(p.y * 0.57) + 2.7 * ridge;
		float vein = abs(fract(crosswind * 0.56) - 0.5);
		float break_up = smoothstep(0.39, 0.72, noise(p * 0.74));
		line = (1.0 - smoothstep(0.002, 0.028, vein)) * break_up * 0.65;
		float ash = smoothstep(0.43, 0.62, ridge);
		float bank = smoothstep(0.53, 0.57, ridge);
		tone = 0.65 + drift * 0.44 + grain * 0.16 + bank * 0.08;
		color *= mix(vec3(0.88, 0.94, 1.08), vec3(1.16, 1.11, 1.04), ash);
		if (kind == 4) {
			// Worn bronze arcs leave gaps for Toll and Finger Lines.
			float r = length(p - court_center.xz);
			float mark = joint(min(abs(r - 6.8), abs(r - 3.4)), 0.03);
			color += base * vec3(0.62, 0.35, 0.1) * mark * break_up;
		}
	}
	color *= tone * (0.83 + 0.34 * noise(p * 13.0));
	color = mix(color, base * 0.34, line * 0.85);
	// Rain lies in the low places and the joints: darker, smooth, and holding the pale sky in broken streaks.
	float wet = smoothstep(0.5, 0.68, fbm(p * 0.6 + 41.0)) * step(0.6, normal_local.y);
	color *= 1.0 - 0.13 * wet;
	// Stretched along the screen's vertical, which is where a light on the far side would lie in the water.
	vec2 q = vec2(dot(p, vec2(0.707, -0.707)), dot(p, vec2(0.707, 0.707)));
	float streak = smoothstep(0.66, 0.86, noise(vec2(q.x * 3.4, q.y * 0.45))) * smoothstep(0.45, 0.75, noise(p * 1.9));
	EMISSION = sheen * (streak * 0.17 + 0.012) * wet * (1.0 - line);
	float near = (1.0 - smoothstep(0.5, 2.7, distance(p, hero_foot.xz))) * (1.0 - smoothstep(0.6, 2.0, abs(at.y - hero_foot.y)));
	near *= step(0.6, normal_local.y);
	// Stone lifts more than joint, so the paving keeps its drawing inside the light.
	color *= 1.0 + 0.5 * near;
	EMISSION += sheen * near * 0.007 * (1.0 - line);
	ALBEDO = color;
	ROUGHNESS = mix(mix(0.85, 0.42, wet), 1.0, line * (1.0 - wet));
	SPECULAR = mix(0.28, 0.5, wet);
}
