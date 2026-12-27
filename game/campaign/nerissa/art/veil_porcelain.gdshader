shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Ceramic stays ivory. Saturated shadow is retained, but the silver/mauve cloth has its own readable midtone.
uniform bool ceramic = false;
varying vec3 p;
void vertex(){ p=VERTEX; }
void fragment(){
	vec3 pigment=pow(COLOR.rgb,vec3(2.1));
	float fold=sin(p.y*38.0+sin(p.x*11.0)+p.z*9.0);
	if (ceramic){
		ALBEDO=pigment*0.80;
		ROUGHNESS=0.43; SPECULAR=0.28;
	} else {
		float thread=smoothstep(0.45,0.93,fold);
		ALBEDO=max(vec3(0.055,0.062,0.075),pigment*mix(0.78,0.98,thread));
		ROUGHNESS=0.84; SPECULAR=0.16;
	}
}
