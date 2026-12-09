shader_type spatial;
// Procedural moonlit stone: tile grid, grout, per-tile tint, cracks and puddles
// (low roughness + cool sheen). Works in world space so any mesh can use it.
uniform vec4 stone_a : source_color = vec4(0.24, 0.245, 0.27, 1.0);
uniform vec4 stone_b : source_color = vec4(0.16, 0.17, 0.2, 1.0);
uniform vec4 grout : source_color = vec4(0.04, 0.045, 0.06, 1.0);
uniform vec4 puddle_tint : source_color = vec4(0.05, 0.08, 0.13, 1.0);
uniform vec4 moss : source_color = vec4(0.06, 0.1, 0.08, 1.0);
uniform float tile_size = 2.0;
uniform float grid_strength : hint_range(0.0, 1.0) = 1.0;
uniform float puddle_amount : hint_range(0.0, 1.0) = 0.45;
uniform float moss_amount : hint_range(0.0, 1.0) = 0.25;
uniform float ring_radius = 10.6;
uniform float ring_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 ring_color : source_color = vec4(0.5, 0.1, 0.08, 1.0);
varying vec3 wpos;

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
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.03 + 11.7;
		a *= 0.5;
	}
	return v;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	// vertical faces (walls) use y so they are not smeared
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (abs(wn.y) < 0.5) {
		p = vec2(wpos.x + wpos.z, wpos.y * 2.0);
	}
	vec2 g = p / tile_size;
	vec2 id = floor(g);
	vec2 f = fract(g);
	float tile_rand = hash(id);
	vec3 col = mix(stone_a.rgb, stone_b.rgb, tile_rand);
	float n = fbm(p * 3.0);
	col *= 0.75 + 0.5 * n;
	vec2 e = min(f, 1.0 - f);
	float edge = min(e.x, e.y) * tile_size;
	float line = 1.0 - smoothstep(0.02, 0.07, edge);
	line *= grid_strength;
	float chip = smoothstep(0.1, 0.0, edge) * step(0.55, fbm(p * 5.0)) * grid_strength;
	col = mix(col, grout.rgb, clamp(line + chip * 0.4, 0.0, 1.0));
	float crack = 1.0 - smoothstep(0.0, 0.04, abs(fbm(p * 1.3 + tile_rand * 9.0) - 0.5));
	col = mix(col, grout.rgb, crack * 0.5 * grid_strength);
	float m = smoothstep(0.55, 0.8, fbm(p * 0.6 + 40.0)) * moss_amount;
	col = mix(col, moss.rgb, m);
	float pn = fbm(p * 0.35 + 7.0);
	float pud = smoothstep(0.58, 0.66, pn) * puddle_amount;
	col = mix(col, puddle_tint.rgb, pud * 0.85);
	float r = length(wpos.xz);
	float ring = (1.0 - smoothstep(0.03, 0.14, abs(r - ring_radius))) * ring_strength;
	ring *= 0.55 + 0.45 * fbm(p * 6.0);
	col = mix(col, ring_color.rgb, ring * 0.7);
	ALBEDO = col;
	ROUGHNESS = mix(mix(0.88, 0.7, n), 0.12, pud);
	SPECULAR = mix(0.35, 0.9, pud);
	EMISSION = ring_color.rgb * ring * 0.55 + puddle_tint.rgb * pud * 0.5;
}
