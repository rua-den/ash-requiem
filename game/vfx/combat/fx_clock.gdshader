shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
// Kagari's stopped hour on the floor: thin gold circles, twelve marks and two hands that sweep round, then stand still.
// Faint on purpose: it must never cover a red warning.

uniform vec4 gold : source_color = vec4(1.0, 0.82, 0.4, 1.0);
uniform float turn = 0.0;
uniform float strength = 0.0;

float spoke(vec2 p, float angle, float len, float width) {
	vec2 d = vec2(cos(angle), sin(angle));
	float along = dot(p, d);
	float off = abs(p.x * d.y - p.y * d.x);
	return (1.0 - smoothstep(width * (1.0 - along / len * 0.7), width * 1.6, off)) * step(0.06, along) * step(along, len);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float rings = (1.0 - smoothstep(0.004, 0.012, abs(r - 0.93))) + (1.0 - smoothstep(0.003, 0.008, abs(r - 0.72)));
	float hour = abs(fract(a / 6.28318 * 12.0 + 0.5) - 0.5) * 6.28318 / 12.0 * r;
	float marks = (1.0 - smoothstep(0.012, 0.022, hour)) * step(0.74, r) * step(r, 0.9);
	float tick = abs(fract(a / 6.28318 * 60.0 + 0.5) - 0.5) * 6.28318 / 60.0 * r;
	marks += (1.0 - smoothstep(0.003, 0.008, tick)) * step(0.87, r) * step(r, 0.91);
	float hands = spoke(p, turn - 1.5708, 0.66, 0.018) + spoke(p, turn * 0.083 + 0.6, 0.46, 0.028);
	ALBEDO = gold.rgb * 1.25;
	ALPHA = clamp(rings + marks + hands * 0.8, 0.0, 1.0) * strength;
}
