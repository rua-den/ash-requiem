shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
// Morthis: wind-blown ash over fractured slate. The vertex colour is the floor's tone and its alpha picks the pattern
// (kind / 8). Mid-dark and unsaturated, so red warnings and dark bodies both read on it. Object space = layout space.

uniform vec3 court_center = vec3(2.0, 0.0, -100.0);
uniform vec3 sheen : source_color = vec3(0.73, 0.78, 0.84);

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


// A stretched, jittered cell field makes angular plates of slate. Two closest
// centres define the cleavage line; the per-plate tone follows the nearest one.
vec2 fracture(vec2 p) {
	vec2 cell = floor(p);
	vec2 local = fract(p);
	vec2 closest = vec2(3.0);
	float first = 18.0;
	float second = 18.0;
	float value = 0.0;
	for (int z = -1; z <= 1; z++) {
		for (int x = -1; x <= 1; x++) {
			vec2 offset = vec2(float(x), float(z));
			vec3 seed = texelFetch(grain_map, ivec2(cell + offset) & ivec2(255), 0).rgb;
			vec2 point = offset + 0.18 + seed.rg * 0.64 - local;
			float distance_sq = dot(point, point);
			if (distance_sq < first) {
				second = first;
				first = distance_sq;
				closest = point;
				value = seed.b;
			} else {
				second = min(second, distance_sq);
			}
		}
	}
	return vec2((second - first) / (0.75 + length(closest)), value);
}

void vertex() {
	at = VERTEX;
	normal_local = NORMAL;
}

void fragment() {
	int kind = int(round(COLOR.a * 8.0));
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	vec2 p = at.xz;
	float drift = fbm(p * vec2(0.36, 0.24));
	float grain = noise(p * 7.5);
	float line = 0.0;
	float wet = 0.0;
	vec3 color = base;
	EMISSION = vec3(0.0);
	if (normal_local.y < 0.6) {
		vec2 s = slabs(vec2(at.x + at.z, at.y), vec2(1.1, 0.4));
		color *= 0.33 + 0.18 * s.y;
		line = joint(s.x, 0.012) * 0.65;
	} else {
		float crust = fbm(p * vec2(2.81, 1.43) + 31.9);
		vec2 warped = p + vec2(drift, noise(p * 0.64 + 38.0)) * 0.29 + vec2(crust, grain) * 0.085;
		vec2 bedding = fracture(vec2(dot(warped, vec2(0.64, 0.33)),
			dot(warped, vec2(-0.19, 0.41))));
		float filter_width = min(fwidth(bedding.x) * 0.65, 0.04);
		float relief = smoothstep(-filter_width, 0.026 + filter_width, bedding.x);
		float split = smoothstep(0.43, 0.69, drift * 0.61 + crust * 0.39 + 0.12 * bedding.y);
		line = (1.0 - relief) * split;
		float lip = (1.0 - smoothstep(0.024, 0.088 + filter_width, bedding.x)) * relief * split;
		float foliation = fbm(p * vec2(1.12, 2.72) + drift * 3.1);
		float layer = smoothstep(0.26, 0.63, crust * 0.61 + foliation * 0.39);
		float ash = smoothstep(0.39, 0.63, drift * 0.65 + foliation * 0.35);
		color *= (0.83 + 0.29 * ash + 0.13 * bedding.y + 0.17 * foliation - 0.20 * layer);
		color += base * lip * 0.16;
		wet = smoothstep(0.57, 0.81, bedding.y * 0.27 + drift * 0.57 + foliation * 0.21);
		color *= 1.0 - wet * 0.31;
		// Water picks up broken reflections along the slate's grain.
		vec2 q = vec2(dot(p, vec2(0.707, -0.707)), dot(p, vec2(0.707, 0.707)));
		float streak = smoothstep(0.63, 0.87, noise(q * vec2(4.6, 0.91))) * (0.36 + 0.64 * grain);
		EMISSION += sheen * (streak * 0.095 + 0.009) * wet * (1.0 - line);
		if (kind == 1) {
			float step_end = fract(at.z / 0.55);
			line = max(line * 0.47, (1.0 - smoothstep(0.025, 0.13, step_end)) * 0.89);
			color *= 0.93 + 0.16 * smoothstep(0.68, 0.93, step_end);
		} else if (kind == 4) {
			// Broken bronze traces of the bell court's radial inlay.
			vec2 ring = p - court_center.xz;
			float r = length(ring);
			float wheel = joint(min(abs(r - 6.8), abs(r - 3.4)), 0.023);
			float spoke = 1.0 - smoothstep(0.012, 0.048, abs(sin(atan(ring.y, ring.x) * 6.0)) * r);
			spoke *= smoothstep(2.9, 3.6, r) * (1.0 - smoothstep(6.8, 7.8, r));
			float mark = max(wheel, spoke * 0.65) * smoothstep(0.36, 0.72, foliation + 0.16 * grain);
			color += base * vec3(0.44, 0.25, 0.095) * mark;
		}
		float near = (1.0 - smoothstep(0.65, 3.25, distance(p, hero_foot.xz))) *
			(1.0 - smoothstep(0.6, 2.0, abs(at.y - hero_foot.y)));
		color *= 1.0 + 0.29 * near;
		EMISSION += sheen * near * 0.012 * (1.0 - line);
		float height = 0.009 * grain + 0.013 * crust + 0.007 * layer - 0.011 * line;
		vec3 u = cross(dFdy(VERTEX), NORMAL);
		vec3 v = cross(NORMAL, dFdx(VERTEX));
		float det = dot(dFdx(VERTEX), u);
		NORMAL = normalize(max(abs(det), 0.000001) * NORMAL - sign(det) *
			(dFdx(height) * u + dFdy(height) * v));
	}
	color *= 0.92 + 0.16 * grain;
	color = mix(color, base * 0.30, line * 0.77);
	ALBEDO = color;
	ROUGHNESS = mix(mix(0.85, 0.42, wet), 1.0, line * (1.0 - wet));
	SPECULAR = mix(0.28, 0.5, wet);
}
