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
	float drift = basalt_weather(p * vec2(0.57, 0.39));
	float scatter = basalt_weather(p * vec2(2.53, 1.87));
	float wander = 0.43 * sin(p.y * 0.32) - 0.27 * sin(p.y * 0.71);
	float track_x = UV.x - wander;
	float lane_width = 3.05 + (drift - 0.5) * 1.89 + (scatter - 0.5) * 0.74;
	float lane = 1.0 - smoothstep(lane_width - 0.67, lane_width + 0.82, abs(track_x));
	float ledges = (1.0 - lane) * smoothstep(0.31, 0.72, drift * 0.7 + scatter * 0.3);

	vec3 dirt = mix(shoulder_color.rgb, lane_color.rgb, lane);
	vec3 detail = ground_detail(p / 3.4, vec2(0.0, 0.0), vec3(0.383, 0.314, 0.262));
	float relief = dot(detail, vec3(0.2126, 0.7152, 0.0722));
	vec3 pigment = mix(vec3(relief), detail, 0.27);
	vec3 color = mix(dirt, buried_stone.rgb, ledges * 0.58) * mix(vec3(1.0), pigment, mix(0.76, 0.57, lane));
	color *= 0.82 + 0.27 * drift + 0.09 * scatter;

	// Cart traffic follows the camber, with the lighter side on the rut berm.
	float swept = basalt_weather(vec2(12.4, p.y * 0.59));
	float furrow = abs(abs(track_x + 0.48) - (0.95 + 0.13 * drift));
	float rut = (1.0 - smoothstep(0.042, 0.24, furrow)) * (0.24 + 0.76 * smoothstep(0.30, 0.69, swept));
	float berm = (1.0 - smoothstep(0.041, 0.105, abs(furrow - 0.23))) * swept;
	color *= 1.0 - rut * 0.19 + berm * 0.062;

	ALBEDO = color * mix(0.40, 1.0, smoothstep(0.1, 0.75, abs(normal_world.y)));
	ROUGHNESS = mix(0.98, 0.81, smoothstep(0.75, 1.28, relief) * (1.0 - lane * 0.5));
	SPECULAR = 0.14;
	NORMAL = basalt_relief(VERTEX, NORMAL, (relief - 1.0) * mix(0.011, 0.007, lane) - rut * 0.006);
}
