shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, blend_premul_alpha, fog_disabled;
// One long cut, slightly curved. A razor line draws across in two frames and holds; a brushed ink stroke opens out of
// it and dries away, bristle by bristle. The mesh is a strip: x -0.5..0.5, y -1..1.

uniform sampler2D thread_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D stroke_tex : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float fx_now = 0.0;
instance uniform vec4 timing = vec4(0.0, 1.0, 0.0, 0.0); // birth, life, curve, seed
instance uniform vec4 look = vec4(1.0, 1.0, 1.0, 0.0); // core, threads, ink bleed, unused
instance uniform vec4 core_color : source_color = vec4(1.0, 0.92, 0.78, 1.0);
instance uniform vec4 body_color : source_color = vec4(0.86, 0.6, 0.24, 1.0);
instance uniform vec4 ink_color : source_color = vec4(0.09, 0.012, 0.016, 1.0);

varying float v_age;

void vertex() {
	v_age = fx_now - timing.x;
	float x = VERTEX.x * 2.0;
	// The bow of the arc, in strip-heights.
	VERTEX.y += timing.z * (1.0 - x * x);
}

void fragment() {
	float age = v_age;
	float k = clamp(age / max(timing.y, 0.001), 0.0, 1.0);
	float x = UV.x;
	float y = UV.y * 2.0 - 1.0;
	float seed = timing.w;
	// Head sweeps from 0 to 1 in two frames; the tail is eaten from behind late in the life.
	float head = smoothstep(0.0, 0.036, age) * 1.08;
	float tail = smoothstep(0.3, 1.0, k) * 0.55;
	float span = (1.0 - smoothstep(head - 0.08, head, x)) * smoothstep(tail - 0.02, tail + 0.14, x);
	// Needle ends: thickest a little past the middle.
	float taper = pow(clamp(sin(3.14159 * pow(clamp(x, 0.001, 0.999), 0.85)), 0.0, 1.0), 0.8);

	float n = texture(noise_tex, vec2(x * 2.2 + seed, y * 0.35 + seed)).r;
	float thread = texture(thread_tex, vec2(x * 0.9 + seed - age * 0.5, y * 0.42 + 0.5 + seed)).r;
	float fine = texture(thread_tex, vec2(x * 2.1 - seed - age * 0.9, y * 0.9 + seed * 2.0)).r;

	float hold = 1.0 - smoothstep(0.07, 0.3, age);
	float line_w = 0.04 * taper * (0.45 + 0.55 * hold) + 0.001;
	float core = (1.0 - smoothstep(line_w * 0.45, line_w, abs(y))) * (1.0 - smoothstep(0.1, 0.42, age));

	float halo_w = taper * (0.1 + 0.24 * smoothstep(0.02, 0.2, age));
	float halo = (1.0 - smoothstep(0.0, halo_w, abs(y))) * (0.25 + 1.5 * thread * fine);
	halo *= 1.0 - smoothstep(0.08, 0.5, age);

	// Ink: a brushed stroke that opens out of the line and dissolves through the noise. Some cuts run it backwards.
	float bleed_w = 0.16 + 0.84 * (1.0 - exp(-max(age - 0.035, 0.0) * 11.0));
	float sx = fract(seed * 0.5) > 0.5 ? 1.0 - x : x;
	// Heavier below the line than above: ink falls out of a cut, it does not frame it.
	float sy = 0.5 + (y + 0.22 * bleed_w) / max(bleed_w * 1.9, 0.01) + (n - 0.5) * 0.12 * smoothstep(0.1, 0.5, age);
	float inside = step(0.02, sy) * step(sy, 0.98);
	float wet = texture(stroke_tex, vec2(sx, sy * 0.5)).r;
	float dry = texture(stroke_tex, vec2(1.0 - sx, sy * 0.5 + 0.5)).r;
	float ink = max(wet, dry * 0.75) * inside * clamp(taper * 1.5, 0.0, 1.0);
	float gate = smoothstep(0.15, 1.0, k);
	ink *= smoothstep(gate * 0.9 - 0.15, gate * 0.9 + 0.05, n * 0.65 + fine * 0.6);
	ink *= smoothstep(0.03, 0.08, age) * (1.0 - smoothstep(0.75, 1.0, k));

	float ink_a = clamp(ink * look.z * 0.86, 0.0, 0.9) * span;
	float core_a = core * look.x * span;
	float halo_a = clamp(halo * look.y, 0.0, 1.0) * span;
	vec3 col = ink_color.rgb * (0.7 + fine * 0.8) * ink_a;
	// Born pale, cooling to the tint as it thins.
	col = col * (1.0 - core_a) + mix(core_color.rgb * 1.8, body_color.rgb * 1.3, smoothstep(0.05, 0.25, age)) * core_a;
	col += body_color.rgb * halo_a * 1.1 * (1.0 - core_a);
	ALBEDO = col * step(0.0, age);
	ALPHA = clamp(ink_a * (1.0 - core_a) + core_a, 0.0, 1.0) * step(0.0, age);
}
