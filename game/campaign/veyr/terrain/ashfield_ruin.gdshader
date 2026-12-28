
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;

varying vec3 position_world;

float hash_cell(vec3 cell) {
	return fract(sin(dot(cell, vec3(53.193, 74.117, 127.111))) * 3129.238);
}

void vertex() {
	position_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 p = position_world;
	float grit = hash_cell(floor(p * 32.0));
	float streaks = hash_cell(floor(p * vec3(12.0, 1.4, 12.0)));
	float soot = 0.5 + 0.25 * sin(p.x * 0.7 + sin(p.z * 0.3)) + 0.2 * sin(p.z * 0.77 + p.y * 0.9);
	float stone = mix(0.62, 1.0, smoothstep(0.04, 0.91, soot));
	float residue = smoothstep(6.5, 14.0, abs(p.x));
	vec3 surface = pow(COLOR.rgb, vec3(1.49)) * mix(0.83, stone, residue);
		float char_band = smoothstep(0.41, 0.79, 0.5 + sin(p.z * 1.51 + p.y * 0.77
		+ sin(p.x * 0.9) + sin(p.y * 1.27)) * 0.24 + 0.19 * streaks);
	surface *= 0.89 + 0.10 * grit + 0.12 * streaks - 0.38 * char_band * residue;
	float depth = smoothstep(11.0, 26.0, abs(p.x));
	ALBEDO = mix(surface, surface * vec3(0.62, 0.84, 1.06), depth * 0.73);
	ROUGHNESS = 0.88;
	SPECULAR = 0.16;
}
