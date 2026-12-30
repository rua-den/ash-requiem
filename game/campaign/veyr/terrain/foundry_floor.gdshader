shader_type spatial;
render_mode diffuse_burley;

#include "res://game/campaign/veyr/terrain/fractured_basalt.gdshaderinc"
#include "res://game/campaign/surfaces/ground_detail.gdshaderinc"

uniform float hammer_center_x = 0.0;
varying vec2 metres;

void vertex() {
	metres = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = basalt_strata(metres);
	float tumble = basalt_weather(p * vec2(0.84, 0.50));
	float cinder = basalt_weather(p * vec2(2.55, 3.88));
	float edge = UV.y - abs(UV.x);
	float shoulder = 1.0 - smoothstep(0.21, 1.79, edge + (cinder - 0.5) * 0.48);

	vec3 detail = ground_detail(metres / 1.37, vec2(0.0, 0.0), vec3(0.383, 0.314, 0.262));
	float relief = dot(detail, vec3(0.2126, 0.7152, 0.0722));
	float packed = basalt_grit(metres);
	float wind = basalt_weather(vec2(UV.x * 2.4, metres.y * 0.41));
	float soot = smoothstep(0.39, 0.81, wind * 0.43 + tumble * 0.35 + shoulder * 0.42);
	vec3 earth = vec3(0.277, 0.229, 0.203);
	vec3 clinker = vec3(0.152, 0.133, 0.123);
	vec3 color = mix(earth, clinker, soot * 0.64);

	// The casting truck swung away from the waterwheel towards the cold runnels.
	float path = UV.x + 0.72 + 1.05 * sin((metres.y + 3.0) * 0.28);
	float drag = max(basalt_wheel_score(metres, path, -0.83, 0.31),
		basalt_wheel_score(metres, path, 0.73, 0.26));
	float scuff = basalt_wheel_score(metres, path, 1.06, 0.17);
	vec3 chips = basalt_gravel(metres * 9.6);
	vec2 fracture = basalt_fracture(p * vec2(1.20, 1.78) + (cinder - 0.5) * 0.18);
	vec2 split = basalt_chips(fracture);
	float scale_edge = smoothstep(0.43, 0.78, shoulder * 0.34 + tumble * 0.45 + fracture.y * 0.36);
	float spall = smoothstep(0.57, 0.77, tumble * 0.43 + shoulder * 0.31 + fracture.y * 0.32 + cinder * 0.13);
	vec3 clinker_scale = mix(clinker, vec3(0.327, 0.291, 0.244), fracture.y);
	color = mix(color, clinker_scale, spall * 0.67);
	color *= 1.0 - drag * 0.23 + scuff * 0.092 + packed * 0.51;
	color *= 1.0 - scale_edge * split.x * 0.32 + scale_edge * split.y * 0.19;
	color = mix(color, vec3(0.292, 0.268, 0.231) * (0.63 + chips.y * 0.56), chips.x * (0.23 + 0.48 * shoulder));

	// Heat follows the chasm, with a matte apron under the hammer warning.
	float hot_span = smoothstep(-29.0, -23.0, metres.y) * (1.0 - smoothstep(-9.4, -6.6, metres.y));
	float heat_room = smoothstep(-0.43, 0.63, UV.x);
	float rivulet = 1.0 - smoothstep(0.034, 0.14, abs(edge - 0.31 - (cinder - 0.5) * 0.48));
	float heat = hot_span * heat_room * shoulder * smoothstep(0.29, 0.71, tumble * 0.56 + cinder * 0.44);
	float ember = heat * rivulet * 0.69;
	float hammer = (1.0 - smoothstep(1.68, 2.0, abs(metres.x - hammer_center_x))) *
		smoothstep(-19.7, -18.8, metres.y) * (1.0 - smoothstep(-13.3, -12.3, metres.y));
	// The inner lip picks up a soft bounce from the furnace and slag below the apron.
	float furnace = 1.0 - smoothstep(1.3, 7.0, length((metres - vec2(6.40, -15.5)) * vec2(1.1, 0.61)));
	float bounce = furnace * heat_room * (0.38 + 0.62 * shoulder) * (0.78 + 0.22 * relief);
	float scale_bed = shoulder * smoothstep(0.32, 0.73, tumble * 0.59 + cinder * 0.41);
	color *= 1.0 - scale_bed * 0.24;
	vec3 surface = mix(color, clinker, hammer * 0.27);
	vec3 pigment = mix(vec3(relief), detail, 0.22);
	ALBEDO = surface * mix(vec3(1.0), pigment, mix(0.26, 0.18, hammer))
		+ vec3(0.172, 0.069, 0.022) * heat + vec3(0.081, 0.034, 0.013) * bounce;
	EMISSION = vec3(0.020, 0.012, 0.010) * (0.83 - 0.51 * soot)
		+ vec3(0.69, 0.205, 0.045) * ember + vec3(0.39, 0.117, 0.022) * bounce;
	ROUGHNESS = mix(0.93, 0.72, smoothstep(0.62, 1.30, relief) * (1.0 - hammer));
	SPECULAR = 0.23;
	NORMAL = basalt_relief(VERTEX, NORMAL, packed * 0.0016 + (relief - 1.0) * 0.002 - drag * 0.002
		- scale_edge * split.x * (0.003 + spall * 0.006));
}
