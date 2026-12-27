shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform bool mask_metal = false;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
	vec3 dye=pow(COLOR.rgb,vec3(1.87));
	if(mask_metal){
		ALBEDO=dye;ROUGHNESS=0.56;METALLIC=0.12;SPECULAR=0.27;
	}else{
		float thread=0.94+0.04*sin(p.y*63.0+sin(p.x*15.0))+0.02*sin(p.z*79.0);
		ALBEDO=mix(vec3(0.037,0.034,0.046),dye,0.81)*thread;ROUGHNESS=0.87;SPECULAR=0.20;
	}
}
