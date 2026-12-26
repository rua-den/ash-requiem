shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D grain : repeat_enable,filter_linear;
uniform bool imprint = false;
varying vec2 at;
varying vec2 own;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz; own = VERTEX.xz; }
// Shadowy reflection downscreen from the authored tower, broken by small horizontal wavelets.
// No screen reads, planar viewport or gameplay target mirrors.
float tower_reflection(vec2 p, vec2 foot, float height, float width) {
	float t = dot(p-foot,normalize(vec2(1.0,1.0)));
	float x = abs(dot(p-foot,normalize(vec2(-1.0,1.0))));
	float span = width*mix(1.0,0.12,smoothstep(height*0.61,height,t));
	return step(0.0,t) * (1.0-smoothstep(height*0.96,height,t)) * (1.0-smoothstep(span-0.10,span+0.1,x));
}
void fragment() {
	if (imprint) {
		// Rock shelves break this wet patch irregularly; no static combat ring or another active timing signal.
		float angle=atan(own.y,own.x);
		float radius=1.59 + 0.12*sin(3.0*angle+0.45) + 0.073*cos(5.0*angle) + 0.035*sin(11.0*angle);
		float dist=length(own);
		if(dist>radius){discard;}
		float skin=sin(own.y*18.0+2.7*own.x+1.37*sin(own.x*3.3)+TIME*0.44);
		float crimp=smoothstep(0.925,0.998,skin)*smoothstep(0.29,0.72,sin(own.x*5.9+own.y*2.0));
		float depth=1.0-smoothstep(radius-0.48,radius,dist);
		ALBEDO=mix(vec3(0.052,0.059,0.060),vec3(0.015,0.038,0.047),depth) + vec3(0.058,0.071,0.075)*crimp;
		ROUGHNESS=0.39; SPECULAR=0.29;
	} else {
	vec2 p = at;
	float strands = texture(grain,p*vec2(0.043,0.11)).r;
	float ripple = sin(p.x*2.6+p.y*7.0+sin(p.x*0.85+p.y*0.3)*1.5+TIME*0.56);
	vec2 bent = p + vec2(ripple*0.18,0.0);
	float reflection = max(tower_reflection(bent,vec2(-11.6,-19.8),6.0,1.27),
		max(tower_reflection(bent,vec2(-12.3,-36.0),7.5,1.12), tower_reflection(bent,vec2(0.9,-57.2),7.3,1.39)));
	float silver = smoothstep(0.90,0.989,ripple) * smoothstep(0.49,0.79,strands);
	vec3 dark = mix(vec3(0.012,0.024,0.033),vec3(0.048,0.076,0.096),strands);
	ALBEDO = mix(dark,dark*0.45,reflection*0.83) + vec3(0.055,0.068,0.073)*silver;
	ROUGHNESS = mix(0.46,0.29,silver);
	SPECULAR = 0.48;
	}
}
