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
	float tumble = basalt_weather(p * vec2(0.44, 0.68));
	float cinder = basalt_weather(p * vec2(2.55, 3.88));
	float edge = UV.y - abs(UV.x);
	float shoulder = 1.0 - smoothstep(0.21, 1.79, edge + (cinder - 0.5) * 0.48);

	vec3 detail = ground_detail(metres / 1.95, vec2(2.0, 0.0), vec3(0.357, 0.263, 0.225));
	float relief = dot(detail, vec3(0.2126, 0.7152, 0.0722));
	float soot = smoothstep(0.33, 0.80, tumble * 0.65 + shoulder * 0.35);
	vec3 earth = vec3(0.295, 0.248, 0.219);
	vec3 clinker = vec3(0.147, 0.134, 0.124);
	vec3 color = mix(earth, clinker, soot * 0.64);

	// Repeated casting runs scored a pair of broken tracks through the clinker.
	float path = UV.x + 0.63 + 0.88 * sin((metres.y + 1.9) * 0.23);
	float scoring = abs(abs(path) - 0.68);
	float drag = 1.0 - smoothstep(0.044, 0.22, scoring);
	float scoring_break = smoothstep(0.39, 0.77, tumble * 0.75 + cinder * 0.37);
	float edge_rocks = basalt_gravel(metres * 8.2).x;
	color *= 1.0 - scoring_break * drag * 0.15;
	color = mix(color, vec3(0.288, 0.265, 0.238), edge_rocks * (0.07 + 0.35 * shoulder));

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
	ALBEDO = surface * mix(vec3(1.0), pigment, mix(0.57, 0.38, hammer))
		+ vec3(0.125, 0.052, 0.018) * heat + vec3(0.081, 0.034, 0.013) * bounce;
	EMISSION = vec3(0.020, 0.012, 0.010) * (0.83 - 0.51 * soot)
		+ vec3(0.69, 0.205, 0.045) * ember + vec3(0.30, 0.085, 0.016) * bounce;
	ROUGHNESS = mix(0.93, 0.72, smoothstep(0.62, 1.30, relief) * (1.0 - hammer));
	SPECULAR = 0.23;
	NORMAL = basalt_relief(VERTEX, NORMAL, (relief - 1.0) * 0.0063 - drag * scoring_break * 0.0030);
}
