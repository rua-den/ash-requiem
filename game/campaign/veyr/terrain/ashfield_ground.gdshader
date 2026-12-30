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
	float drift = basalt_weather(p * vec2(0.84, 0.43));
	float scatter = basalt_weather(p * vec2(3.63, 2.47));
	float wander = 0.31 * sin(p.y * 0.34) - 0.13 * sin(p.y * 0.78);
	float track_x = UV.x - wander;
	float lane_width = 2.47 + (drift - 0.5) * 1.39 + (scatter - 0.5) * 0.61;
	float verge = smoothstep(lane_width - 0.48, lane_width + 0.83, abs(track_x));
	float streak = basalt_weather(vec2(track_x * 2.8, p.y * 0.63));
	float sweep = smoothstep(0.41, 0.73, drift * 0.47 + streak * 0.42 + scatter * 0.24);
	float ash = clamp(verge * (0.41 + 0.53 * sweep) + 0.24 * sweep, 0.0, 1.0);

	vec3 detail = ground_detail(p / 1.35, vec2(0.0, 0.0), vec3(0.383, 0.314, 0.262));
	float relief = dot(detail, vec3(0.2126, 0.7152, 0.0722));
	float grit = basalt_grit(p);
	vec3 color = mix(lane_color.rgb, shoulder_color.rgb, ash);
	color *= 0.94 + 0.14 * scatter + 0.36 * grit;
	color *= mix(1.0, clamp(relief, 0.54, 1.42), 0.31 + verge * 0.11);

	// The wheels follow the cut bed. Smaller dragged edges peter out before the fork.
	float run = track_x + 0.12 * sin(p.y * 0.71);
	float rut = max(basalt_wheel_score(p, run, -1.24, 0.36), basalt_wheel_score(p, run, 0.88, 0.29));
	float berm = max(basalt_wheel_score(p, run, -1.53, 0.12), basalt_wheel_score(p, run, 1.16, 0.15));
	vec2 broken = basalt_fracture(p * vec2(1.72, 1.16) + (scatter - 0.5) * 0.10);
	vec2 split = basalt_chips(broken);
	float crust = (0.30 + verge * 0.67) * smoothstep(0.40, 0.67, drift * 0.45 + scatter * 0.37 + broken.y * 0.29);
	vec3 chips = basalt_gravel(p * 8.1);
	float stone = chips.x * mix(0.18, 0.46, verge) * (0.68 + 0.32 * sweep);
	color = mix(color, buried_stone.rgb * (0.57 + chips.y * 0.66 + chips.z * 0.36), stone);
	color *= 1.0 - rut * 0.28 + berm * 0.12 - split.x * crust * 0.43 + split.y * crust * 0.20;

	// Reflected light on the road opposite the two burning ruin pockets.
	float bank_fire = max(1.0 - smoothstep(0.50, 4.80, length((p - vec2(-5.66, 0.40)) * vec2(1.0, 0.74))),
		1.0 - smoothstep(0.35, 4.05, length((p - vec2(3.55, -7.50)) * vec2(1.0, 0.81))));
	float firelight = bank_fire * mix(0.30, 1.0, verge) * (0.64 + 0.28 * scatter + 0.24 * relief);
	color += vec3(0.105, 0.048, 0.019) * firelight;
	float deck_face = smoothstep(0.11, 0.78, abs(normal_world.y));
	ALBEDO = color * mix(0.34, 1.0, deck_face);
	EMISSION = vec3(0.198, 0.056, 0.012) * firelight * mix(0.48, 1.0, deck_face);
	ROUGHNESS = mix(0.98, 0.83, stone);
	SPECULAR = 0.14;
	float height = grit * 0.00075 + (relief - 1.0) * 0.0014 - rut * 0.003
		+ berm * 0.003 + stone * 0.0015 - crust * split.x * 0.003;
	NORMAL = basalt_relief(VERTEX, NORMAL, height);
}
