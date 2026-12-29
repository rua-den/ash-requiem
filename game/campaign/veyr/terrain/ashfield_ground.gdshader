
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://game/campaign/veyr/terrain/fractured_basalt.gdshaderinc"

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
	// Wind and cart traffic expose irregular seams of bedrock under the roadbed.
	float chipped = drift(p * 1.21 + vec2(2.0, ash_ripple * 0.6));
	float cut = smoothstep(0.40, 0.61, 0.56 * cloud + 0.44 * chipped);
	float shoulder_rock = (1.0 - lane * 0.67) * cut;
	float grit = drift(p * vec2(5.4, 3.7) + vec2(ash_ripple, 0.0));
	vec2 plate = basalt_fracture(p * vec2(0.77, 0.56) + vec2(chipped, ash_ripple) * 0.17 + vec2(grit, chipped) * 0.08);
	vec2 fractures = basalt_chips(plate);
	vec3 stone_color = buried_stone.rgb * (0.61 + 0.33 * plate.y + 0.21 * grit
		- 0.38 * fractures.x + 0.23 * fractures.y);
	ash = mix(ash, stone_color, shoulder_rock * 0.96);
	ash *= 0.88 + 0.19 * grit;
	// Two interrupted cart ruts sit under the loose ash. Worn edges feather into the road.
	float rut_center = sin(p.y * 0.14) * 0.37 + (cloud - 0.5) * 0.46 + 1.72;
	float rut_dist = abs(abs(p.x - rut_center) - 0.83);
	float rut = smoothstep(0.22, 0.70, drift(vec2(18.7, p.y * 0.32)));
	ash *= 1.0 - (1.0 - smoothstep(0.054, 0.24, rut_dist)) * rut * 0.15;
	ash += shoulder_color.rgb * (1.0 - smoothstep(0.06, 0.13, abs(rut_dist - 0.27))) * rut * 0.083;
	// Edge soot and pale flakes keep the live lane visually quiet.
	float scorch = smoothstep(0.47, 0.86, cloud + ash_ripple * 0.19) * (1.0 - lane * 0.79);
	ash *= 1.0 - 0.66 * scorch;
	float ash_patch = smoothstep(0.51, 0.79, drift(p * 0.83) * 0.67 + cloud * 0.33);
	ash = mix(ash, ash * vec3(1.22, 1.07, 0.99), ash_patch * (0.95 - 0.71 * lane));
	float fleck = smoothstep(0.974, 1.0, grain) * smoothstep(0.38, 0.85, ash_ripple);
	ash += vec3(0.091, 0.067, 0.049) * fleck * (1.0 - lane * 0.44);
	float pool = 1.0 - smoothstep(1.5, 7.5, abs(p.x - 0.7 - 0.45 * sin(p.y * 0.23)));
	ash *= mix(vec3(0.79, 0.83, 0.94), vec3(1.08, 1.02, 0.96), pool);
	ALBEDO = ash * mix(0.45, 1.0, smoothstep(0.10, 0.75, abs(normal_world.y)));
	ROUGHNESS = 0.95;
	SPECULAR = 0.12;
}
