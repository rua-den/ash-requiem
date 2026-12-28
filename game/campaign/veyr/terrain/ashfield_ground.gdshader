
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 lane_color : source_color = vec4(0.40, 0.37, 0.33, 1.0);
uniform vec4 shoulder_color : source_color = vec4(0.30, 0.29, 0.28, 1.0);
uniform vec4 buried_stone : source_color = vec4(0.42, 0.39, 0.35, 1.0);
varying vec3 at;
varying vec3 normal_world;

float hash_cell(vec2 cell) {
	return fract(sin(dot(cell, vec2(53.193, 127.111))) * 3129.238);
}

float drift(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash_cell(cell), hash_cell(cell + vec2(1.0, 0.0)), f.x),
		mix(hash_cell(cell + vec2(0.0, 1.0)), hash_cell(cell + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_world = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec2 p = at.xz;
	float cloud = drift(p * 0.38);
	float ash_ripple = drift(p * vec2(2.2, 0.73));
	float grain = hash_cell(floor(p * 34.0));
	float lane = 1.0 - smoothstep(3.6, 7.0, abs(p.x + 0.65 * (cloud - 0.5)));
	vec3 ash = mix(shoulder_color.rgb, lane_color.rgb, lane);
	ash *= 0.72 + 0.40 * cloud + 0.14 * ash_ripple + 0.055 * grain;
	// Buried courses are exposed in irregular patches. Each slab has two wear scales.
	vec2 stone = p / vec2(1.39, 1.04);
	stone.x += 0.5 * mod(floor(stone.y), 2.0);
	vec2 edge = min(fract(stone), 1.0 - fract(stone));
	float masonry = smoothstep(0.29, 0.81, hash_cell(floor(stone) + 13.0));
	masonry *= smoothstep(0.24, 0.82, cloud * 0.64 + ash_ripple * 0.36);
	masonry *= (0.55 + 0.45 * (1.0 - smoothstep(-14.0, 5.0, p.y)));
	float slab = smoothstep(0.009, 0.051, min(edge.x, edge.y));
	vec3 stone_color = buried_stone.rgb * (0.68 + 0.29 * hash_cell(floor(stone)) + 0.14 * ash_ripple);
	ash = mix(ash, stone_color, masonry * slab * 0.8);
	ash *= 1.0 - masonry * (1.0 - slab) * 0.32;
	// Two interrupted cart ruts sit under the loose ash. Worn edges feather into the road.
	float rut_center = sin(p.y * 0.14) * 0.37 + (cloud - 0.5) * 0.46 + 1.72;
	float rut_dist = abs(abs(p.x - rut_center) - 0.83);
	float rut = smoothstep(0.22, 0.70, drift(vec2(18.7, p.y * 0.32)));
	ash *= 1.0 - (1.0 - smoothstep(0.054, 0.24, rut_dist)) * rut * 0.15;
	ash += shoulder_color.rgb * (1.0 - smoothstep(0.06, 0.13, abs(rut_dist - 0.27))) * rut * 0.083;
	// Edge soot and pale flakes keep the live lane visually quiet.
	float scorch = smoothstep(0.47, 0.86, cloud + ash_ripple * 0.19) * (1.0 - lane * 0.79);
		ash *= 1.0 - 0.73 * scorch;
	float ash_patch = smoothstep(0.51, 0.79, drift(p * 0.83) * 0.67 + cloud * 0.33);
	ash = mix(ash, ash * vec3(1.29, 1.12, 1.08), ash_patch * (0.95 - 0.71 * lane));
	float fleck = smoothstep(0.974, 1.0, grain) * smoothstep(0.38, 0.85, ash_ripple);
	ash += vec3(0.091, 0.067, 0.049) * fleck * (1.0 - lane * 0.44);
	float pool = 1.0 - smoothstep(1.5, 7.5, abs(p.x - 0.7 - 0.45 * sin(p.y * 0.23)));
	ash *= mix(vec3(0.79, 0.83, 0.94), vec3(1.13, 1.035, 0.94), pool);
	// The old road runs out at the dressed approach, where intact courses take over.
	vec2 gate = p / vec2(1.32, 1.71);
	gate.x += 0.5 * mod(floor(gate.y), 2.0);
	vec2 gate_edge = min(fract(gate), 1.0 - fract(gate)) * vec2(1.32, 1.71);
	float gate_seam = smoothstep(0.009, 0.027, min(gate_edge.x, gate_edge.y));
	vec3 intact = buried_stone.rgb * (0.73 + 0.2 * hash_cell(floor(gate))) * mix(0.58, 1.0, gate_seam);
	ash = mix(ash, intact, 1.0 - smoothstep(-31.0, -26.0, p.y));
	ALBEDO = ash * mix(0.45, 1.0, smoothstep(0.10, 0.75, abs(normal_world.y)));
	ROUGHNESS = 0.95;
	SPECULAR = 0.12;
}
