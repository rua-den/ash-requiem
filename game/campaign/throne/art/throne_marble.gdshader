
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform bool upright = false;
varying vec3 at;
varying vec3 face;

float mottled(vec2 cell) {
	return fract(sin(dot(cell, vec2(17.743, 61.913))) * 14537.26);
}

float wear(vec2 p) {
	vec2 tile = floor(p);
	vec2 weight = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(mottled(tile), mottled(tile + vec2(1.0, 0.0)), weight.x),
		mix(mottled(tile + vec2(0.0, 1.0)), mottled(tile + vec2(1.0, 1.0)), weight.x), weight.y);
}

float stroke(float p, float center, float width) {
	return 1.0 - smoothstep(width * 0.60, width, abs(p - center));
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face = abs(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec2 p = at.xz;
	if (upright && face.y < 0.55) {
		p = vec2(face.x > face.z ? at.z : at.x, at.y);
	}
	vec2 size = upright ? vec2(2.18, 0.59) : vec2(2.46, 1.86);
	vec2 g = p / size;
	g.y += 0.5 * mod(floor(g.x), 2.0);
	vec2 border = min(fract(g), 1.0 - fract(g)) * size;
	float seam = smoothstep(0.005, 0.036, min(border.x, border.y));
	float haze = wear(p * 0.37);
	float grit = mottled(floor(p * 31.0));
	float lamina = sin(p.x * 1.65 + p.y * 1.27 + 1.14 * sin(p.y * 0.73)
		+ 0.98 * wear(p * 0.69) + 0.69 * wear(p * 2.34));
	float veins = 1.0 - smoothstep(0.007, 0.15, abs(lamina - 0.08));
	veins *= smoothstep(0.26, 0.87, haze);
	float cloud = wear(p * 0.56) * 0.78 + wear(p * 2.28) * 0.22;
	vec3 umber = vec3(0.108, 0.094, 0.103);
	vec3 pewter = vec3(0.225, 0.208, 0.213);
	vec3 marble = mix(umber, pewter, cloud + 0.13 * mottled(floor(g)));
	marble += vec3(0.052, 0.038, 0.038) * veins;
	marble *= mix(0.59, 1.0, seam) * (0.89 + 0.12 * grit);
	float rough = 0.74 - 0.16 * haze;
	if (!upright) {
		// A worn geometric border belongs to the court masonry, outside the ward and the eight seals.
		float rail = abs(at.x);
		float outer = smoothstep(5.24, 5.33, rail) * (1.0 - smoothstep(7.51, 7.63, rail));
		float panel = smoothstep(5.54, 5.55, rail) * (1.0 - smoothstep(7.22, 7.24, rail));
		float segment = abs(fract((at.z + 0.25) / 2.25) - 0.5);
		float cross = abs(rail - 6.39) * 0.79 + segment * 1.6;
		float tesserae = stroke(cross, 0.49, 0.036) + stroke(cross, 0.62, 0.022);
		float brass = stroke(rail, 5.30, 0.037) + stroke(rail, 5.47, 0.024)
			+ stroke(rail, 7.34, 0.025) + stroke(rail, 7.51, 0.051);
		float wear_loss = smoothstep(0.17, 0.63, wear(p * 1.86));
		vec3 claret = mix(vec3(0.089, 0.054, 0.071), vec3(0.194, 0.116, 0.127), cloud);
		vec3 inlaid = mix(claret, marble * vec3(0.66, 0.71, 0.88), panel * 0.68);
		inlaid += vec3(0.089, 0.052, 0.021) * tesserae * panel * wear_loss;
		marble = mix(marble, inlaid, outer * 0.91);
		marble += vec3(0.174, 0.112, 0.063) * brass * (0.38 + 0.5 * wear_loss);
		float walk = 1.0 - smoothstep(0.5, 5.4, abs(rail - 0.2 * sin(at.z * 0.44)));
		marble *= mix(vec3(0.99, 1.04, 1.13), vec3(1.16, 1.08, 1.02), walk);
	} else {
		float coping = smoothstep(1.77, 1.93, at.y);
		float bronze = stroke(at.y, 0.19, 0.033) + stroke(at.y, 1.72, 0.021);
		marble = mix(marble * 0.77, marble * 1.41, coping);
		marble += vec3(0.103, 0.062, 0.033) * bronze;
		rough = 0.84;
	}
	ALBEDO = marble;
	ROUGHNESS = rough;
	SPECULAR = 0.22;
}
