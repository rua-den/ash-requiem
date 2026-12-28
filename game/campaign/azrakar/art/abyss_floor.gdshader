shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D scree : repeat_enable,filter_linear;
varying vec3 p;
varying vec3 face;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;face=abs(NORMAL);}
void fragment(){
	vec2 q=p.xz;
	if(face.y<0.57){q=vec2(face.x>face.z?p.z:p.x,p.y);}
	float bed=texture(scree,q*vec2(0.10,0.065)).r;
	float shale=texture(scree,q*vec2(0.21,0.31)+0.608).r;
	float grain=texture(scree,q*0.83).r;
	float fault=sin(q.x*0.83+q.y*0.66+bed*2.2+shale*0.79);
	float crack=(1.0-smoothstep(0.015,0.115,abs(fault+0.27)))*smoothstep(0.24,0.70,shale);
	float wear=smoothstep(0.31,0.73,bed*0.86+shale*0.14);
	vec3 compact=mix(vec3(0.152,0.140,0.145),vec3(0.205,0.191,0.176),wear);
	float shoulder=smoothstep(6.40,7.99,abs(p.x)+0.58*(shale-0.5))*step(0.57,face.y);
	vec3 edge=mix(vec3(0.118,0.108,0.116),vec3(0.199,0.172,0.150),bed);
	ALBEDO=mix(compact,edge,shoulder)*(0.97+grain*0.06-crack*0.105);
	ROUGHNESS=0.91;
	SPECULAR=0.19;
}
