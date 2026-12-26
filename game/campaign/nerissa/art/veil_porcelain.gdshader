shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Real ceramic face stays ivory. Cheap, separate dark cloth makes its crack legible at the regular 720p camera.
uniform bool ceramic = false;
varying vec3 p;
void vertex(){ p=VERTEX; }
void fragment(){
	vec3 pigment=pow(COLOR.rgb,vec3(2.1));
	float fold=sin(p.y*63.0+sin(p.x*13.0)+p.z*11.0);
	if (ceramic){
		ALBEDO=pigment*0.80;
		ROUGHNESS=0.43; SPECULAR=0.28;
	} else {
		float hem=smoothstep(0.76,0.92,fold);
		ALBEDO=mix(vec3(0.040,0.047,0.059),pigment*mix(0.59,0.75,hem),0.81);
		ROUGHNESS=0.84; SPECULAR=0.16;
	}
}
