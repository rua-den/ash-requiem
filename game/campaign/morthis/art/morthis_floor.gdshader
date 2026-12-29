shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
// The vertex color carries the stone tone, with the surface kind encoded as kind / 8 in alpha.
// All texture coordinates are in layout space so wear and stone bedding cross mesh boundaries.

#include "res://game/campaign/surfaces/ground_detail.gdshaderinc"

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
	vec3 color = base;
	float wet = 0.0;
	float stair = 0.0;
	float relief = 1.0;
	float mark = 0.0;
	EMISSION = vec3(0.0);

	if (normal_local.y < 0.6) {
		// The exposed deck sides keep their narrow sediment bedding.
		float face = p.x * 0.35 + p.y * 0.28;
		float foliation = noise(vec2(face * 2.1, at.y * 8.7 + noise(p * 2.1) * 0.31));
		color *= 0.45 + 0.40 * foliation;
	} else {
		vec2 tile = vec2(1.0, 2.0);
		vec3 mean_rgb = vec3(0.343, 0.341, 0.340);
		if (kind == 2 || kind == 6) {
			tile = vec2(0.0, 2.0);
			mean_rgb = vec3(0.442, 0.414, 0.399);
		} else if (kind == 5) {
			tile = vec2(1.0, 0.0);
			mean_rgb = vec3(0.188, 0.201, 0.209);
		}
		vec3 detail = ground_detail(p / (kind == 2 || kind == 6 ? 3.65 : 3.1), tile, mean_rgb);
		relief = dot(detail, vec3(0.2126, 0.7152, 0.0722));
		float stain_amount = 0.67;
		float relief_height = 0.008;

		if (kind == 2) {
			// Pale ash settles in drifts along the streets.
			color *= vec3(1.08, 1.10, 1.13);
		} else if (kind == 5) {
			// Damp recesses carry water away from the well.
			float seep = noise(p * 0.54 + 19.2);
			wet = smoothstep(0.31, 0.83, seep * 0.57 + (1.35 - relief) * 0.46);
			color *= vec3(1.15, 1.12, 1.09) * (1.0 - 0.18 * wet);
			stain_amount = 0.47;
			relief_height = 0.0035;
		} else if (kind == 7) {
			color *= vec3(1.03, 1.01, 0.99);
			stain_amount = 0.51;
			relief_height = 0.0045;
		} else if (kind == 4) {
			// The worn bell court still carries traces of the bronze inlay.
			color *= vec3(1.10, 1.09, 1.12);
			stain_amount = 0.46;
			relief_height = 0.004;
			mark = court_inlay(p, smoothstep(0.50, 1.20, relief));
		} else if (kind == 6) {
			// A slanted pool of light under the hand monument.
			vec2 ray = p - vec2(-5.2, -35.0);
			float fall = dot(ray, vec2(0.85, 0.53)) + 0.29 * sin(ray.y * 0.4);
			float beam = exp(-fall * fall * 0.43) * exp(-dot(ray, ray) * 0.014);
			wet = (1.0 - smoothstep(0.72, 1.12, relief)) * 0.45;
			color *= vec3(0.72, 0.73, 0.78);
			color += base * vec3(0.44, 0.39, 0.32) * beam;
		} else if (kind == 1) {
			float t = fract(at.z / 0.55 + (noise(vec2(p.x * 2.7, p.y * 1.2)) - 0.5) * 0.22);
			stair = (1.0 - smoothstep(0.025, 0.13, t)) * 0.42;
			color *= 0.94 + 0.15 * smoothstep(0.68, 0.93, t);
		}

		vec3 pigment = mix(vec3(relief), detail, kind == 5 ? 0.22 : 0.42);
		color *= mix(vec3(1.0), pigment, stain_amount);
		color += vec3(0.119, 0.078, 0.038) * mark;

		// A small, soft patch under Kane makes the armor readable in the darker rooms.
		float near = (1.0 - smoothstep(0.65, 3.25, distance(p, hero_foot.xz))) *
			(1.0 - smoothstep(0.60, 2.0, abs(at.y - hero_foot.y)));
		color *= 1.0 + 0.22 * near;
		EMISSION = sheen * near * 0.012;

		float height = relief_height * (relief - 1.0) - 0.009 * stair;
		vec3 u = cross(dFdy(VERTEX), NORMAL);
		vec3 v = cross(NORMAL, dFdx(VERTEX));
		float det = dot(dFdx(VERTEX), u);
		NORMAL = normalize(max(abs(det), 0.000001) * NORMAL - sign(det) *
			(dFdx(height) * u + dFdy(height) * v));
	}
	ALBEDO = mix(color, base * 0.31, stair);
	float polished = smoothstep(0.76, 1.26, relief);
	ROUGHNESS = mix(0.94 - 0.13 * polished, 0.62, wet);
	SPECULAR = mix(0.18, 0.30, wet);
}
