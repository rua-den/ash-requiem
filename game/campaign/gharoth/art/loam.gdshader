shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Compacted loam and wheel marks stay matte so the feeding roots and gates carry the bright cues.
uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
uniform bool upright = false;
uniform bool shale_shelf = false;
uniform vec2 first_cart;
uniform vec3 food_cart;
varying vec3 p;
varying vec3 fac;
varying float rock_tone;
void vertex(){ p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; fac=abs(NORMAL); rock_tone=COLOR.r; }

float cart_ruts(float cross_track, float erosion) {
	float furrow = abs(abs(cross_track) - 0.91);
	return 1.0 - smoothstep(0.07, 0.27 + erosion * 0.14, furrow);
}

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
	if (shale_shelf) {
		float fracture = texture(grain, vec2(p.z * 0.075, p.x * 0.043 + p.y * 0.25)).r;
		float strata = texture(grain, vec2(p.z * 0.047, p.y * 0.26 + p.x * 0.035)).r;
		float band = smoothstep(0.25, 0.79, 0.48 * fracture + 0.30 * strata + 0.22 * rock_tone);
		float scarp = 1.0 - smoothstep(0.48, 0.88, fac.y);
		ALBEDO = mix(vec3(0.090, 0.094, 0.095), vec3(0.218, 0.220, 0.209), band);
		ALBEDO *= 1.0 - 0.31 * scarp;
	} else if (upright) {
		ALBEDO=clay*(0.91+hummock+0.1*old_tracks)*(1.0-shoulder*0.21);
	} else {
		float broad = texture(grain, q * vec2(0.016, 0.014) + 0.13).r;
		float wash = texture(grain, q * vec2(0.038, 0.022) + 0.50).r;
		vec3 road = mix(vec3(0.139, 0.128, 0.115), vec3(0.207, 0.185, 0.156), 0.75 * broad + 0.25 * wash);
		float edge = smoothstep(4.7, 7.92, abs(p.x) + (wash - 0.5) * 2.1);
		vec3 shoulder_loam = mix(vec3(0.094, 0.096, 0.093), vec3(0.175, 0.164, 0.141), wash);
		road = mix(road, shoulder_loam, edge * 0.84);

		float first_z = p.z - first_cart.y;
		float first_x = p.x - first_cart.x + 0.46 * sin(first_z * 0.22) * smoothstep(0.0, 4.1, first_z);
		float first_span = smoothstep(-5.0, -3.2, first_z) * (1.0 - smoothstep(12.8, 19.0, first_z));
		float second_x = p.x - food_cart.x + 0.12 * sin((p.z - food_cart.y) * 0.73);
		float second_span = smoothstep(food_cart.z, food_cart.z + 1.0, p.z)
			* (1.0 - smoothstep(food_cart.y + 0.75, food_cart.y + 1.95, p.z));
		float rut = max(cart_ruts(first_x + (leaf - 0.5) * 0.21, grit) * first_span,
			cart_ruts(second_x + (leaf - 0.5) * 0.21, grit) * second_span);

		// The first cart's sudden skew leaves a diagonal scrape between its two wheel marks.
		float drag_x = abs(first_x + 0.35 - first_z * 0.25 + (leaf - 0.5) * 0.45);
		float drag = (1.0 - smoothstep(0.12, 0.52, drag_x)) * smoothstep(-4.4, -0.2, first_z)
			* (1.0 - smoothstep(1.8, 4.9, first_z));
		float exposed_edge = smoothstep(0.60, 0.85, humus) * edge;
		float fine = (grit - 0.5) * 0.009 + (leaf - 0.5) * 0.004;
		ALBEDO = mix(road + vec3(fine), vec3(0.112, 0.074, 0.048), rut * (0.63 + 0.11 * grit));
		ALBEDO = mix(ALBEDO, vec3(0.282, 0.202, 0.125), drag * (0.23 + 0.24 * leaf) + exposed_edge * 0.14);
	}
	ROUGHNESS=0.91-0.08*old_tracks;
	SPECULAR=0.23;
}
