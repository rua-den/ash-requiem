shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D grit : repeat_enable,filter_linear;
uniform vec2 shutter_anchors[5];
uniform int shutter_count;
uniform float shutter_gain;
varying vec3 pos;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment(){
	vec2 q=pos.xz;
	float fleck=texture(grit,q*0.10).r;
	float grain=texture(grit,q*vec2(0.44,0.31)+0.21).r;
	vec2 grid=q/vec2(2.32,1.27);
	grid.x+=0.50*mod(floor(grid.y),2.0);
	vec2 block_id=floor(grid);
	vec2 edges=min(fract(grid),1.0-fract(grid))*vec2(2.32,1.27);
	float edge=min(edges.x,edges.y);
	float body=smoothstep(0.009,0.046,edge);
	float bevel=1.0-smoothstep(0.026,0.072,edge);
	float stone=texture(grit,(block_id+0.5)/51.0).r;
	float bloom=texture(grit,q*vec2(0.092,0.198)+vec2(0.29*fleck,0.31*grain)).r;
	float ash=clamp((0.58*fleck+0.42*stone-0.26)*1.75,0.0,1.0);
	vec3 slate=mix(vec3(0.099,0.090,0.104),vec3(0.180,0.164,0.162),ash);
	slate=mix(slate,vec3(0.158,0.154,0.170),0.17+0.12*bloom);
	vec3 color=slate*(0.94+0.10*grain)*mix(0.63,1.0,body);
	color+=vec3(0.023,0.018,0.016)*bevel*body;
	// The damp plinth and cut tile fillets stay outside the heel and tell lanes.
	float u=abs(pos.x);
	float gutter=smoothstep(6.63,6.69,u);
	float scribe=1.0-smoothstep(0.016,0.046,min(abs(u-6.665),abs(u-7.635)));
	float seam=min(fract(q.y*0.47),1.0-fract(q.y*0.47));
	float plates=smoothstep(0.017,0.041,seam);
	vec3 side=mix(vec3(0.086,0.083,0.099),vec3(0.132,0.145,0.146),fleck)*mix(0.53,1.0,plates);
	color=mix(color,side,gutter);
	color=mix(color,vec3(0.233,0.189,0.154)*(0.67+0.21*grain),scribe*plates*0.67);
	float pool=0.0;
	for (int i=0; i<shutter_count; i++) {
		float reach=distance(q,shutter_anchors[i]);
		pool=max(pool,1.0-smoothstep(0.22,4.65,reach));
	}
	ALBEDO=color;
	EMISSION=vec3(0.078,0.044,0.022)*pool*shutter_gain*mix(0.49,1.0,body);
	ROUGHNESS=clamp(0.77+0.12*(1.0-grain)+0.06*(1.0-body),0.72,1.0);
	SPECULAR=0.26;
}
