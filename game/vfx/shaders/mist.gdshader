shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Soft drifting ground mist, fades at the quad edges.
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 mist_color : source_color = vec4(0.45, 0.55, 0.7, 1.0);
uniform float density : hint_range(0.0, 1.0) = 0.12;
uniform vec2 drift = vec2(0.012, 0.007);
uniform float scale = 0.07;
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = wpos.xz * scale;
	float a = texture(noise_tex, uv + drift * TIME).r;
	float b = texture(noise_tex, uv * 1.9 - drift * TIME * 1.4 + 0.37).r;
	float n = smoothstep(0.35, 0.8, a * 0.6 + b * 0.4);
	vec2 c = UV - 0.5;
	float edge = 1.0 - smoothstep(0.3, 0.5, max(abs(c.x), abs(c.y)));
	ALBEDO = mist_color.rgb;
	ALPHA = n * edge * density;
}
