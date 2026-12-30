shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://game/campaign/veyr/terrain/fractured_basalt.gdshaderinc"
#include "res://game/campaign/surfaces/ground_detail.gdshaderinc"

uniform vec4 lane_color : source_color = vec4(0.40, 0.32, 0.25, 1.0);
uniform vec4 shoulder_color : source_color = vec4(0.21, 0.19, 0.19, 1.0);
uniform vec4 buried_stone : source_color = vec4(0.24, 0.23, 0.23, 1.0);
varying vec3 world_at;
varying vec3 normal_world;

void vertex() {
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_world = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec2 p = world_at.xz;
	float drift = basalt_weather(p * vec2(0.59, 0.42));
	float scatter = basalt_weather(p * vec2(3.12, 2.94));
	float wander = 0.39 * sin(p.y * 0.30) - 0.16 * sin(p.y * 0.65);
	float track_x = UV.x - wander;
	float lane_width = 2.83 + (drift - 0.5) * 1.05 + (scatter - 0.5) * 0.53;
	float lane = 1.0 - smoothstep(lane_width - 0.71, lane_width + 1.33, abs(track_x));
	float ledges = (1.0 - lane) * smoothstep(0.24, 0.68, drift * 0.71 + scatter * 0.29);

	vec3 detail = ground_detail(p / 1.96, vec2(0.0, 0.0), vec3(0.383, 0.314, 0.262));
	float relief = dot(detail, vec3(0.2126, 0.7152, 0.0722));
	vec3 dirt = mix(shoulder_color.rgb, lane_color.rgb, lane);
	vec3 color = mix(dirt, buried_stone.rgb, ledges * 0.64);
	color *= mix(vec3(1.0), mix(vec3(relief), detail, 0.15), mix(0.52, 0.38, lane));
	color *= 0.83 + 0.29 * drift + 0.09 * scatter;

	// Wheels cut across the old bed, skating back towards the gate through loose ash.
	float swept = basalt_weather(vec2(12.4, p.y * 0.51));
	float run = 0.14 * sin(p.y * 0.51) + (drift - 0.5) * 0.26 + (scatter - 0.5) * 0.10;
	float furrow = abs(abs(track_x - run) - (0.94 + 0.15 * drift));
	float rut = (1.0 - smoothstep(0.039, 0.21, furrow)) *
		(0.06 + 0.94 * smoothstep(0.28, 0.87, swept * 0.42 + scatter * 0.72));
	float berm = (1.0 - smoothstep(0.040, 0.145, abs(furrow - 0.25))) *
		smoothstep(0.34, 0.67, drift * 0.3 + scatter * 0.7);
	float spill = smoothstep(0.43, 0.80, drift * 0.60 + scatter * 0.40);
	vec3 chips = basalt_gravel(p * 9.1);
	float stone = chips.x * mix(0.12, 0.50, 1.0 - lane) * mix(0.47, 1.0, spill);
	color = mix(color, buried_stone.rgb * (0.64 + chips.y * 0.45 + chips.z * 0.24), stone);
	color *= 1.0 - rut * 0.23 + berm * 0.08;

	// Reflected light on the road opposite the two burning ruin pockets.
	float bank_fire = max(1.0 - smoothstep(0.50, 4.80, length((p - vec2(-5.66, 0.40)) * vec2(1.0, 0.74))),
		1.0 - smoothstep(0.35, 4.05, length((p - vec2(3.55, -7.50)) * vec2(1.0, 0.81))));
	float firelight = bank_fire * mix(1.0, 0.30, lane) * (0.64 + 0.28 * scatter + 0.24 * relief);
	float verge = (1.0 - lane) * smoothstep(0.34, 0.76, drift * 0.58 + scatter * 0.42);
	color *= 1.0 - verge * 0.21;
	color += vec3(0.105, 0.048, 0.019) * firelight;
	float deck_face = smoothstep(0.11, 0.78, abs(normal_world.y));
	ALBEDO = color * mix(0.34, 1.0, deck_face);
	EMISSION = vec3(0.198, 0.056, 0.012) * firelight * mix(0.48, 1.0, deck_face);
	ROUGHNESS = mix(0.98, 0.83, stone);
	SPECULAR = 0.14;
	float height = (relief - 1.0) * 0.0028 - rut * 0.008 + berm * 0.005 + stone * 0.012;
	NORMAL = basalt_relief(VERTEX, NORMAL, height);
}
