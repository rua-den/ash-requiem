shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, blend_mix;
// One brush stroke along UV.x: black ink body, an ivory cutting edge and a red bleed. It draws itself in, then tears away.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 ink : source_color = vec4(0.03, 0.015, 0.02, 1.0);
uniform vec4 edge : source_color = vec4(1.0, 0.95, 0.82, 1.0);
uniform vec4 bleed : source_color = vec4(0.62, 0.03, 0.05, 1.0);
uniform float t = 0.0;
uniform float seed = 0.0;
uniform float ink_width = 1.0;
uniform float boost = 1.35;
uniform float opacity = 1.0;
uniform float lean = 0.0; // pushes the bright edge to one side: a crescent cuts with its rim
uniform float weight = 1.0; // thickness of the bright edge

void fragment() {
	float x = UV.x;
	float y = UV.y - 0.5;
	float head = clamp(t / 0.16, 0.0, 1.0) * 1.05;
	float tail = smoothstep(0.45, 1.0, t);
	float along = clamp((x - tail * 0.8) / max(head - tail * 0.8, 0.001), 0.0, 1.0);
	float span = step(x, head) * step(tail * 0.8, x);
	float body = sin(3.14159 * clamp(along, 0.02, 0.98));
	float thick = 0.5 * body * (1.0 - smoothstep(0.3, 1.0, t) * 0.7);
	float n = texture(noise_tex, vec2(x * 1.7 + seed, UV.y * 2.3 + seed)).r;
	// Bristles: fine grain drawn along the stroke, so the edge is ragged and the tail runs dry.
	float bristle = texture(noise_tex, vec2(x * 0.45 + seed, UV.y * 9.0)).r;
	float d = abs(y + (n - 0.5) * 0.09);
	float outer = 1.0 - smoothstep(thick * 0.6, thick * (0.72 + bristle * 0.6), d);
	outer *= 1.0 - smoothstep(0.55, 0.62, bristle) * smoothstep(thick * 0.45, thick * 0.7, d) * 0.85;
	float core = 1.0 - smoothstep(thick * 0.10 * weight, thick * 0.24 * weight, abs(y + lean * thick + (n - 0.5) * 0.09));
	float black = 1.0 - smoothstep(thick * 0.42 * ink_width, thick * (0.5 + bristle * 0.3) * ink_width, d);
	vec3 col = bleed.rgb;
	col = mix(col, ink.rgb, black);
	col = mix(col, edge.rgb * boost, core);
	float torn = smoothstep(t * 1.5 - 0.95, t * 1.5 - 0.75, n);
	ALBEDO = col;
	ALPHA = outer * span * torn * (1.0 - smoothstep(0.78, 1.0, t)) * opacity;
}
