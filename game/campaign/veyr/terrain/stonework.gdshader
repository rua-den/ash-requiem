shader_type spatial;
render_mode diffuse_burley;

#include "res://game/campaign/veyr/terrain/fractured_basalt.gdshaderinc"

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
		float shale = basalt_weather(bands * vec2(2.54, 3.78));
		float grains = basalt_weather(metres * vec2(16.4, 22.3));
		vec2 warped = bands + vec2(streak - 0.5, shale - 0.5) * 0.34;
		vec2 plate = basalt_fracture(warped * vec2(0.67, 0.94));
		vec2 cracks = basalt_chips(plate);
		vec3 gravel = basalt_gravel(bands * vec2(4.1, 5.7));
		float edge = UV.y > 1.0 ? UV.y - abs(UV.x) : 3.0;
		float broken_edge = edge + (streak - 0.5) * 1.43 + (shale - 0.5) * 0.53;
		float shelf = smoothstep(0.38, 0.72, plate.y * 0.33 + streak * 0.33
			+ shale * 0.15 + exposed_rock * 0.23);
		float oxide = smoothstep(0.41, 0.73, shale * 0.36 + streak * 0.37 + grains * 0.27);
		vec3 road = worn_color * vec3(0.81, 0.72, 0.67);
		vec3 rock = worn_color * vec3(0.72, 0.73, 0.77);
		float split = cracks.x * (0.19 + 0.81 * smoothstep(0.23, 0.78, shale * 0.57 + streak * 0.43));
		float lip = cracks.y * (0.48 + 0.52 * streak);
		float crust = shelf;
		float clinker = 0.0;
		float clinker_face = 0.0;
		if (weir_deck) {
			// Pale bedding stones fracture under rough iron repairs and mineral wash.
			float apron = 1.0 - smoothstep(0.19, 1.08, broken_edge);
			float flake = smoothstep(0.43, 0.68, shale * 0.62 + grains * 0.38);
			float iron = smoothstep(0.49, 0.79, oxide * 0.51 + apron * 0.58 + streak * 0.22);
			road = mix(vec3(0.343, 0.300, 0.273), vec3(0.443, 0.393, 0.352), plate.y);
			rock = mix(vec3(0.222, 0.145, 0.120), vec3(0.371, 0.235, 0.166), flake);
			crust = clamp(iron * 0.89 + oxide * 0.19, 0.0, 1.0);
			road *= 0.89 + shale * 0.19 + grains * 0.14;
			rock *= 0.79 + shale * 0.27 + grains * 0.18;
			split *= 1.10;
			lip *= 1.18;
		} else if (oxidized_soil) {
			// The court is packed red earth rather than exposed paving. Under
			// the crust only a few isolated plates and charcoal seams show.
			float shore = 1.0 - smoothstep(-0.14, 2.6, broken_edge);
			vec2 wear = (metres - vec2(-3.8, -93.0)) * vec2(0.83, 0.58);
			float scar = abs(length(wear) - 5.62 + (streak - 0.5) * 0.61);
			float cut = (1.0 - smoothstep(0.23, 0.74, scar)) * (0.38 + 0.62 * shale);
			crust = clamp((0.64 * shore + 0.64 * cut + 0.54 * shelf) * (0.34 + 0.66 * shelf), 0.0, 0.86);
			road = mix(vec3(0.331, 0.229, 0.179), vec3(0.444, 0.313, 0.251),
				0.31 + oxide * 0.41 + shale * 0.12);
			rock = mix(vec3(0.179, 0.153, 0.153), vec3(0.341, 0.294, 0.257), plate.y);
			split *= 0.09 + 0.84 * crust;
			lip *= 0.17 + 0.88 * crust;
			// Loose slag and charcoal collect in pockets against the court's outer bank.
			vec3 fragments = basalt_gravel(bands * vec2(2.3, 3.3) + 27.6);
			float pockets = smoothstep(0.34, 0.69, streak * 0.52 + shale * 0.48 + shore * 0.16);
			clinker = fragments.x * (shore * pockets) * smoothstep(0.17, 0.66, fragments.z);
			clinker_face = fragments.y;
		} else {
			road = mix(road, vec3(0.137, 0.064, 0.035), oxide * iron_oxide);
		}
		vec3 color = mix(road, rock, crust);
		color *= 0.81 + 0.17 * shale + 0.18 * grains - 0.49 * split + 0.31 * lip;
		vec3 flakes = mix(rock * 0.73, mix(road, rock, 0.37) * 1.27, gravel.y);
		color = mix(color, flakes, gravel.x * (0.37 + 0.43 * crust));
		vec3 charcoal = mix(vec3(0.085, 0.069, 0.066), vec3(0.158, 0.129, 0.112), clinker_face);
		ALBEDO = mix(color, charcoal, clinker * 0.92);
		ROUGHNESS = mix(0.94, 0.69, (1.0 - oxide) * crust);
		SPECULAR = 0.24;
		float height = grains * 0.0016 + gravel.x * 0.0024 + clinker * 0.008 - split * 0.008 + lip * 0.0014;
		NORMAL = basalt_relief(VERTEX, NORMAL, height);
	}
}
