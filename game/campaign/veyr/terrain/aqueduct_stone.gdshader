shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://game/campaign/veyr/terrain/fractured_basalt.gdshaderinc"
#include "res://game/campaign/surfaces/ground_detail.gdshaderinc"

uniform vec4 stone_color : source_color = vec4(0.38, 0.46, 0.43, 1.0);
uniform vec4 deposit_color : source_color = vec4(0.25, 0.28, 0.22, 1.0);
varying vec3 world_at;
varying vec3 world_normal;

void vertex() {
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 face = abs(normalize(world_normal));
	bool deck = face.y > 0.62;
	vec2 p = deck ? world_at.xz : vec2(face.x > face.z ? world_at.z : world_at.x, world_at.y);
	vec2 bands = basalt_strata(p);
	float slide = basalt_weather(bands * vec2(0.46, 0.75));
	float edge = UV.y > 1.0 ? UV.y - abs(UV.x) : 1.5;
	float wash = 1.0 - smoothstep(0.12, 1.22, edge + (slide - 0.5) * 0.77);

	vec3 detail = ground_detail(p / 3.5, vec2(1.0, 0.0), vec3(0.188, 0.201, 0.209));
	float relief = dot(detail, vec3(0.2126, 0.7152, 0.0722));
	float wet = smoothstep(0.61, 0.92, slide * 0.44 + (1.0 - relief) * 0.46 + wash * 0.42 + 0.35);
	vec3 color = mix(vec3(0.105, 0.116, 0.124), vec3(0.078, 0.126, 0.116), wash * 0.65);
	color = mix(color, vec3(0.044, 0.076, 0.086), wet * 0.38);
	if (!deck) {
		color = mix(color, mix(stone_color.rgb, deposit_color.rgb, 0.47) * 0.38, 0.42);
	}
	vec3 pigment = mix(vec3(relief), detail, 0.31);
	ALBEDO = color * mix(vec3(1.0), pigment, 0.86);
	EMISSION = vec3(0.013, 0.021, 0.029) * (0.63 + 0.66 * wet) * (deck ? 1.0 : 0.33);
	ROUGHNESS = mix(0.89, 0.56, wet);
	SPECULAR = mix(0.19, 0.34, wet);
	NORMAL = basalt_relief(VERTEX, NORMAL, (relief - 1.0) * 0.012);
}
