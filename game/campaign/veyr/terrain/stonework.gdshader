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
	if (weathered_deck && face.y > 0.62 && oxidized_soil && !weir_deck) {
		vec2 bands = basalt_strata(metres);
		float drift_field = basalt_weather(bands * vec2(0.46, 0.74));
		float edge = UV.y > 1.0 ? UV.y - abs(UV.x) : 3.0;
		float shore = 1.0 - smoothstep(0.20, 2.10, edge + (drift_field - 0.5) * 1.28);
		float deposit_field = basalt_weather(metres * 0.43 + vec2(8.8, 17.2));
		float split = basalt_weather(bands * vec2(1.58, 1.91) + vec2(1.19, 10.3));
		float ash = smoothstep(0.42, 0.72, deposit_field * 0.62 + drift_field * 0.38);

		// Corroded crust supplies the clay grain. Fractured slate appears through
		// irregular breaks in the crust and through the scoured coping shoulder.
		float outcrop = smoothstep(0.50, 0.71, 0.45 * shore + 0.53 * deposit_field + 0.31 * split);
		vec2 fault = basalt_fracture(bands * vec2(1.01, 1.23) + (split - 0.5) * vec2(0.41, 0.66));
		vec2 bevel = basalt_chips(fault);
		vec3 rust = ground_detail(bands / 2.15, vec2(2.0, 0.0), vec3(0.355, 0.260, 0.222));
		vec3 slate = ground_detail(metres / 2.72 + vec2(7.2, 8.4), vec2(1.0, 2.0), vec3(0.343, 0.341, 0.340));
		vec3 grain = mix(rust, slate, 0.12 + 0.80 * outcrop);
		float relief = dot(grain, vec3(0.2126, 0.7152, 0.0722));
		vec3 grit = basalt_gravel(metres * 12.4);

		vec3 clay = mix(vec3(0.374, 0.269, 0.225), vec3(0.203, 0.171, 0.156), 0.61 * shore + 0.30 * ash);
		vec3 rock = mix(vec3(0.195, 0.184, 0.166), vec3(0.302, 0.279, 0.242), fault.y);
		rock *= 1.0 - bevel.x * 0.28 + bevel.y * 0.16;
		vec3 color = mix(clay, rock, outcrop * 0.81);
		color *= 1.0 + grit.x * mix(-0.18, 0.28, grit.y) * (0.48 + split * 0.44);
		vec3 pigment = min(mix(vec3(relief), grain, 0.13), vec3(1.49));
		ALBEDO = color * mix(vec3(1.0), pigment, 0.61);
		ROUGHNESS = mix(0.97, 0.87, outcrop * smoothstep(0.70, 1.22, relief));
		SPECULAR = 0.16;
		float height = (relief - 1.0) * 0.0026 + grit.x * 0.0013
			+ outcrop * (bevel.y * 0.005 - bevel.x * 0.004);
		NORMAL = basalt_relief(VERTEX, NORMAL, height);
	} else if (weathered_deck && face.y > 0.62) {
		vec2 bands = basalt_strata(metres);
		float streak = basalt_weather(bands * vec2(0.46, 0.96));
		float edge = UV.y > 1.0 ? UV.y - abs(UV.x) : 3.0;
		float bank = edge + (streak - 0.5) * 1.43;
		vec2 tile = vec2(1.0, 2.0);
		vec3 mean_rgb = vec3(0.343, 0.341, 0.340);
		vec3 color = worn_color * vec3(0.79, 0.74, 0.72);
		float worn = smoothstep(0.28, 0.73, streak) * exposed_rock;
		color = mix(color, vec3(0.137, 0.064, 0.035), worn * iron_oxide);
		vec2 chips = vec2(0.0);
		if (weir_deck) {
			// Broken bedding stones and rusty runoff on either side of the repair.
			float apron = 1.0 - smoothstep(0.19, 1.08, bank);
			float iron = smoothstep(0.34, 0.77, apron * 0.78 + streak * 0.29);
			tile = vec2(0.0, 1.0);
			mean_rgb = vec3(0.585, 0.546, 0.496);
			vec2 erosion = vec2(basalt_weather(bands * 3.6), basalt_weather(bands * 3.1 + vec2(8.2, 11.1)));
			vec2 fracture = basalt_fracture(bands * vec2(0.77, 0.88) + (erosion - 0.5) * 0.24);
			chips = basalt_chips(fracture) * smoothstep(0.27, 0.71, erosion.x + apron * 0.19);
			vec3 flags = mix(vec3(0.293, 0.261, 0.229), vec3(0.348, 0.311, 0.269), fracture.y);
			vec3 rust = vec3(0.263, 0.147, 0.094);
			color = mix(flags, rust, iron * 0.64) * (1.0 - 0.22 * chips.x + 0.14 * chips.y);
		}
		vec3 detail = ground_detail(metres / 3.5, tile, mean_rgb);
		float relief = dot(detail, vec3(0.2126, 0.7152, 0.0722));
		vec3 pigment = mix(vec3(relief), detail, 0.45);
		ALBEDO = color * mix(vec3(1.0), pigment, weir_deck ? 0.98 : 0.73);
		ROUGHNESS = mix(0.94, 0.69, smoothstep(0.79, 1.28, relief) * 0.78);
		SPECULAR = 0.24;
		float height = (relief - 1.0) * 0.008 + chips.y * 0.004 - chips.x * 0.006;
		NORMAL = basalt_relief(VERTEX, NORMAL, height);
	}
}
