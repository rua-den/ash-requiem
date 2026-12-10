shader_type canvas_item;
// Screen-space night sky behind the 3D arena: bruised grey-crimson clouds, a sickly ember moon
// veiled by smoke, a burning gothic skyline, low mist sea. Only visible where the ground ends (arena edge) because the camera is orthographic.
uniform vec2 moon_pos = vec2(0.33, 0.15);
uniform float moon_radius = 0.048;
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
	// moon: small, sickly ember-red, half swallowed by drifting smoke
	vec2 md = (uv - moon_pos) * vec2(aspect, 1.0);
	float d = length(md);
	float disc = 1.0 - smoothstep(moon_radius - 0.003, moon_radius + 0.003, d);
	float crater = fbm(md * 22.0 + 3.0);
	vec3 moon_col = mix(vec3(0.72, 0.3, 0.2), vec3(0.42, 0.14, 0.11), smoothstep(0.35, 0.7, crater));
	float halo = exp(-d * 8.0) * 0.45 + exp(-d * 3.0) * 0.14;
	col += vec3(0.7, 0.2, 0.12) * halo * 0.6;
	vec2 vp = vec2(uv.x * aspect * 2.4 - TIME * 0.02, uv.y * 7.0 + TIME * 0.006);
	float veil = smoothstep(0.38, 0.7, fbm(vp + fbm(vp * 1.7) * 0.8));
	veil = clamp(veil * 0.85 + cloud * 0.3 + (1.0 - smoothstep(0.0, 0.1, abs(uv.y - moon_pos.y - 0.02))) * 0.25, 0.0, 0.92);
	col = mix(col, moon_col, disc * (1.0 - veil));
	col = mix(col, vec3(0.1, 0.07, 0.08), disc * veil * 0.35);
	// the capital burning on the horizon: smoke columns lit from below, fire glow, skyline
	float base = horizon - 0.07;
	if (uv.y > base - 0.42 && uv.y < base + 0.2) {
		float ax = uv.x * aspect;
		float cx = ax * 16.0;
		float cid = floor(cx);
		float h1 = hash(vec2(cid, 3.0));
		float h2 = hash(vec2(cid, 9.0));
		float bh = 0.02 + 0.04 * h1 + (h2 > 0.82 ? 0.05 : 0.0);
		// tall cells carry steep spires, mid cells crenellations, the rest stay flat or broken
		float tri = 1.0 - abs(fract(cx) - 0.5) * 2.0;
		float roof = (h1 > 0.7) ? pow(max(tri, 0.0), 2.2) * 0.075 : 0.0;
		roof += (h1 > 0.3 && h1 <= 0.55) ? step(0.5, fract(cx * 3.0)) * 0.008 : 0.0;
		roof -= (h2 > 0.9 && h1 <= 0.3) ? step(0.55, fract(cx * 1.7)) * 0.025 : 0.0;
		float top = base + 0.01 - bh - roof;
		float t = TIME;
		float fire_col = step(0.62, h2);
		float flick = 0.75 + 0.25 * sin(t * 5.0 + cid * 3.1) * sin(t * 3.3 + cid);
		// smoke: slow rising columns
		vec2 sp = vec2(ax * 3.2 + t * 0.012, uv.y * 2.2 - t * 0.035);
		float sm = fbm(sp + fbm(sp * 1.6 - t * 0.01) * 0.7);
		float above = smoothstep(base + 0.02, base - 0.38, uv.y);
		float smoke = smoothstep(0.38, 0.72, sm) * above * (0.55 + 0.45 * smoothstep(0.0, 1.0, 1.0 - uv.x * 0.5));
		float under = exp(-max(base - uv.y, 0.0) * 9.0);
		vec3 smoke_col = mix(vec3(0.05, 0.045, 0.055), vec3(0.62, 0.22, 0.08), under * (0.5 + 0.5 * sm));
		col = mix(col, smoke_col, smoke * 0.75);
		// fire glow above burning roofs
		float fh = max(top - uv.y, 0.0);
		float fglow = fire_col * flick * exp(-fh * 26.0) * smoothstep(base - 0.06, base, uv.y + 0.02 + bh);
		col += vec3(1.0, 0.42, 0.1) * fglow * 0.55;
		col += vec3(1.0, 0.3, 0.06) * exp(-abs(uv.y - base) * 14.0) * 0.12 * (0.6 + 0.4 * sm);
		// skyline silhouette with ember-lit edges and a few windows
		float body = step(top, uv.y) * (1.0 - step(base + 0.2, uv.y));
		vec3 city = vec3(0.028, 0.024, 0.034);
		vec2 wcell = vec2(cx * 4.0, uv.y * 180.0);
		float win = step(0.86, hash(floor(wcell) + cid)) * step(0.2, fract(wcell.x)) * step(0.2, fract(wcell.y));
		city += vec3(1.0, 0.55, 0.18) * win * (0.35 + 0.4 * flick) * step(top + 0.006, uv.y);
		float edge = (1.0 - smoothstep(0.0, 0.007, uv.y - top)) * (0.25 + 0.75 * fire_col);
		city += vec3(1.0, 0.4, 0.1) * edge * flick * 0.8;
		col = mix(col, city, body);
	}
	// mist sea below the horizon
	float below = smoothstep(horizon - 0.04, horizon + 0.3, uv.y);
	float mn = fbm(vec2(uv.x * aspect * 2.5 - TIME * 0.01, uv.y * 7.0));
	vec3 mcol = mist_color.rgb * (0.7 + 0.6 * mn);
	col = mix(col, mcol, below * 0.92);
	COLOR = vec4(col, 1.0);
}
