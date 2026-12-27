shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform bool shelter_view=false;
uniform vec3 guard_world=vec3(0.0);
varying vec3 local;
varying vec3 stone_tint;
varying vec2 from_guard;
void vertex(){
	local=VERTEX;
	stone_tint=COLOR.rgb;
	from_guard=(VIEW_MATRIX*MODEL_MATRIX*vec4(VERTEX,1.0)).xy-(VIEW_MATRIX*vec4(guard_world,1.0)).xy;
}
void fragment(){
	float grit=sin(local.x*67.0+local.z*37.0)*sin(local.y*49.0-local.z*19.0);
	float fault=1.0-smoothstep(0.015,0.075,abs(sin(local.z*24.0+local.x*17.0+1.2*sin(local.y*39.0))-0.64));
	ALBEDO=pow(stone_tint,vec3(1.85))*(0.88+0.065*grit-0.13*fault);
	ROUGHNESS=0.88;SPECULAR=0.19;
	// Only after the genuine brace, make a small viewing slit over Kane's shoulder.
	// Undithered finger edges and the entire actual shadow retain the original shape, placement and timing.
	if(shelter_view){
		float reveal=1.0-smoothstep(0.66,1.0,length(from_guard/vec2(0.58,0.97)));
		float pattern=fract(dot(mod(floor(FRAGCOORD.xy),4.0),vec2(0.25,0.5625)));
		if(pattern<reveal*0.97)discard;
	}
}
