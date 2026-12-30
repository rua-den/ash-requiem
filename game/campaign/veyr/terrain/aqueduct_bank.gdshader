shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://game/campaign/veyr/terrain/fractured_basalt.gdshaderinc"
#include "res://game/campaign/surfaces/ground_detail.gdshaderinc"

varying vec3 at;
varying vec3 normal_world;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_world = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 face = abs(normal_world);
	bool cap = face.y > 0.69;
	vec2 p = cap ? basalt_strata(at.xz) : vec2(at.z + at.x * 0.54, at.y);
	float streak = basalt_weather(p * vec2(1.67, 0.48));
	float stain = basalt_weather(p * vec2(4.8, 2.23));
	float tidal = 1.0 - smoothstep(-2.60, -1.85, at.y + 0.33 * streak);
	float split = basalt_weather(vec2(p.x * 3.8, p.y * 0.76 + stain * 0.27));
	vec3 grain = ground_detail(p / 2.8, vec2(1.0, 0.0), vec3(0.188, 0.201, 0.209));
	float relief = dot(grain, vec3(0.2126, 0.7152, 0.0722));
	float oxide = smoothstep(0.59, 0.88, streak * 0.58 + stain * 0.48);
	vec3 pigment = mix(COLOR.rgb, vec3(0.28, 0.19, 0.13), oxide * 0.41);
	pigment *= mix(vec3(1.0), vec3(0.66, 0.84, 0.83), tidal);
	ALBEDO = pigment * (0.18 + relief * 0.24 + split * 0.12);
	ROUGHNESS = mix(0.92, 0.56, tidal * (0.44 + stain * 0.49));
	SPECULAR = 0.19 + tidal * 0.17;
	NORMAL = basalt_relief(VERTEX, NORMAL, (relief - 1.0) * 0.022 + split * 0.012);
}
