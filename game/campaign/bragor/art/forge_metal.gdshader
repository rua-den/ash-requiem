shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain_map : filter_linear, repeat_enable;
uniform float metres = 1.0;
varying vec3 local_at;
varying vec3 face;
void vertex() { local_at = VERTEX; face = abs(NORMAL); }
void fragment() {
	vec2 p = local_at.xz;
	if (face.y < 0.55) { p = vec2(face.x > face.z ? local_at.z : local_at.x, local_at.y); }
	p *= metres;
	float patina = texture(grain_map, p * 0.009 + 0.59).r;
	float pits = texture(grain_map, p * 0.12 + 0.26).r;
	float striae = texture(grain_map, p * vec2(0.040,0.20) + 0.11).g;
	float tone = 0.68 + 0.32 * patina + 0.14 * pits;
	vec3 iron = pow(COLOR.rgb, vec3(1.95)) * tone;
	ALBEDO = mix(iron, iron * vec3(1.22,0.84,0.70), smoothstep(0.54,0.93,patina) * 0.48);
	ROUGHNESS = clamp(0.77 + (pits-0.5) * 0.24 + striae * 0.025, 0.55, 0.94);
	METALLIC = 0.19;
	SPECULAR = 0.30;
}
