shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://game/campaign/veyr/terrain/fractured_basalt.gdshaderinc"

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
	float scuff = basalt_weather(bands * vec2(1.84, 3.47));
	float grain = basalt_weather(bands * vec2(12.4, 20.1));
	vec2 bowed = vec2(bands.x + sin(bands.y * 0.7) * 0.61, bands.y + sin(bands.x * 0.76) * 0.36);
	vec2 fissures = bowed + vec2(slide - 0.5, scuff - 0.5) * 0.53;
	vec2 plate = basalt_fracture(fissures * vec2(0.58, 0.86));
	vec2 cracks = basalt_chips(plate);
	float fissure = cracks.x * (0.11 + 0.89 * smoothstep(0.27, 0.76, slide * 0.61 + scuff * 0.39));
	float lip = cracks.y * (0.57 + 0.43 * slide);

	// Long cleavage lines remain where the old flow polished the tops.
	float cleavage_at = bowed.y * 9.1 + slide * 2.3 + scuff * 0.86;
	float cleavage_dist = abs(fract(cleavage_at) - 0.5);
	float stria = (1.0 - smoothstep(0.038, 0.073 + min(fwidth(cleavage_at) * 0.35, 0.16), cleavage_dist));
	stria *= smoothstep(0.25, 0.72, basalt_weather(bands * vec2(1.1, 5.0)));
	float edge = UV.y > 1.0 ? UV.y - abs(UV.x) : 1.5;
	float wash = (1.0 - smoothstep(0.12, 1.22, edge + (scuff - 0.5) * 0.77));
	float wet = smoothstep(0.51, 0.78, slide * 0.46 + scuff * 0.21 + plate.y * 0.23 + wash * 0.34);
	vec3 basal = mix(vec3(0.107, 0.111, 0.126), vec3(0.160, 0.168, 0.181), plate.y);
	basal *= 0.71 + 0.39 * slide + 0.25 * grain - 0.54 * fissure + 0.32 * lip + 0.13 * stria;
	vec3 chip = basalt_gravel(bands * vec2(5.6, 9.1));
	basal = mix(basal, vec3(0.14, 0.15, 0.16) * (0.44 + 0.83 * chip.y), chip.x * 0.47);
	vec3 mineral = mix(vec3(0.050, 0.105, 0.107), vec3(0.152, 0.176, 0.156), scuff);
	float scale = smoothstep(0.49, 0.77, scuff * 0.51 + grain * 0.19 + wash * 0.42);
	vec3 color = mix(basal, mineral, scale * (0.24 + 0.61 * wash));
	color = mix(color, vec3(0.026, 0.066, 0.071), wet * 0.38);
	if (!deck) {
		color = mix(color, mix(stone_color.rgb, deposit_color.rgb, 0.47) * 0.38, 0.42);
	}
	ALBEDO = color;
	EMISSION = (vec3(0.026, 0.035, 0.046) + vec3(0.070, 0.109, 0.131) * wet) *
		(0.21 + 0.42 * stria + 0.41 * lip) * (deck ? 1.0 : 0.33);
	ROUGHNESS = mix(0.82, 0.32, wet);
	SPECULAR = mix(0.22, 0.46, wet);
	float height = grain * 0.0015 + stria * 0.0012 + chip.x * 0.0028 - fissure * 0.010;
	NORMAL = basalt_relief(VERTEX, NORMAL, height);
}
