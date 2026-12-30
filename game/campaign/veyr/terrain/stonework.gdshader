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
		float split = basalt_weather(bands * vec2(2.25, 2.91) + vec2(1.19, 10.3));
		float wind = basalt_weather(vec2(UV.x * 2.0, metres.y * 0.56));
		float ash = smoothstep(0.32, 0.75, wind * 0.49 + drift_field * 0.29 + split * 0.22);
		float outcrop = smoothstep(0.51, 0.79, 0.46 * shore + 0.38 * ash + 0.29 * split);
		vec2 fault = basalt_fracture(bands * vec2(1.43, 1.06) + (split - 0.5) * vec2(0.18, 0.22));
		vec2 bevel = basalt_chips(fault);
		vec3 mineral = ground_detail(bands / 1.39, vec2(0.0, 0.0), vec3(0.383, 0.314, 0.262));
		float relief = dot(mineral, vec3(0.2126, 0.7152, 0.0722));
		float packed = basalt_grit(metres);
		vec3 grit = basalt_gravel(metres * 8.3);

		// Axles turning in the yard left broken, curved scores in the packed clay.
		float sweep = UV.x + 2.0 - 1.5 * sin((metres.y + 94.0) * 0.33);
		float track = max(basalt_wheel_score(metres, sweep, -0.67, 0.29),
			basalt_wheel_score(metres, sweep, 0.92, 0.24));
		float scuff = basalt_wheel_score(metres, sweep, -0.94, 0.17);
		vec3 clay = mix(vec3(0.352, 0.248, 0.192), vec3(0.179, 0.157, 0.140), 0.73 * shore + 0.24 * ash);
		vec3 rock = mix(vec3(0.173, 0.161, 0.151), vec3(0.286, 0.270, 0.241), fault.y);
		float crust = mix(0.27, 0.88, outcrop) * smoothstep(0.35, 0.72, split * 0.46 + fault.y * 0.56);
		float old_joint = smoothstep(0.56, 0.81, shore * 0.26 + ash * 0.32 + fault.y * 0.31 + split * 0.23);
		vec3 color = mix(clay, rock, clamp(outcrop * 0.68 + old_joint * 0.44, 0.0, 1.0));
		color *= 1.0 - track * 0.24 + scuff * 0.10 + packed * 0.29 - bevel.x * crust * 0.44 + bevel.y * crust * 0.25;
		color *= 1.0 + grit.x * mix(-0.25, 0.40, grit.y) * (0.53 + split * 0.45);
		ALBEDO = color * mix(vec3(1.0), clamp(mineral, vec3(0.64), vec3(1.40)), 0.26);
		ROUGHNESS = mix(0.97, 0.85, outcrop * smoothstep(0.70, 1.22, relief));
		SPECULAR = 0.16;
		float height = packed * 0.0008 + (relief - 1.0) * 0.0018 + grit.x * 0.0007
			- track * 0.0015 + crust * (bevel.y * 0.003 - bevel.x * 0.004);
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
			vec2 fracture = basalt_fracture(bands * vec2(0.99, 0.72) + (erosion - 0.5) * 0.14);
			chips = basalt_chips(fracture) * (0.65 + 0.35 * erosion.x);
			float weathered = smoothstep(0.19, 0.84, streak * 0.53 + erosion.y * 0.47);
			vec3 flags = mix(vec3(0.224, 0.199, 0.176), vec3(0.341, 0.313, 0.272), fracture.y);
			vec3 rust = vec3(0.273, 0.149, 0.087);
			float scoring = smoothstep(0.38, 0.83, basalt_weather(bands * vec2(1.9, 9.1)));
			color = mix(flags, rust, iron * 0.77) * (0.83 + 0.24 * weathered + 0.07 * scoring);
			color *= 1.0 - 0.32 * chips.x + 0.19 * chips.y + 0.24 * basalt_grit(metres);
		}
		vec3 detail = ground_detail(metres / (weir_deck ? 2.59 : 3.5), tile, mean_rgb);
		float relief = dot(detail, vec3(0.2126, 0.7152, 0.0722));
		vec3 pigment = mix(vec3(relief), detail, 0.45);
		ALBEDO = color * mix(vec3(1.0), pigment, weir_deck ? 0.68 : 0.73);
		ROUGHNESS = mix(0.94, 0.69, smoothstep(0.79, 1.28, relief) * 0.78);
		SPECULAR = 0.24;
		float height = (relief - 1.0) * 0.008 + chips.y * 0.004 - chips.x * 0.006;
		NORMAL = basalt_relief(VERTEX, NORMAL, height);
	}
}
