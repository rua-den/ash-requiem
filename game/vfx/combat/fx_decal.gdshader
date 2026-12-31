shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_premul_alpha, fog_disabled;
// What a heavy blow leaves in the floor: dark scorch, cracks that run outward, and embers inside them that cool over
// about a second. Never red and never an outline: red floor marks mean danger.

uniform sampler2D sheet : filter_linear_mipmap, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 ember : source_color = vec3(0.95, 0.52, 0.16);
uniform float fx_now = 0.0;
instance uniform vec4 timing = vec4(0.0, 1.0, 1.0, 0.0); // birth, life, glow, variant
instance uniform vec4 marks = vec4(1.0, 1.0, 0.0, 0.0); // scorch, cracks
instance uniform vec4 tint : source_color = vec4(0.1, 0.07, 0.06, 1.0);

void fragment() {
	float age = fx_now - timing.x;
	float k = clamp(age / max(timing.y, 0.001), 0.0, 1.0);
	vec2 cell = vec2(mod(timing.w, 2.0), floor(timing.w / 2.0));
	vec3 t = texture(sheet, (cell + clamp(UV, vec2(0.002), vec2(0.998))) * 0.5).rgb;
	float n = texture(noise_tex, UV * 1.7).r;
	float r = length(UV * 2.0 - 1.0);
	float grown = 1.0 - smoothstep(0.0, 0.14, r - age * 9.0);
	float fade = 1.0 - smoothstep(0.55, 1.0, k + (n - 0.5) * 0.3);
	float scorch = t.g * marks.x * 0.72;
	float line = smoothstep(0.08, 0.5, t.r) * marks.y;
	float a = clamp(scorch + line * 0.92, 0.0, 0.94) * grown * fade * step(0.0, age);
	// Coals, not a lamp: only the deep lines glow, broken into patches that go out one by one.
	float cool = max(1.0 - age / 1.0, 0.0);
	float patches = smoothstep(0.42, 0.72, texture(noise_tex, UV * 2.6 + vec2(age * 0.12, 0.0)).r);
	float heat = t.b * cool * cool * (0.25 + 0.75 * patches);
	vec3 glow = mix(ember * 0.45, ember, smoothstep(0.35, 0.9, heat)) * heat * timing.z * 1.9 * grown * step(0.0, age);
	vec3 ink = tint.rgb * (0.6 + n * 0.8);
	ALBEDO = ink * a + glow;
	ALPHA = a;
}
