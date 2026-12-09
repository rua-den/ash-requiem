shader_type spatial;
// Scorched ember mark left on the floor where an enemy turned to ash.
render_mode unshaded, depth_draw_never, cull_disabled, fog_disabled;

uniform float fade = 1.0;
uniform float time_offset = 0.0;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1, 0)), f.x), mix(hash12(i + vec2(0, 1)), hash12(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 c = UV - vec2(0.5);
	float r = length(c) * 2.0;
	float n = vnoise(UV * 9.0 + vec2(time_offset));
	float body = 1.0 - smoothstep(0.35, 0.95, r + (n - 0.5) * 0.45);
	float core = 1.0 - smoothstep(0.0, 0.55, r + (n - 0.5) * 0.5);
	float flicker = 0.75 + 0.25 * sin(TIME * 9.0 + n * 12.0);
	vec3 ash = vec3(0.09, 0.085, 0.08);
	vec3 ember = vec3(1.0, 0.38, 0.05) * (1.6 * flicker);
	ALBEDO = mix(ash, ember, core * core * fade);
	ALPHA = body * (0.35 + 0.6 * fade) * clamp(fade * 2.5, 0.0, 1.0);
}
