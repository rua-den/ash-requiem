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

float luminance(vec3 color) {
	return dot(color, vec3(0.2126, 0.7152, 0.0722));
}

float joint(float distance_m, float width) {
	return 1.0 - smoothstep(width, width + 0.03, distance_m);
}

float court_inlay(vec2 p, float wear) {
	vec2 ring = p - court_center.xz;
	float r = length(ring);
	float angle = atan(ring.y, ring.x + 0.00001);
	float wheel = max(joint(abs(r - 9.3), 0.019), 0.58 * joint(abs(r - 4.7), 0.013));
	float outer_wire = 0.53 * joint(abs(r - 9.52), 0.006);
	float spoke = joint(abs(sin(angle * 7.0)) * r, 0.016);
	spoke *= smoothstep(1.3, 3.6, r) * (1.0 - smoothstep(8.8, 9.4, r));
	float hatch = joint(abs(sin(angle * 28.0)) * r, 0.014) * (1.0 - smoothstep(0.13, 0.42, abs(r - 9.28)));
	float dotwork = joint(length(vec2(abs(sin(angle * 14.0)) * r, r - 6.4)), 0.040);
	float erosion = smoothstep(0.27, 0.61, noise(p * 1.7) * 0.65 + noise(p * 7.2) * 0.35);
	return max(max(wheel, outer_wire), max(spoke * 0.69, max(hatch * 0.73, dotwork * 0.71))) * (0.25 + 0.75 * erosion) * wear;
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
	float sand = 0.0;
	EMISSION = vec3(0.0);

	if (normal_local.y < 0.6) {
		// The exposed deck sides keep their narrow sediment bedding.
		float face = p.x * 0.35 + p.y * 0.28;
		float foliation = noise(vec2(face * 2.1, at.y * 8.7 + noise(p * 2.1) * 0.31));
		color *= 0.45 + 0.40 * foliation;
	} else {
		vec2 strata = vec2(dot(p, vec2(0.93, -0.15)), dot(p, vec2(0.12, 1.03)));
		float relief_height = 0.005;
		float stain_amount = 0.67;
		bool drifted = kind == 2 || kind == 6 || kind == 7;
		vec3 detail = ground_detail(strata / (drifted ? 1.68 : 3.8), vec2(1.0, 2.0), vec3(0.343, 0.341, 0.340));

		if (drifted) {
			// The pale deposits follow the prevailing wind. Fine grit breaks their
			// edges into teeth, leaving faces of the slate visible through the ash.
			vec2 drift = vec2(dot(p, vec2(0.41, 0.70)), dot(p, vec2(-1.13, 0.64)));
			float bed = noise(drift * vec2(0.75, 1.28));
			float tongues = noise(drift * vec2(2.4, 5.6) + vec2(16.0, 5.0));
			float grit = noise(drift * vec2(9.4, 17.0) + 31.0);
			float drift_load = bed * 0.53 + tongues * 0.32 + grit * 0.15;
			sand = smoothstep(0.36, 0.57, drift_load + (kind == 7 ? 0.0 : 0.052));
			vec3 powder = ground_detail(strata / 1.85, vec2(0.0, 2.0), vec3(0.442, 0.414, 0.399));
			detail = mix(detail, vec3(luminance(powder)) * (0.87 + 0.26 * grit), sand);
			float deposit = mix(0.97, 1.08, sand);
			if (kind == 2) {
				color *= vec3(1.21, 1.19, 1.22);
			} else if (kind == 6) {
				// A slanted pool of light under the hand monument.
				vec2 ray = p - vec2(-5.2, -35.0);
				float fall = dot(ray, vec2(0.85, 0.53)) + 0.29 * sin(ray.y * 0.4);
				float beam = exp(-fall * fall * 0.43) * exp(-dot(ray, ray) * 0.014);
				wet = (1.0 - smoothstep(0.72, 1.12, luminance(detail))) * (1.0 - sand) * 0.45;
				color *= vec3(0.72, 0.71, 0.74);
				color += base * vec3(0.20, 0.18, 0.15) * beam;
			} else {
				color *= vec3(1.023, 1.00, 0.966);
				deposit = mix(1.0, deposit, 0.65);
			}
			color *= deposit;
			stain_amount = mix(0.39, 0.43, sand);
			relief_height = mix(0.00135, 0.00093, sand);
		} else if (kind == 5) {
			// Damp slate softens into silt, with darkened recesses rather than
			// bright mineral seams. The smaller chips stay legible in the damp.
			vec3 wet_slate = ground_detail(strata / 2.70, vec2(1.0, 0.0), vec3(0.188, 0.201, 0.209));
			float seep = noise(p * 0.66 + 19.2);
			float puddled = smoothstep(0.36, 0.77, seep * 0.74 + (1.25 - luminance(wet_slate)) * 0.26);
			detail = mix(detail, clamp(wet_slate, vec3(0.58), vec3(1.20)), 0.64);
			wet = puddled;
			color *= vec3(1.48, 1.39, 1.30) * (1.0 - 0.15 * wet);
			stain_amount = 0.33;
			relief_height = 0.0014;
		} else if (kind == 4) {
			// Slate polished by foot traffic still carries the eroded bronze.
			color *= vec3(1.10, 1.13, 1.14);
			stain_amount = 0.36;
			relief_height = 0.0019;
			mark = court_inlay(p, smoothstep(0.44, 1.18, luminance(detail)));
		} else if (kind == 1) {
			float t = fract(at.z / 0.55 + (noise(vec2(p.x * 2.7, p.y * 1.2)) - 0.5) * 0.22);
			stair = (1.0 - smoothstep(0.025, 0.13, t)) * 0.42;
			color *= 0.94 + 0.15 * smoothstep(0.68, 0.93, t);
		}

		relief = luminance(detail);
		vec3 pigment = mix(vec3(relief), detail, kind == 5 ? 0.22 : 0.42);
		color *= mix(vec3(1.0), pigment, stain_amount);
		color += vec3(0.186, 0.122, 0.061) * mark;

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
	ROUGHNESS = mix(0.94 - 0.13 * polished * (1.0 - sand), 0.62, wet);
	SPECULAR = mix(0.18, 0.30, wet);
}
