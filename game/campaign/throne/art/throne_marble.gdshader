shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform bool upright = false;
varying vec3 at;
varying vec3 face;
void vertex(){at=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;face=abs(NORMAL);}
void fragment(){
	vec2 p=at.xz;
	if(upright && face.y<0.55){p=vec2(face.x>face.z?at.z:at.x,at.y);}
	// Very broad cut stone and a few subdued pale veins; the eight individual movable seal grooves
	// must remain the most readable marks in the center. No fake gold channels or pretend ninth station.
	vec2 size=upright?vec2(2.8,1.35):vec2(3.4,5.9);
	vec2 g=p/size;
	g.y+=0.33*mod(floor(g.x),2.0);
	vec2 d=min(fract(g),1.0-fract(g))*size;
	float seam=smoothstep(0.008,0.037,min(d.x,d.y));
	float stratum=sin(p.x*0.79+p.y*0.49+0.63*sin(p.y*0.63)+0.32*sin(p.x*1.31));
	float seam_ash=1.0-smoothstep(0.022,0.085,abs(stratum+0.37));
	vec3 marble=mix(vec3(0.121,0.110,0.118),vec3(0.160,0.147,0.143),0.5+0.5*stratum);
	ALBEDO=(marble+vec3(0.010,0.008,0.006)*seam_ash)*mix(0.77,1.0,seam);
	ROUGHNESS=upright?0.86:0.70;SPECULAR=0.26;
}
