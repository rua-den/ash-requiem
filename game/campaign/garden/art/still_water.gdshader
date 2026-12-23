shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Water with time stopped in it: rings and ripples caught where they were. No TIME anywhere.

varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float ring(vec2 center, float reach) {
	float r = length(at - center);
	float wave = smoothstep(0.82, 1.0, sin(r * 13.0 - reach * 4.0));
	return wave * (1.0 - smoothstep(reach * 0.4, reach, r)) * smoothstep(0.08, 0.16, r);
}

void fragment() {
	vec2 cell = floor(at / 1.7);
	vec2 jitter = fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 43758.5453);
	float rings = ring((cell + 0.25 + jitter * 0.5) * 1.7, 0.75);
	float drift = smoothstep(0.75, 1.0, sin(at.x * 2.3 + at.y * 1.1 + sin(at.y * 3.1) * 0.9));
	vec3 deep = vec3(0.012, 0.035, 0.055);
	vec3 pale = vec3(0.2, 0.34, 0.44);
	ALBEDO = mix(deep, pale, clamp(rings * 0.7 + drift * 0.16, 0.0, 1.0));
	EMISSION = pale * rings * 0.12;
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
}
