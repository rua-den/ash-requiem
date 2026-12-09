shader_type canvas_item;
// Screen-space night sky behind the 3D arena: bruised grey-crimson clouds, blood moon,
// low mist sea. Only visible where the ground ends (arena edge) because the camera is orthographic.
uniform vec2 moon_pos = vec2(0.33, 0.15);
uniform float moon_radius = 0.075;
uniform vec4 sky_top : source_color = vec4(0.06, 0.05, 0.075, 1.0);
uniform vec4 sky_mid : source_color = vec4(0.2, 0.17, 0.21, 1.0);
uniform vec4 glow_color : source_color = vec4(0.55, 0.14, 0.13, 1.0);
uniform vec4 mist_color : source_color = vec4(0.17, 0.17, 0.2, 1.0);
uniform float horizon = 0.4;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * vnoise(p);
		p = p * 2.05 + 7.3;
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 uv = UV;
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec3 col = mix(sky_top.rgb, sky_mid.rgb, smoothstep(0.0, horizon, uv.y));
	// stretched drifting cloud banks
	vec2 cp = vec2(uv.x * aspect * 1.6 + TIME * 0.006, uv.y * 4.2);
	float c = fbm(cp + fbm(cp * 0.7 + TIME * 0.004) * 0.9);
	float cloud = smoothstep(0.42, 0.78, c) * (1.0 - smoothstep(horizon, horizon + 0.2, uv.y));
	col = mix(col, vec3(0.3, 0.27, 0.31), cloud * 0.55);
	// blood-red glow low on the horizon, strongest toward the moon side
	float hg = exp(-pow((uv.y - horizon) * 5.0, 2.0)) * (0.55 + 0.45 * smoothstep(0.0, 1.0, uv.x));
	col += glow_color.rgb * hg * 0.55 * (0.6 + 0.6 * c);
	// moon
	vec2 md = (uv - moon_pos) * vec2(aspect, 1.0);
	float d = length(md);
	float disc = 1.0 - smoothstep(moon_radius - 0.003, moon_radius + 0.002, d);
	float crater = fbm(md * 18.0 + 3.0);
	vec3 moon_col = mix(vec3(0.95, 0.82, 0.76), vec3(0.72, 0.58, 0.56), smoothstep(0.35, 0.7, crater));
	float halo = exp(-d * 7.0) * 0.5 + exp(-d * 2.6) * 0.18;
	col += vec3(0.8, 0.35, 0.3) * halo * 0.65;
	// clouds drift across the moon
	col = mix(col, moon_col * 1.15, disc * (1.0 - cloud * 0.55));
	// mist sea below the horizon
	float below = smoothstep(horizon - 0.04, horizon + 0.3, uv.y);
	float mn = fbm(vec2(uv.x * aspect * 2.5 - TIME * 0.01, uv.y * 7.0));
	vec3 mcol = mist_color.rgb * (0.7 + 0.6 * mn);
	col = mix(col, mcol, below * 0.92);
	COLOR = vec4(col, 1.0);
}
