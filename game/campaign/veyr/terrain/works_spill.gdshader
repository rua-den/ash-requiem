shader_type spatial;
render_mode unshaded, cull_disabled;

void fragment() {
	float sweep = sin(UV.y * 15.0 - TIME * 4.2 + UV.x * 8.0);
	float streak = sin(39.0 * UV.x + sweep * 2.4 + sin(UV.y * 24.0 - TIME * 3.7));
	float riffle = sin(48.0 * UV.y - TIME * 8.0 + 3.0 * streak + sweep);
	float edge = abs(UV.x - 0.5) * 2.0 + streak * 0.13 + riffle * 0.04;
	if (edge > 0.94) {
		discard;
	}
	float aerated = smoothstep(-0.25, 0.87, streak * 0.49 + riffle * 0.36 + sweep * 0.21 + UV.y * 0.17);
	vec3 water = mix(vec3(0.074, 0.18, 0.20), vec3(0.57, 0.68, 0.65), aerated);
	vec3 slag = mix(vec3(0.49, 0.083, 0.024), vec3(1.0, 0.51, 0.13), aerated);
	ALBEDO = mix(water, slag, COLOR.r);
}
