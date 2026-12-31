shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
// Broken stone under a heavy blow: black cracks with embers cooling inside them. Never red: red floor marks mean danger.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 ink : source_color = vec4(0.02, 0.012, 0.012, 1.0);
uniform vec4 ember : source_color = vec4(1.0, 0.72, 0.34, 1.0);
uniform float t = 0.0;
uniform float seed = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) / 6.28318 + 0.5;
	float wob = texture(noise_tex, vec2(r * 0.9 + seed, a * 0.7)).r - 0.5;
	float spokes = abs(fract(a * 9.0 + wob * 1.6 + seed) - 0.5);
	float reach = 0.45 + texture(noise_tex, vec2(floor(a * 9.0 + wob * 1.6 + seed) * 0.137, seed)).r * 0.8;
	float line = 1.0 - smoothstep(0.012, 0.03, spokes * max(r, 0.12) * (0.55 + r));
	line *= 1.0 - smoothstep(reach - 0.2, reach, r);
	float n = texture(noise_tex, p * 0.8 + seed).r;
	float ringc = 1.0 - smoothstep(0.012, 0.03, abs(r - 0.34 - wob * 0.25));
	ringc *= step(0.46, n);
	float crack = max(line, ringc);
	float scorch = (1.0 - smoothstep(0.1, 0.55, r)) * (0.3 + n * 0.4);
	float hot = clamp(1.0 - t * 2.2, 0.0, 1.0) * (1.0 - smoothstep(0.05, 0.7, r));
	ALBEDO = mix(ink.rgb, ember.rgb * 1.5, crack * hot);
	float grown = step(r, t * 9.0 + 0.1);
	ALPHA = max(crack * 0.92, scorch * 0.55) * grown * (1.0 - smoothstep(0.55, 1.0, t)) * (1.0 - smoothstep(0.9, 1.0, r));
}
