shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D scree : repeat_enable,filter_linear;
varying vec3 p;
varying vec3 face;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;face=abs(NORMAL);}
void fragment(){
	vec2 q=p.xz;
	if(face.y<0.57){q=vec2(face.x>face.z?p.z:p.x,p.y);}
	float a=texture(scree,q*0.082).r;
	float b=texture(scree,q*vec2(0.079,0.28)).r;
	float grain=texture(scree,q*0.69).r;
	float strata=sin(q.x*1.35+q.y*0.61+a*5.27+b*0.91);
	float split=1.0-smoothstep(0.01,0.16,abs(strata+0.66));
	vec3 foot=mix(vec3(0.088,0.072,0.072),vec3(0.179,0.139,0.119),a*0.63+b*0.37);
	ALBEDO=foot*(0.91+grain*0.11-split*0.185);
	ROUGHNESS=0.93;SPECULAR=0.20;
}
