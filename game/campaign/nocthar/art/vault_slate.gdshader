shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D grit : repeat_enable,filter_linear;
uniform bool wall = false;
varying vec3 pos;
varying vec3 face;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	face=abs(NORMAL);
}
void fragment(){
	vec2 q=pos.xz;
	if(wall && face.y<0.55){q=vec2(face.x>face.z?pos.z:pos.x,pos.y*1.38);}
	float fleck=texture(grit,q*0.10).r;
	float grain=texture(grit,q*vec2(0.44,0.31)+0.21).r;
	vec2 grid=q/vec2(2.18,1.16);
	grid.x+=0.50*mod(floor(grid.y),2.0);
	vec2 block_id=floor(grid);
	vec2 edges=min(fract(grid),1.0-fract(grid))*vec2(2.18,1.16);
	float edge=min(edges.x,edges.y);
	float body=smoothstep(0.011,0.059,edge);
	float bevel=1.0-smoothstep(0.036,0.088,edge);
	float stone=texture(grit,(block_id+0.5)/51.0).r;
	float bloom=texture(grit,q*vec2(0.092,0.198)+vec2(0.29*fleck,0.31*grain)).r;
	float ash=clamp((0.58*fleck+0.42*stone-0.26)*1.75,0.0,1.0);
	vec3 slate=mix(vec3(0.073,0.067,0.080),vec3(0.181,0.158,0.145),ash);
	slate=mix(slate,vec3(0.155,0.162,0.173),0.12+0.13*bloom);
	vec3 color=slate*(0.84+0.20*grain)*mix(0.59,1.0,body);
	color+=vec3(0.018,0.016,0.014)*bevel*body;
	if(!wall){
		// Heels and tell lanes are within x ±5. The side gutter is architectural:
		// two continuous chisel-cut edges by the wall, never a mark under a body.
		float u=abs(pos.x);
		float gutter=smoothstep(6.63,6.69,u)*(1.0-smoothstep(7.38,7.42,u));
		float scribe=1.0-smoothstep(0.018,0.048,min(abs(u-6.665),abs(u-7.395)));
		float seam=min(fract(q.y*1.4),1.0-fract(q.y*1.4));
		float plates=smoothstep(0.035,0.11,seam);
		vec3 side=mix(vec3(0.076,0.087,0.086),vec3(0.122,0.131,0.120),fleck)*mix(0.65,1.0,plates);
		color=mix(color,side,gutter*0.9);
		color=mix(color,vec3(0.195,0.161,0.119)*(0.65+0.25*grain),scribe*0.64);
	} else {
		color*=vec3(0.83,0.84,0.88);
	}
	ALBEDO=color;
	ROUGHNESS=clamp(0.77+0.12*(1.0-grain)+0.06*(1.0-body),0.72,1.0);
	SPECULAR=0.26;
}
