shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform bool shelter_view=false;
uniform vec3 guard_world=vec3(0.0);
uniform vec3 ward_world=vec3(0.0);
varying vec3 local;
varying vec3 stone_tint;
varying vec2 from_guard;
varying vec2 from_ward;
void vertex(){
	local=VERTEX;
	stone_tint=COLOR.rgb;
	vec2 point=(VIEW_MATRIX*MODEL_MATRIX*vec4(VERTEX,1.0)).xy;
	from_guard=point-(VIEW_MATRIX*vec4(guard_world,1.0)).xy;
	from_ward=point-(VIEW_MATRIX*vec4(ward_world,1.0)).xy;
}
void fragment(){
	float grit=sin(local.x*67.0+local.z*37.0)*sin(local.y*49.0-local.z*19.0);
	float fault=1.0-smoothstep(0.015,0.075,abs(sin(local.z*24.0+local.x*17.0+1.2*sin(local.y*39.0))-0.64));
	ALBEDO=pow(stone_tint,vec3(1.85))*(0.88+0.065*grit-0.13*fault);
	ROUGHNESS=0.88;SPECULAR=0.19;
	// The genuine brace lets us see Kane and the soldier under the near face.
	// The intact outer stone and floor shadow keep the load visible.
	if(shelter_view){
		float near_guard=length(from_guard/vec2(0.67,0.99));
		float near_ward=length(from_ward/vec2(0.47,0.76));
		float reveal=1.0-smoothstep(0.66,1.0,min(near_guard,near_ward));
		float pattern=fract(dot(mod(floor(FRAGCOORD.xy),4.0),vec2(0.25,0.5625)));
		if(pattern<reveal*0.97)discard;
	}
}
