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
	float slide = basalt_weather(bands * vec2(0.75, 0.36));
	float stria = basalt_weather(bands * vec2(11.3, 1.6) + vec2(slide * 0.94, 0.0));
	float edge = UV.y > 1.0 ? UV.y - abs(UV.x) : 1.5;
	float wash = 1.0 - smoothstep(0.11, 1.32, edge + (slide - 0.5) * 1.05);
	float pool = smoothstep(0.31, 0.70, slide * 0.43 + wash * 0.37 + stria * 0.22);

	vec3 riven = ground_detail(bands / 1.74, vec2(1.0, 2.0), vec3(0.343, 0.341, 0.340));
	vec3 detail = ground_detail(p / 3.21, vec2(1.0, 0.0), vec3(0.188, 0.201, 0.209));
	float relief = dot(mix(riven, detail, 0.67), vec3(0.2126, 0.7152, 0.0722));
	float grit = basalt_grit(p);
	vec2 fracture = basalt_fracture(bands * vec2(0.80, 1.18) + stria * 0.105);
	vec2 cleavage = basalt_chips(fracture);
	float split = smoothstep(0.25, 0.83, slide * 0.39 + stria * 0.28 + fracture.y * 0.38);
	float slick = pool * (0.63 + 0.37 * stria);
	vec3 color = mix(vec3(0.135, 0.145, 0.161), vec3(0.067, 0.126, 0.120), wash * 0.66);
	color = mix(color, vec3(0.066, 0.091, 0.111), slick * 0.49);
	color *= 0.84 + 0.14 * stria + 0.23 * grit - cleavage.x * split * 0.41 + cleavage.y * split * 0.23;
	if (deck) {
		color *= vec3(1.37, 1.25, 1.23);
	} else {
		color = mix(color, mix(stone_color.rgb, deposit_color.rgb, 0.47) * 0.38, 0.42);
	}
	ALBEDO = color * mix(vec3(1.0), min(vec3(1.48), mix(vec3(relief), detail, 0.26)), 0.67);
	EMISSION = vec3(0.009, 0.014, 0.020) * (0.76 + 0.59 * slick) * (deck ? 1.0 : 0.33);
	ROUGHNESS = mix(0.88, 0.41, slick);
	SPECULAR = mix(0.17, 0.36, slick);
	float height = (relief - 1.0) * 0.005 + (stria - 0.5) * 0.0015 + grit * 0.0006;
	NORMAL = basalt_relief(VERTEX, NORMAL, height + split * (cleavage.y * 0.007 - cleavage.x * 0.005));
}
