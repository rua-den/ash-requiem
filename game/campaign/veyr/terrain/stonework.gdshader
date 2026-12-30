shader_type spatial;
render_mode diffuse_burley;

#include "res://game/campaign/veyr/terrain/fractured_basalt.gdshaderinc"
#include "res://game/campaign/surfaces/ground_detail.gdshaderinc"

uniform vec4 stone_color : source_color = vec4(0.52, 0.47, 0.42, 1.0);
uniform vec4 deposit_color : source_color = vec4(0.21, 0.22, 0.20, 1.0);
uniform bool weathered_deck = false;
uniform float exposed_rock = 0.4;
uniform float iron_oxide = 0.0;
uniform bool weir_deck = false;
uniform bool oxidized_soil = false;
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
		vec2 bands = basalt_strata(metres);
		float streak = basalt_weather(bands * vec2(0.46, 0.96));
		float edge = UV.y > 1.0 ? UV.y - abs(UV.x) : 3.0;
		float bank = edge + (streak - 0.5) * 1.43;
		vec2 tile = vec2(1.0, 2.0);
		vec3 mean_rgb = vec3(0.343, 0.341, 0.340);
		vec3 color = worn_color * vec3(0.79, 0.74, 0.72);
		float worn = smoothstep(0.28, 0.73, streak) * exposed_rock;
		color = mix(color, vec3(0.137, 0.064, 0.035), worn * iron_oxide);
		if (weir_deck) {
			// Pale bedding stones give way to iron repairs at the eroded shoulders.
			float apron = 1.0 - smoothstep(0.19, 1.08, bank);
			float iron = smoothstep(0.34, 0.77, apron * 0.78 + streak * 0.29);
			tile = vec2(0.0, 1.0);
			mean_rgb = vec3(0.585, 0.546, 0.496);
			color = mix(vec3(0.384, 0.344, 0.309), vec3(0.259, 0.179, 0.138), iron * 0.74);
		} else if (oxidized_soil) {
			// Iron-stained clay is scuffed in several directions and rings the old basalt.
			float shore = 1.0 - smoothstep(0.22, 2.45, bank);
			float clay = basalt_weather(bands * vec2(0.43, 0.89) + vec2(31.1, 15.2));
			float ash = smoothstep(0.43, 0.73, streak * 0.65 + clay * 0.35);
			float exposed = smoothstep(0.54, 0.78, 0.47 * shore + 0.39 * ash + 0.24 * clay);
			float chip = basalt_gravel(metres * 8.8).x;
			vec2 tile_plate = basalt_fracture(metres * vec2(1.18, 1.38));
			vec2 cleavage = basalt_chips(tile_plate);
			color = mix(vec3(0.377, 0.267, 0.220), vec3(0.197, 0.162, 0.149),
				clamp(0.68 * shore + 0.39 * ash, 0.0, 1.0));
			vec3 weathered = mix(vec3(0.186, 0.174, 0.150), vec3(0.281, 0.263, 0.224), tile_plate.y);
			weathered *= 1.0 - 0.30 * cleavage.x + 0.15 * cleavage.y;
			color = mix(color, weathered, exposed * (0.59 + chip * 0.27));
			tile = vec2(0.0, 0.0);
			mean_rgb = vec3(0.383, 0.314, 0.262);
		}
		vec3 detail = ground_detail(metres / (oxidized_soil ? 1.53 : 3.5), tile, mean_rgb);
		float relief = dot(detail, vec3(0.2126, 0.7152, 0.0722));
		vec3 pigment = mix(vec3(relief), detail, oxidized_soil ? 0.17 : 0.45);
		float response = weir_deck ? 0.98 : (oxidized_soil ? 0.58 : 0.73);
		ALBEDO = color * mix(vec3(1.0), pigment, response);
		ROUGHNESS = mix(0.94, 0.69, smoothstep(0.79, 1.28, relief) * (oxidized_soil ? 0.35 : 0.78));
		SPECULAR = 0.24;
		float height = (relief - 1.0) * (weir_deck ? 0.015 : (oxidized_soil ? 0.0038 : 0.008));
		NORMAL = basalt_relief(VERTEX, NORMAL, height);
	}
}
