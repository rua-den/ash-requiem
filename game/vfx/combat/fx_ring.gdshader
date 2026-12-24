shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
// A shock ring on a quad: it races out, thins and breaks into ash.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 edge : source_color = vec4(1.0, 0.93, 0.78, 1.0);
uniform vec4 ink : source_color = vec4(0.04, 0.02, 0.02, 1.0);
uniform float t = 0.0;
uniform float seed = 0.0;
uniform float width = 0.14;
uniform float boost = 1.2;
uniform float strength = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) / 6.28318;
	float n = texture(noise_tex, vec2(a * 3.0 + seed, r * 0.6 + seed)).r;
	float grow = 1.0 - pow(1.0 - t, 3.0);
	float radius = mix(0.12, 0.92, grow) + (n - 0.5) * 0.07;
	float w = width * (1.0 - t * 0.75);
	float lead = 1.0 - smoothstep(w * 0.25, w * 0.55, abs(r - radius));
	float wake = (1.0 - smoothstep(0.0, w * 2.6, radius - r)) * step(r, radius);
	float torn = smoothstep(t * 0.9 - 0.25, t * 0.9, n);
	ALBEDO = mix(ink.rgb, edge.rgb * boost, lead);
	ALPHA = max(lead, wake * 0.55) * torn * (1.0 - smoothstep(0.6, 1.0, t)) * strength;
}
