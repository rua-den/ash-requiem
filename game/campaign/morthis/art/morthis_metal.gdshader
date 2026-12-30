shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;

uniform sampler2D grain_map : filter_linear, repeat_enable;
varying vec3 at;
varying vec3 normal_local;

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return textureLod(grain_map, (i + f + 0.5) / 256.0, 0.0).r;
}

void vertex() {
	at = VERTEX;
	normal_local = NORMAL;
}

void fragment() {
	vec3 color = pow(COLOR.rgb, vec3(2.2));
	vec3 face = abs(normal_local);
	vec2 metres = vec2(face.x > face.z ? at.z : at.x, at.y);
	float mottling = noise(metres * 5.2) * 0.76 + noise(metres * 19.0) * 0.24;
	float patina = smoothstep(0.31, 0.73, mottling) * (1.0 - COLOR.a);
	ALBEDO = mix(color, color * vec3(0.47, 0.72, 0.66), patina);
	METALLIC = 0.46 - 0.19 * patina;
	ROUGHNESS = 0.60 + 0.26 * patina;
	EMISSION = vec3(0.023, 0.017, 0.011) * (0.32 + 0.68 * COLOR.a);
}
