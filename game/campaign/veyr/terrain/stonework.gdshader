shader_type spatial;
render_mode diffuse_burley;

#include "res://game/campaign/veyr/terrain/fractured_basalt.gdshaderinc"

uniform vec4 stone_color : source_color = vec4(0.52, 0.47, 0.42, 1.0);
uniform vec4 deposit_color : source_color = vec4(0.21, 0.22, 0.20, 1.0);
uniform bool weathered_deck = false;
uniform float exposed_rock = 0.4;
uniform float iron_oxide = 0.0;
varying vec3 world_position;
varying vec3 world_normal;

float hash_cell(vec2 cell) {
	return fract(sin(dot(cell, vec2(53.193, 127.111))) * 3129.238);
}

float weather(vec2 p) {
	vec2 tile = floor(p);
	vec2 blend = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash_cell(tile), hash_cell(tile + vec2(1.0, 0.0)), blend.x),
		mix(hash_cell(tile + vec2(0.0, 1.0)), hash_cell(tile + vec2(1.0, 1.0)), blend.x), blend.y);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 face = abs(normalize(world_normal));
	vec2 metres = world_position.xz;
	vec2 unit = vec2(1.32, 1.71);
	if (face.y < 0.62) {
		metres = vec2(face.x > face.z ? world_position.z : world_position.x, world_position.y);
		unit = vec2(1.45, 0.48);
	}
	vec2 stone = metres / unit;
	stone.x += 0.5 * mod(floor(stone.y), 2.0);
	vec2 offset = fract(stone);
	vec2 border = min(offset, 1.0 - offset) * unit;
	float seam = smoothstep(0.009, 0.027, min(border.x, border.y));
	float mottling = hash_cell(floor(stone));
	float speckle = hash_cell(floor(metres * 32.0));
	float drift = weather(metres * 0.37);
	float deposit = smoothstep(0.27, 0.79, drift * 0.74 + weather(metres * 1.74) * 0.26);
	vec3 worn_color = mix(stone_color.rgb, deposit_color.rgb, deposit * 0.48);
	ALBEDO = worn_color * (0.83 + 0.20 * mottling + 0.05 * speckle) * mix(0.58, 1.0, seam);
	ROUGHNESS = mix(0.80, 0.95, deposit);
	if (weathered_deck && face.y > 0.62) {
		float slate = weather(metres * vec2(3.7, 2.6) + vec2(drift * 0.72, 0.0));
		vec2 warped = metres + vec2(slate, deposit) * 0.19 + vec2(speckle, slate) * 0.06;
		vec2 plate = basalt_fracture(vec2(dot(warped, vec2(0.63, 0.29)),
			dot(warped, vec2(-0.23, 0.74))));
		vec2 fractures = basalt_chips(plate);
		float shelf = smoothstep(0.32, 0.70, deposit * 0.46 + slate * 0.23 + exposed_rock * 0.34);
		float soot = smoothstep(0.48, 0.74, weather(metres * 1.37) * 0.63 + slate * 0.37);
		float rust = smoothstep(0.38, 0.82, deposit * 0.64 + slate * 0.37);
		vec3 road = worn_color * vec3(0.73, 0.68, 0.66);
		vec3 rock = worn_color * vec3(0.64, 0.64, 0.65);
		road = mix(road, vec3(0.137, 0.064, 0.035), rust * iron_oxide);
		vec3 color = mix(road, rock, shelf);
		color *= 0.82 + 0.15 * slate + 0.17 * plate.y + 0.07 * speckle - 0.14 * soot;
		color *= 1.0 - fractures.x * (0.085 + 0.23 * shelf) + fractures.y * 0.14;
		ALBEDO = color;
		ROUGHNESS = mix(0.93, 0.72, soot * shelf);
		SPECULAR = 0.23;
	}
}
