shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
// Keeper-body basalt and worn pore in the pale heart. No invented target flash, HP signal or seventh limb.
uniform bool core = false;
uniform bool terrain = false;
uniform bool mist_basin = false;
uniform sampler2D scree : repeat_enable, filter_linear;
varying vec3 p;
varying vec3 world;
void vertex(){p=VERTEX;world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
	if(mist_basin){
		vec2 drift=vec2(world.x+world.z*0.54,world.z-world.x*0.37);
		float smoke=texture(scree,drift*vec2(0.016,0.038)).r;
		float whorl=texture(scree,drift*vec2(0.032,0.055)+smoke*0.19).r;
		float wisps=smoothstep(0.18,0.78,0.64*smoke+0.36*whorl);
		ALBEDO=vec3(0.0);
		EMISSION=mix(vec3(0.112,0.104,0.153),vec3(0.242,0.224,0.288),wisps);
		ROUGHNESS=1.0;
	}else if(terrain){
		float grain=texture(scree,vec2(world.x+world.z*0.48,world.y+world.z*0.19)*0.48).r;
		float plate=sin(world.y*7.30+world.x*0.79-world.z*0.47+grain*1.3);
		float vein=1.0-smoothstep(0.02,0.30,abs(plate+0.71));
		vec3 stone=pow(COLOR.rgb,vec3(1.68));
		float haze=smoothstep(0.5,13.0,-world.y);
		ALBEDO=mix(stone*(0.79+grain*0.19-0.14*vein),vec3(0.116,0.103,0.154),haze*0.67);
		EMISSION=vec3(0.058,0.051,0.081)*haze;
		ROUGHNESS=0.94;
	}else if(core){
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
