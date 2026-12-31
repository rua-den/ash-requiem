shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_premul_alpha, fog_disabled;
// Kagari's lash: a band of gold threads that runs round the struck arc and frays away. UV.x along the arc, UV.y from
// the outer (dangerous) edge inward.

uniform sampler2D thread_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float fx_now = 0.0;
instance uniform vec4 timing = vec4(0.0, 1.0, 1.0, 0.0); // birth, life, opacity, seed
instance uniform vec4 core_color : source_color = vec4(1.0, 0.95, 0.8, 1.0);
instance uniform vec4 body_color : source_color = vec4(0.9, 0.64, 0.2, 1.0);

void fragment() {
	float age = fx_now - timing.x;
	float k = clamp(age / max(timing.y, 0.001), 0.0, 1.0);
	float x = UV.x;
	float y = UV.y;
	float seed = timing.w;
	float head = clamp(age / 0.085, 0.0, 1.1);
	float behind = head - x;
	float span = smoothstep(0.0, 0.03, behind) * (1.0 - smoothstep(0.25, 0.85, behind + k * 0.45));
	float thread = texture(thread_tex, vec2(x * 1.3 - age * 1.7 + seed, y * 0.55 + seed)).r;
	float n = texture(noise_tex, vec2(x * 2.4 + seed, y * 0.8)).r;
	float ends = smoothstep(0.0, 0.09, x) * (1.0 - smoothstep(0.91, 1.0, x));
	float edge = smoothstep(0.0, 0.05, y) * (1.0 - smoothstep(0.05, 0.2, y + (n - 0.5) * 0.12));
	float body = (1.0 - smoothstep(0.1, 0.95, y)) * smoothstep(0.0, 0.08, y) * smoothstep(0.12, 0.75, thread + n * 0.35 - k * 0.4);
	float a = clamp(edge * 0.95 + body * 0.65, 0.0, 1.0) * span * ends * timing.z * step(0.0, age) * (1.0 - smoothstep(0.6, 1.0, k));
	float hot = edge * smoothstep(0.35, 0.0, behind);
	vec3 col = mix(body_color.rgb * (0.45 + thread), core_color.rgb * 1.5, hot);
	ALBEDO = col * a;
	ALPHA = a * 0.55;
}
