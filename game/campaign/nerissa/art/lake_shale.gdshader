shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D grain : repeat_enable,filter_linear;
uniform bool dry_stone = false;
varying vec3 at;
void vertex() { at=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment() {
	vec2 p=at.xz;
	float a=texture(grain,p*vec2(0.065,0.051)).r;
	float b=texture(grain,p*vec2(0.18,0.048)+0.32).r;
	float c=texture(grain,p*0.68).r;
	float beds=sin(p.x*1.49+p.y*0.42+a*5.1+0.85*b);
	float rift=1.0-smoothstep(0.011,0.15,abs(beds+0.72));
	float bank=abs(p.x+0.37*sin(p.y*0.22))-5.61+0.91*sin(p.y*0.23+p.x*0.13)+0.83*(a-0.48);
	float wet=smoothstep(-0.42,0.60,bank);
	if(dry_stone){wet=0.0;}
	vec3 shale=mix(vec3(0.073,0.077,0.085),vec3(0.146,0.151,0.149),a*0.63+b*0.37);
	if(dry_stone){shale*=vec3(1.04,1.045,1.0);}
	shale*=0.92+c*0.14-rift*0.27;
	float rip=sin(2.25*p.x+8.2*p.y+sin(p.x*0.52)+TIME*0.48+a*2.7);
	vec3 lake=mix(vec3(0.014,0.024,0.033),vec3(0.038,0.061,0.073),b);
	lake+=smoothstep(0.88,0.99,rip)*smoothstep(0.42,0.79,a)*vec3(0.066,0.082,0.089);
	float strand=(1.0-smoothstep(0.035,0.15,abs(bank-0.12)))*(0.2+0.8*b);
	ALBEDO=mix(shale,lake,wet)+vec3(0.034,0.043,0.044)*strand;
	ROUGHNESS=mix(0.89,0.43,wet);
	METALLIC=0.04; SPECULAR=0.30;
}
