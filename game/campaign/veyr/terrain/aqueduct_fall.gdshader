shader_type spatial;
render_mode unshaded, cull_disabled;

#include "res://game/campaign/veyr/terrain/fractured_basalt.gdshaderinc"

void fragment() {
	float phase = COLOR.r * 29.0;
	float tall = COLOR.g;
	float speed = mix(0.88, 2.1, tall);
	vec2 advect = vec2(0.0, -TIME * speed);
	float lengthwise = mix(5.0, 15.0, tall);
	vec2 flow = vec2(UV.x * 9.0 + phase, UV.y * lengthwise) + advect;
	float folds = basalt_weather(flow * vec2(0.57, 0.47));
	float streak = basalt_weather(flow * vec2(2.24, 0.73) + vec2(folds * 1.65, 0.0));
	float breaking = basalt_weather(flow * vec2(4.3, 1.34) + vec2(streak * 2.13, 1.7));
	float apron = smoothstep(0.43, 1.0, UV.y);
	float edge = abs(UV.x - 0.5) * 2.0 + (breaking - 0.53) * 0.56;
	float thinned = smoothstep(0.57, 1.0, edge);
	if (edge > 0.98 || streak + breaking * 0.44 < thinned * 0.51) {
		discard;
	}
	float aerated = smoothstep(0.18, 0.85, folds * 0.17 + streak * 0.47 + breaking * 0.36 + apron * 0.16);
	float gleam = smoothstep(0.69, 0.89, streak * 0.63 + breaking * 0.37);
	vec3 body = mix(vec3(0.085, 0.245, 0.257), vec3(0.75, 0.84, 0.83), aerated);
	// Recessed weir spills keep the cool shadow under the apron while narrow foaming strands still catch light.
	float shadow = COLOR.b * (1.0 - smoothstep(0.14, 0.94, UV.y));
	body = mix(body, body * vec3(0.30, 0.47, 0.52), shadow * (1.0 - 0.48 * gleam));
	ALBEDO = body + vec3(0.20, 0.16, 0.15) * gleam;
}
