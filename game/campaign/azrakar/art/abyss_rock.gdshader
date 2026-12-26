shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
// Keeper-body basalt and worn pore in the pale heart. No invented target flash, HP signal or seventh limb.
uniform bool core = false;
varying vec3 p;
varying vec3 n;
void vertex(){p=VERTEX;n=NORMAL;}
void fragment(){
	if(core){
		vec2 q=p.xy*4.8+vec2(p.z*1.7,p.x*0.42);
		vec2 a=fract(q)-0.5;
		float fault=abs(max(abs(a.x)*0.79+0.10*sin(q.y*3.6),abs(a.y))-0.40);
		float fissure=1.0-smoothstep(0.012,0.048,fault);
		float glaze=0.81+0.12*sin(q.y*3.1+q.x)*sin(q.x*2.1);
		ALBEDO=mix(vec3(0.57,0.47,0.341)*glaze,vec3(0.275,0.207,0.153),fissure*0.70);
		EMISSION=vec3(0.096,0.064,0.037)*(1.0-fissure*0.60);ROUGHNESS=0.71;
	}else{
		float r=sin(p.x*7.1+p.z*5.3+sin(p.y*2.7+p.x)*1.66+p.y*8.7);
		float stria=1.0-smoothstep(0.01,0.19,abs(r+0.68));
		vec3 tone=pow(COLOR.rgb,vec3(1.94));
		ALBEDO=tone*(0.92+0.086*sin(p.z*29.0+p.x*17.0)*sin(p.y*18.0)-0.22*stria);
		ROUGHNESS=0.92;
	}
	SPECULAR=0.24;
}
