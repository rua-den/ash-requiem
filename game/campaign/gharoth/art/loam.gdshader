shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Compacted loam and wheel marks stay matte so the feeding roots and gates carry the bright cues.
uniform sampler2D grain : filter_linear,repeat_enable;
uniform bool upright = false;
uniform vec2 first_cart;
uniform vec3 food_cart;
varying vec3 p;
varying vec3 fac;
void vertex(){ p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; fac=abs(NORMAL); }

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
	if (upright) {
		ALBEDO=clay*(0.91+hummock+0.1*old_tracks)*(1.0-shoulder*0.21);
	} else {
		float broad = texture(grain, q * vec2(0.12, 0.074) + 0.13).r;
		float packed = smoothstep(0.22, 0.78, 0.52 * humus + 0.48 * broad);
		vec3 road = mix(vec3(0.148, 0.109, 0.078), vec3(0.253, 0.199, 0.141), packed);
		vec3 shale = mix(vec3(0.113, 0.103, 0.087), vec3(0.243, 0.214, 0.169), grit);
		float edge = smoothstep(4.25, 7.92, abs(p.x) + (humus - 0.5) * 1.6);
		road = mix(road, shale, edge * 0.87);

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
		float chips = smoothstep(0.63, 0.80, grit) * edge;
		float fine = (grit - 0.5) * 0.047 + (leaf - 0.5) * 0.018;
		ALBEDO = mix(road + vec3(fine), vec3(0.089, 0.067, 0.053), rut * (0.58 + 0.21 * grit));
		ALBEDO = mix(ALBEDO, vec3(0.294, 0.216, 0.140), drag * (0.26 + 0.36 * leaf) + chips * 0.35);
	}
	ROUGHNESS=0.91-0.08*old_tracks;
	SPECULAR=0.23;
}
