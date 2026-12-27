shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform float feed = 0.0;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
	float grooves = sin(p.z*15.0 + sin(p.x*2.6 + p.y*5.8)*2.7 + p.x*5.0);
	float fine = sin(p.x*43.0 + p.y*31.0 + p.z*86.0);
	vec3 pigment = pow(COLOR.rgb,vec3(2.14));
	pigment*=0.90+0.11*smoothstep(-0.8,0.29,grooves)+0.04*fine;
	float channel = smoothstep(-0.28,0.36,grooves)*feed;
	ALBEDO = mix(pigment,pigment*vec3(1.37,0.88,0.59),channel*0.79);
	EMISSION=vec3(0.25,0.095,0.025)*channel;
	ROUGHNESS=0.89; SPECULAR=0.23;
}
