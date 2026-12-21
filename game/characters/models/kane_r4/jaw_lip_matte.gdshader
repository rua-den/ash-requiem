shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D face_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D face_emission : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D lip_weight_map : filter_linear, repeat_disable;
uniform vec4 face_tint : source_color = vec4(1.0);
uniform vec4 emission_tint : source_color = vec4(0.3886,0.3886,0.3886,1.0);

void fragment(){
	vec2 influence=texture(lip_weight_map, UV).rg;
	float lip_alpha = max(influence.r, influence.g * .88);
	if (lip_alpha < .0039) { discard; }
	vec3 src = texture(face_albedo, UV).rgb * face_tint.rgb;
	vec3 src_emission = texture(face_emission, UV).rgb * emission_tint.rgb;
	float v = dot(src, vec3(0.2126, 0.7152, 0.0722));
	float warm = smoothstep(0.050,0.155,v);
	vec3 rose = v * vec3(1.31, 1.00, .84) + vec3(.110,.069,.054);
	vec3 replacement = mix(src * 1.20, rose, .78);
	float crease = pow(influence.g,4.0) * smoothstep(.10,.35,v);
	float soft_fill = influence.r * (1.0 - .30 * pow(influence.g,3.0));
	ALBEDO = mix(src, replacement, influence.r *.83) * (1.0 - crease *.16);
	EMISSION = src_emission*(1.0 - .40*crease) + vec3(.177,.087,.068) * soft_fill * (1.0 - .35*warm);
	METALLIC = 0.0;
	ROUGHNESS = mix(.59,.83, max(influence.r, influence.g));
	SPECULAR = mix(.5,.19, max(influence.r, influence.g));
	ALPHA = lip_alpha;
}
