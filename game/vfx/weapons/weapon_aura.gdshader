shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
// Soft additive aura shell for halos, heat shimmer, frost mist and chill shells.
// Fresnel gives the shell its volume; scrolling value noise breaks it up.
uniform vec4 color : source_color = vec4(0.6, 0.85, 1.0, 1.0);
uniform float energy : hint_range(0.0, 8.0) = 1.5;
uniform float fresnel_power : hint_range(0.2, 8.0) = 2.0;
uniform float base_alpha : hint_range(0.0, 1.0) = 0.12;
uniform float noise_scale = 5.0;
uniform vec2 scroll = vec2(0.0, -0.6);
uniform float breakup : hint_range(0.0, 1.0) = 0.6;
uniform float seed = 0.0;
uniform float intensity : hint_range(0.0, 2.0) = 1.0;
// 0 = classic rim shell; 1 = soft glow ball (brightest facing the camera, smoothly fading to the silhouette).
uniform float core_soft : hint_range(0.0, 1.0) = 0.0;
uniform float core_power : hint_range(0.2, 6.0) = 1.6;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	float fr = pow(1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), fresnel_power);
	vec2 uv = UV * noise_scale + scroll * TIME + vec2(seed, seed * 1.7);
	float n = vnoise(uv) * 0.65 + vnoise(uv * 2.3 + 7.1) * 0.35;
	float facing = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float core = pow(smoothstep(0.0, 1.0, facing), core_power);
	float shell = mix(base_alpha + fr, core, core_soft);
	float a = shell * mix(1.0, n * 1.6, breakup);
	ALBEDO = color.rgb * energy;
	ALPHA = clamp(a * color.a * intensity, 0.0, 1.0);
}
