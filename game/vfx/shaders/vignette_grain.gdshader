shader_type canvas_item;
// Cheap alpha-only vignette + film grain (no screen texture read).
uniform float vignette : hint_range(0.0, 1.0) = 0.38;
uniform float grain : hint_range(0.0, 0.2) = 0.012;
uniform vec4 tint : source_color = vec4(0.01, 0.015, 0.03, 1.0);

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 c = UV - 0.5;
	float d = dot(c, c) * 2.2;
	float v = smoothstep(0.18, 1.0, d) * vignette;
	float t = floor(TIME * 24.0);
	float g = hash(floor(FRAGCOORD.xy / 1.5) + t * 17.0) - 0.5;
	float light = step(0.0, g);
	float ga = abs(g) * 2.0 * grain;
	float gw = ga * (1.0 - v);
	float a = v + gw;
	vec3 grain_rgb = mix(tint.rgb, vec3(1.0), light);
	vec3 rgb = (tint.rgb * v + grain_rgb * gw) / max(a, 0.0001);
	COLOR = vec4(rgb, a);
}
