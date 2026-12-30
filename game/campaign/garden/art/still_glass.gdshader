shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Painted, frozen water. Sheets and cascades share the same layout-space noise.

uniform sampler2D grain_map : filter_linear, repeat_enable;
varying vec3 at;
varying float top;

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return textureLod(grain_map, (i + f + 0.5) / 256.0, 0.0).r;
}

void vertex() {
	at = VERTEX;
	top = abs(NORMAL.y);
}

void fragment() {
	vec3 tint = pow(COLOR.rgb, vec3(2.2));
	vec2 p = at.xz;
	float broad = noise(p * 0.82 + at.y * 0.43);
	float curl = noise(p * vec2(2.1, 1.36) + 7.9);
	float ripple = sin(p.x * 7.3 + p.y * 3.4 + broad * 8.2 + curl * 1.25)
		+ sin(p.y * 6.2 - p.x * 1.3 + curl * 4.7);
	float caustic = (1.0 - smoothstep(0.07, 0.43, abs(ripple))) * smoothstep(0.25, 0.74, curl);
	float streak = noise(vec2((p.y + p.x * 0.45) * 13.0, at.y * 1.85));
	float strands = noise(vec2((p.y + p.x * 0.76) * 28.0 + broad, at.y * 0.91));
	float falling = smoothstep(0.24, 0.79, streak * 0.42 + strands * 0.58) * mix(0.62, 1.0, broad);
	float sheet = smoothstep(0.45, 0.88, top);
	float light = mix(falling, caustic * 0.29, sheet);
	float ice = smoothstep(0.60, 0.95, COLOR.a) * (1.0 - sheet);
	ALBEDO = tint * mix(0.32, 0.79, broad) + light * vec3(0.37, 0.44, 0.43);
	ALBEDO += ice * vec3(0.16, 0.22, 0.24) * (0.28 + strands * 0.54);
	ALPHA = COLOR.a * clamp(0.59 + ice * 0.16 + light * 0.34 + broad * 0.18, 0.0, 1.0);
}
