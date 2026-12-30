shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

#include "res://game/campaign/veyr/terrain/fractured_basalt.gdshaderinc"

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * vec2(0.96, 1.1);
	p.x += 0.16;
	float phase = COLOR.r * 17.0;
	float radial = length(p);
	float angle = atan(p.y, p.x + 0.0001);
	float broken = basalt_weather(p * 20.0 + vec2(phase, TIME * 0.54));
	float swirl = basalt_weather(p * 6.1 + vec2(-TIME * 0.91, phase));
	float surge = sin(radial * 37.0 + angle * 2.0 - TIME * 6.2 + swirl * 3.8);
	float core = 1.0 - smoothstep(0.10, 0.52, radial + (swirl - 0.5) * 0.39);
	float crest = smoothstep(0.27, 0.86, surge * 0.58 + broken * 0.47 + swirl * 0.34);
	float current = (0.48 + 0.52 * smoothstep(-0.30, 0.47, p.x)) * (1.0 - smoothstep(0.24, 0.96, radial));
	float foam = clamp(core * (0.27 + 0.74 * broken) + crest * current, 0.0, 1.0);
	ALBEDO = mix(vec3(0.20, 0.49, 0.49), vec3(0.80, 0.92, 0.90), smoothstep(0.16, 0.70, foam));
	ALPHA = foam * 0.88;
}
