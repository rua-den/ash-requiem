shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
varying vec3 built;
varying vec3 side;
void vertex(){
	built=VERTEX;side=NORMAL;
}
float brick_hash(vec2 xy){
	return fract(sin(dot(xy,vec2(13.91,27.77)))*9743.317);
}
void fragment(){
	vec2 uv=abs(side.z)>abs(side.x)?built.xy:built.zy;
	bool roof=abs(side.y)>0.30;
	if(roof){uv=vec2(built.x,built.z);}
	vec2 scale=roof?vec2(0.24,0.17):vec2(0.40,0.235);
	vec2 tiles=uv/scale;
	tiles.x+=0.48*mod(floor(tiles.y),2.0);
	vec2 edge=min(fract(tiles),1.0-fract(tiles))*scale;
	float grout=smoothstep(0.003,0.015,min(edge.x,edge.y));
	float block=brick_hash(floor(tiles));
	float lift=0.81+0.18*block;
	// This is a relief viewed from several metres, not flat UI. Wide colour groups
	// and subordinate mortar hold up at the normal camera; no new light sources.
	ALBEDO=pow(max(COLOR.rgb,vec3(0.001)),vec3(2.2))*lift*mix(0.62,1.0,grout);
	ROUGHNESS=roof?0.68:0.90;
	SPECULAR=roof?0.27:0.13;
}
