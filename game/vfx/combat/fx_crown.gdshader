shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, blend_add;
// A crown of needle sparks around a point of impact, with a small white heart.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 edge : source_color = vec4(1.0, 0.86, 0.45, 1.0);
uniform float t = 0.0;
uniform float seed = 0.0;
uniform float spikes = 14.0;
uniform float boost = 1.8;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) / 6.28318 + 0.5;
	float id = floor(a * spikes);
	float f = abs(fract(a * spikes) - 0.5) * 6.28318 / spikes * r;
	float len = 0.45 + texture(noise_tex, vec2(id * 0.173 + seed, seed * 0.31)).r * 0.75;
	float grow = 1.0 - pow(1.0 - t, 4.0);
	float outer = len * mix(0.35, 1.0, grow);
	float inner = mix(0.05, 0.8, t) * outer;
	float along = clamp((r - inner) / max(outer - inner, 0.001), 0.0, 1.0);
	float needle = 1.0 - smoothstep(0.0, 0.05 * sin(3.14159 * along) + 0.001, f);
	needle *= step(inner, r) * step(r, outer);
	float heart = (1.0 - smoothstep(0.0, 0.34, r)) * (1.0 - smoothstep(0.0, 0.35, t));
	ALBEDO = mix(edge.rgb, vec3(1.0), heart) * boost;
	ALPHA = clamp(needle + heart * heart, 0.0, 1.0) * (1.0 - smoothstep(0.55, 1.0, t));
}
