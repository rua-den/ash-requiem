shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, blend_mix, fog_disabled;
// Heat and pressure in the air: a soft ring that bends what is behind it and adds no colour of its own.

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float fx_now = 0.0;
instance uniform vec4 timing = vec4(0.0, 1.0, 1.0, 0.0); // birth, life, strength

void fragment() {
	float age = fx_now - timing.x;
	float k = clamp(age / max(timing.y, 0.001), 0.0, 1.0);
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ring = 0.12 + 0.76 * (1.0 - (1.0 - k) * (1.0 - k));
	float band = (r - ring) / 0.17;
	float w = exp(-band * band) * (1.0 - k) * step(0.0, age) * (1.0 - smoothstep(0.92, 1.0, r));
	vec2 dir = r > 0.001 ? p / r : vec2(0.0);
	vec2 offset = dir * w * timing.z * 0.008;
	ALBEDO = textureLod(screen_tex, SCREEN_UV - offset, 0.0).rgb;
	ALPHA = clamp(w * 3.0, 0.0, 1.0);
}
