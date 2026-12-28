shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D grain : repeat_enable,filter_linear;
uniform bool dry_stone = false;
varying vec3 at;
varying vec3 world_normal;
void vertex() {
	at=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	world_normal=MODEL_NORMAL_MATRIX*NORMAL;
}
void fragment() {
	vec2 p=at.xz;
	float a=texture(grain,p*vec2(0.065,0.051)).r;
	float b=texture(grain,p*vec2(0.18,0.048)+0.32).r;
	float bank=abs(p.x+0.19*sin(p.y*0.22))-6.89+0.47*sin(p.y*0.23+p.x*0.13)+0.43*(a-0.48);
	float wet=smoothstep(-0.42,0.60,bank);
	if(dry_stone){wet=0.0;}
	// Shale splits into long bedding planes. Toward the lake the narrow
	// fractures and damp mineral lips return, leaving the fighting strip calm.
	vec2 rock=abs(world_normal.y)<0.56 ? vec2(at.x+at.z,at.y*1.7) : p;
	float silts=texture(grain,rock*vec2(0.13,0.074)+0.26).r;
	float beds=sin(rock.x*1.39+rock.y*0.19+silts*3.4+0.65*b);
	float rift=1.0-smoothstep(0.035,0.24,abs(beds+0.70));
	float lip=smoothstep(-0.62,-0.56,beds)*(1.0-smoothstep(-0.43,-0.31,beds));
	float edge_detail=dry_stone ? 0.62 : smoothstep(-3.15,-0.35,bank);
	vec3 shale=mix(vec3(0.090,0.116,0.122),vec3(0.168,0.188,0.171),a*0.62+silts*0.38);
	shale*=0.98+0.10*silts+lip*(0.035+0.045*edge_detail)-rift*(0.035+0.14*edge_detail);
	// Successive mineral rims left as the lake receded; their width follows the bank, with no abrupt gate across the path.
	if (!dry_stone) {
		float old_water = (1.0 - smoothstep(0.035, 0.23, abs(bank + 1.47))) * (0.64 + 0.36 * b);
		float second_rim = (1.0 - smoothstep(0.035, 0.22, abs(bank + 0.79))) * (0.47 + 0.53 * silts);
		shale = mix(shale, vec3(0.225, 0.241, 0.190), old_water * 0.66 + second_rim * 0.50);
		shale *= 1.0 - 0.21 * smoothstep(-0.95, -0.12, bank);
	}
	float rip=sin(2.25*p.x+8.2*p.y+sin(p.x*0.52)+TIME*0.48+a*2.7);
	vec3 lake=mix(vec3(0.014,0.024,0.033),vec3(0.038,0.061,0.073),b);
	lake+=smoothstep(0.88,0.99,rip)*smoothstep(0.42,0.79,a)*vec3(0.066,0.082,0.089);
	float strand=(1.0-smoothstep(0.035,0.15,abs(bank-0.12)))*(0.2+0.8*b);
	if (dry_stone) {
		strand=0.0;
		// Mineral deposit tracks physical elevation on exposed stone in the shallows.
		float tide = 1.0 - smoothstep(0.025, 0.10, abs(at.y + 0.29 + 0.045 * sin(rock.y * 0.46)));
		shale = mix(shale, vec3(0.226, 0.247, 0.205), tide * (0.57 + 0.39 * silts));
	}
	ALBEDO=mix(shale,lake,wet)+vec3(0.034,0.043,0.044)*strand;
	ROUGHNESS=mix(0.89,0.43,wet);
	METALLIC=0.04; SPECULAR=0.30;
}
