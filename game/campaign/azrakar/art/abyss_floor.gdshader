shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D scree : repeat_enable,filter_linear;
varying vec3 p;
varying vec3 face;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;face=abs(NORMAL);}
void fragment(){
	vec2 q=p.xz;
	if(face.y<0.57){q=vec2(face.x>face.z?p.z:p.x,p.y);}
	vec2 beds=vec2(q.x-0.39*q.y,q.y+0.23*q.x);
	float mineral=texture(scree,beds*vec2(0.0047,0.0068)+0.17).r;
	float fracture=texture(scree,beds*vec2(0.021,0.029)+0.61).r;
	float grain=texture(scree,q*0.37).r;
	float fault=sin(q.x*0.49+q.y*0.29+mineral*1.72+fracture*0.29);
	float split=1.0-smoothstep(0.015,0.083,abs(fault+0.19));
	float crack=split*smoothstep(0.35,0.66,fracture);
	float wash=smoothstep(0.24,0.80,mineral);
	vec3 compact=mix(vec3(0.212,0.219,0.246),vec3(0.248,0.261,0.279),wash);
	float shoulder=smoothstep(6.68,8.00,abs(p.x)+0.24*(fracture-0.5))*step(0.57,face.y);
	vec3 edge=mix(vec3(0.147,0.148,0.170),vec3(0.187,0.184,0.189),mineral);
	ALBEDO=mix(compact,edge,shoulder)*(0.97+grain*0.052+(fracture-0.5)*0.058-crack*0.12);
	ROUGHNESS=0.91;
	SPECULAR=0.19;
}
