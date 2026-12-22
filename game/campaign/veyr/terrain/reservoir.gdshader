shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

varying vec2 position_xz;

void vertex() {
	position_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float riffle = sin(position_xz.x * 3.9 + position_xz.y * 2.6 - TIME * 0.78 +
		sin(position_xz.y * 0.7 - TIME * 0.37));
	float wave = sin(position_xz.x * -0.84 + position_xz.y * 1.5 + TIME * 0.69);
	float crest = smoothstep(0.7, 1.0, 0.71 * riffle + 0.29 * wave);
	ALBEDO = mix(vec3(0.025, 0.044, 0.052), vec3(0.07, 0.105, 0.105), crest);
	ROUGHNESS = 0.30;
	SPECULAR = 0.55;
}
