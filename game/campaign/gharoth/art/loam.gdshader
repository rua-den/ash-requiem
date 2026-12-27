shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Quiet worn loam beneath the actors; broad earth variation and feathered old wagon ruts.
// Keep the original upright bank treatment; neither road nor bank implies a live root or hazard.
uniform sampler2D grain : filter_linear,repeat_enable;
uniform bool upright = false;
varying vec3 p;
varying vec3 fac;
void vertex(){ p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; fac=abs(NORMAL); }
void fragment(){
	vec2 q=p.xz;
	if (upright && fac.y<0.62) { q=vec2(fac.x>fac.z ? p.z:p.x,p.y*2.3); }
	float humus=texture(grain,q*vec2(0.09,0.064)).r;
	float grit=texture(grain,q*0.67+0.219).r;
	float leaf=texture(grain,q*vec2(0.42,1.37)+0.6).r;
	float shoulder=smoothstep(2.7,7.7,abs(p.x-0.56*sin(p.z*0.21)));
	float old_tracks=1.0-smoothstep(0.0,0.22,abs(abs(p.x+0.67+0.64*sin(p.z*0.075))-1.06));
	float patch=smoothstep(0.34,0.76,humus+0.12*shoulder);
	vec3 clay=mix(vec3(0.067,0.047,0.038),vec3(0.155,0.109,0.071),patch);
	float hummock=(grit-0.5)*0.22+(leaf-0.5)*0.10;
	if (upright) {
		ALBEDO=clay*(0.91+hummock+0.1*old_tracks)*(1.0-shoulder*0.21);
	} else {
		float broad=texture(grain,q*vec2(0.041,0.031)).r;
		float worn=smoothstep(0.26,0.80,broad+0.035*shoulder);
		vec3 road=mix(vec3(0.178,0.145,0.113),vec3(0.224,0.184,0.145),worn);
		float fine=(grit-0.5)*0.025+(leaf-0.5)*0.012;
		float soft_tracks=1.0-smoothstep(0.06,0.38,abs(abs(p.x+0.67+0.64*sin(p.z*0.075))-1.06));
		ALBEDO=road*(0.97+fine+0.04*soft_tracks)*(1.0-shoulder*0.10);
	}
	ROUGHNESS=0.91-0.08*old_tracks;
	SPECULAR=0.23;
}
