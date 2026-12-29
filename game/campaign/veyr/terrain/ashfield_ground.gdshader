shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://game/campaign/veyr/terrain/fractured_basalt.gdshaderinc"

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
	float drift = basalt_weather(p * vec2(0.57, 0.39));
	float scatter = basalt_weather(p * vec2(2.53, 1.87));
	float fines = basalt_weather(p * vec2(22.1, 16.9));
	float wander = 0.43 * sin(p.y * 0.32) - 0.27 * sin(p.y * 0.71);
	float track_x = UV.x - wander;
	float lane_width = 3.05 + (drift - 0.5) * 1.89 + (scatter - 0.5) * 0.74;
	float lane = 1.0 - smoothstep(lane_width - 0.67, lane_width + 0.82, abs(track_x));
	float silt = smoothstep(0.29, 0.76, scatter * 0.58 + drift * 0.42);

	vec2 seams = basalt_strata(p + vec2(drift, scatter) * 0.27);
	vec2 plate = basalt_fracture(seams * vec2(1.12, 0.69));
	vec2 broken = basalt_chips(plate);
	vec3 stone = buried_stone.rgb * (0.63 + plate.y * 0.27 + scatter * 0.19);
	stone *= 1.0 - broken.x * 0.35 + broken.y * 0.20;
	vec3 dirt = mix(shoulder_color.rgb, lane_color.rgb, lane);
	dirt *= 0.82 + 0.20 * silt + 0.12 * fines;
	float scoured = smoothstep(0.59, 0.81, 0.48 * plate.y + drift * 0.39 + scatter * 0.22);
	float loose_ash = 0.12 + silt * 0.17;
	float ledges = clamp((1.0 - lane) * (0.44 + 0.46 * silt) + 0.48 * scoured - loose_ash, 0.0, 0.92);
	vec3 color = mix(dirt, stone, ledges);

	// Cart traffic follows the camber. Thin parallel scratches open into
	// shoulder fans as the ash thins, with the lighter side on the rut berm.
	float swept = basalt_weather(vec2(12.4, p.y * 0.59));
	float furrow = abs(abs(track_x + 0.48) - (0.95 + 0.13 * drift));
	float rut = (1.0 - smoothstep(0.042, 0.24, furrow)) * (0.24 + 0.76 * smoothstep(0.30, 0.69, swept + (scatter - 0.5) * 0.43));
	float berm = (1.0 - smoothstep(0.041, 0.105, abs(furrow - 0.23))) * swept;
	float scrape = basalt_weather(vec2(track_x * 16.8, p.y * 1.58));
	color *= 1.0 - rut * (0.15 + 0.17 * scrape) + berm * 0.062;

	vec3 gravel = basalt_gravel(seams * vec2(3.7, 5.2));
	vec3 chips = basalt_gravel(p * vec2(10.1, 8.9) + 0.37);
	float gravel_cover = gravel.x * mix(0.72, 0.28, lane) * (0.41 + 0.59 * scatter);
	vec3 chip_color = buried_stone.rgb * (0.72 + gravel.z * 0.43 + gravel.y * 0.24);
	color = mix(color, chip_color, gravel_cover);
	color = mix(color, dirt * (0.74 + chips.y * 0.40), chips.x * 0.29);
	ALBEDO = color * mix(0.40, 1.0, smoothstep(0.1, 0.75, abs(normal_world.y)));
	ROUGHNESS = 0.95;
	SPECULAR = 0.14;
	float height = fines * 0.0007 + gravel_cover * 0.0022 + chips.x * 0.0005
		- rut * 0.006 - ledges * broken.x * 0.004;
	NORMAL = basalt_relief(VERTEX, NORMAL, height);
}
