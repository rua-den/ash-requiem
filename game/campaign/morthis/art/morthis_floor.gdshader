shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
// The vertex color carries the stone tone, with the surface kind encoded as kind / 8 in alpha.
// All texture coordinates are in layout space so wear and stone bedding cross mesh boundaries.

uniform vec3 court_center = vec3(2.0, 0.0, -100.0);
uniform vec3 sheen : source_color = vec3(0.73, 0.78, 0.84);
uniform vec3 hero_foot = vec3(0.0, -100.0, 0.0);
uniform sampler2D grain_map : filter_linear, repeat_enable;

varying vec3 at;
varying vec3 normal_local;

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return textureLod(grain_map, (i + f + 0.5) / 256.0, 0.0).r;
}

float joint(float distance_m, float width) {
	return 1.0 - smoothstep(width, width + 0.03, distance_m);
}

float cleavage(vec2 p) {
	vec2 q = vec2(dot(p, vec2(0.88, 0.33)), dot(p, vec2(-0.39, 0.94)));
	q += (vec2(noise(p * 1.3), noise(p * 1.8 + 16.0)) - 0.5) * 0.31;
	return noise(q * vec2(0.77, 1.54)) + (noise(q * 5.4) - 0.5) * 0.15;
}

float slit(float field, float width) {
	float aa = clamp(fwidth(field) * 0.56, 0.005, 0.046);
	return 1.0 - smoothstep(width, width + aa, abs(field - 0.49));
}

// Fine grit collects at the rising side of a drift. The broader tails run with the wind.
vec2 wind_drift(vec2 q) {
	float wake = noise(q * vec2(0.35, 0.23) + 19.2);
	float ledge = noise(q * vec2(0.65, 0.39) + wake * 0.87);
	float front = ledge + noise(q * vec2(2.4, 0.47) + 12.4) * 0.19;
	float ash = smoothstep(0.46, 0.67, front) * smoothstep(0.18, 0.72, wake);
	float grains = noise(q * vec2(12.2, 4.3) + 7.0);
	float crest = smoothstep(0.51, 0.64, front) - smoothstep(0.65, 0.81, front);
	return vec2(ash, crest * (0.37 + 0.63 * grains) * smoothstep(0.32, 0.61, wake));
}

float court_inlay(vec2 p, float wear) {
	vec2 ring = p - court_center.xz;
	float r = length(ring);
	float angle = atan(ring.y, ring.x + 0.00001);
	float wheel = max(joint(abs(r - 9.3), 0.023), 0.67 * joint(abs(r - 4.7), 0.019));
	float outer_wire = 0.53 * joint(abs(r - 9.52), 0.006);
	float spoke = joint(abs(sin(angle * 7.0)) * r, 0.010);
	spoke *= smoothstep(1.3, 3.6, r) * (1.0 - smoothstep(8.8, 9.4, r));
	float hatch = joint(abs(sin(angle * 28.0)) * r, 0.023) * (1.0 - smoothstep(0.18, 0.46, abs(r - 9.28)));
	return max(max(wheel, outer_wire), max(spoke * 0.68, hatch * 0.70)) * wear;
}

void vertex() {
	at = VERTEX;
	normal_local = NORMAL;
}

