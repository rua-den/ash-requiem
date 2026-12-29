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
	float ripple = sin(p.x * 8.3 + p.y * 2.4 + broad * 5.7) + sin(p.y * 9.3 - p.x * 2.8 + broad * 5.3);
	float caustic = 1.0 - smoothstep(0.045, 0.30, abs(ripple));
	float streak = noise(vec2((p.y + p.x * 0.45) * 13.0, at.y * 1.85));
	float strands = noise(vec2((p.y + p.x * 0.76) * 28.0 + broad, at.y * 0.91));
	float falling = smoothstep(0.24, 0.79, streak * 0.42 + strands * 0.58) * mix(0.62, 1.0, broad);
	float light = mix(falling, caustic * 0.38, smoothstep(0.45, 0.88, top));
	ALBEDO = tint * mix(0.32, 0.79, broad) + light * vec3(0.37, 0.44, 0.43);
	ALPHA = COLOR.a * mix(0.48, 1.0, light + broad * 0.35);
}