void fragment() {
	int kind = int(round(COLOR.a * 8.0));
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	vec2 p = at.xz;
	float fine = noise(p * 10.3 + 37.4);
	float wet = 0.0;
	float line = 0.0;
	vec3 color = base;
	EMISSION = vec3(0.0);

	if (normal_local.y < 0.6) {
		// A tight sediment line on each chipped face, rather than courses of masonry.
		float face = p.x * 0.35 + p.y * 0.28;
		float foliation = noise(vec2(face * 2.1, at.y * 8.7 + noise(p * 2.1) * 0.31));
		color *= 0.45 + 0.40 * foliation;
	} else {
		vec2 wind = vec2(dot(p, vec2(0.91, 0.42)), dot(p, vec2(-0.42, 0.91)));
		vec2 drift = wind_drift(wind);
		float stone = cleavage(p);
		float split = slit(stone, kind == 5 ? 0.017 : 0.012);
		float erased = smoothstep(0.37, 0.70, noise(wind * vec2(1.23, 0.84) + 29.0));
		float fracture = split * erased;
		float splinters = slit(cleavage(vec2(-p.y, p.x) * 1.77 + 8.2), 0.009);
		splinters *= smoothstep(0.23, 0.50, stone) * (1.0 - smoothstep(0.55, 0.68, stone)) * erased;
		float lip = smoothstep(0.49, 0.54, stone) * (1.0 - smoothstep(0.55, 0.66, stone)) * erased;
		float sheet = noise((wind + vec2(stone * 0.43, 0.0)) * vec2(3.81, 1.13));
		float pits = smoothstep(0.73, 0.93, noise(p * 21.1));
		float scuff = noise(wind * vec2(7.1, 1.7) + 32.7);
		color *= 0.87 + 0.16 * sheet + 0.12 * scuff - 0.18 * pits;
		color += base * lip * 0.16;
		float ash = 0.15 * drift.x;
		line = fracture * 0.54 + splinters * 0.20;

		if (kind == 2) {
			// Ash streets: scattered outcrops with pale uneven banks between the exposed beds.
			ash = 0.92 * drift.x;
			color *= vec3(1.08, 1.10, 1.13) * (0.92 + 0.18 * smoothstep(0.32, 0.67, stone));
			line *= 0.56;
			color += base * drift.y * 0.21;
		} else if (kind == 5) {
			// Water from the well retreats into split and polished dock slate.
			wet = smoothstep(0.27, 0.67, stone * 0.53 + sheet * 0.19 + (1.0 - drift.x) * 0.28);
			color *= vec3(1.52, 1.40, 1.35) * (1.0 - 0.16 * wet);
			ash = drift.x * 0.32;
			line *= 1.16;
		} else if (kind == 7) {
			// Bedding is riven diagonally across the blocks as the road climbs the belfry.
			color *= vec3(1.0, 0.99, 0.96);
			float grade = wind.x * 1.13 + noise(wind * vec2(0.81, 0.37)) * 1.67;
			float layers = abs(sin(grade * 2.83 + noise(wind * vec2(2.5, 0.8)) * 0.72));
			float broken = 1.0 - smoothstep(0.03, 0.29 + min(fwidth(layers), 0.18), layers);
			line = max(line * 0.71, broken * erased * 0.28);
			color += base * lip * 0.18;
			ash = drift.x * 0.36;
		} else if (kind == 4) {
			// Only scattered clean flecks of the old bronze survive between the cracked stone.
			color *= vec3(1.12, 1.08, 1.10);
			float mark = court_inlay(p, smoothstep(0.25, 0.73, 0.4 * scuff + 0.3 * fine + 0.4 * sheet));
			color += vec3(0.119, 0.078, 0.038) * mark * (1.0 - line);
		} else if (kind == 6) {
			// A slanted pool of light under the hand monument, roughened by rain in the stone.
			vec2 ray = p - vec2(-5.2, -35.0);
			float fall = dot(ray, vec2(0.85, 0.53)) + 0.29 * sin(ray.y * 0.4);
			float beam = exp(-fall * fall * 0.43) * exp(-dot(ray, ray) * 0.014);
			wet = 0.72 * smoothstep(0.33, 0.69, sheet * 0.62 + 0.38 * drift.x);
			color *= vec3(0.66, 0.67, 0.72);
			color += base * vec3(0.63, 0.55, 0.43) * beam * (0.71 + scuff * 0.29);
			ash = drift.x * 0.14;
		} else if (kind == 1) {
			float t = fract(at.z / 0.55 + (noise(vec2(p.x * 2.7, p.y * 1.2)) - 0.5) * 0.22);
			line = max(line * 0.56, (1.0 - smoothstep(0.025, 0.13, t)) * 0.56);
			color *= 0.94 + 0.15 * smoothstep(0.68, 0.93, t);
		}

		vec3 dust = base * vec3(1.39, 1.34, 1.33) * (0.94 + scuff * 0.12 - pits * 0.10);
		color = mix(color, dust, ash);
		line *= 1.0 - 0.57 * ash;
		float glint = smoothstep(0.63, 0.86, noise(wind * vec2(10.7, 0.93) + 4.5)) * (0.30 + 0.70 * fine);
		EMISSION += sheen * glint * 0.045 * wet * (1.0 - line);

		// A small, soft patch under Kane makes the armor readable through the darker rooms.
		float near = (1.0 - smoothstep(0.65, 3.25, distance(p, hero_foot.xz))) *
			(1.0 - smoothstep(0.60, 2.0, abs(at.y - hero_foot.y)));
		color *= 1.0 + 0.29 * near;
		EMISSION += sheen * near * 0.012 * (1.0 - line);

		float height = 0.006 * fine + 0.010 * scuff + 0.008 * drift.y - 0.011 * line;
		vec3 u = cross(dFdy(VERTEX), NORMAL);
		vec3 v = cross(NORMAL, dFdx(VERTEX));
		float det = dot(dFdx(VERTEX), u);
		NORMAL = normalize(max(abs(det), 0.000001) * NORMAL - sign(det) *
			(dFdx(height) * u + dFdy(height) * v));
	}
	color = mix(color, base * 0.31, min(line, 0.88));
	ALBEDO = color * (0.94 + 0.12 * fine);
	ROUGHNESS = mix(mix(0.88, 0.42, wet), 1.0, line * (1.0 - wet));
	SPECULAR = mix(0.26, 0.49, wet);
}
