shader_type spatial;
// Procedural moonlit stone: tile grid, grout, per-tile tint, cracks and puddles
// (low roughness + cool sheen). Works in world space so any mesh can use it.
uniform vec4 stone_a : source_color = vec4(0.30, 0.295, 0.31, 1.0);
uniform vec4 stone_b : source_color = vec4(0.2, 0.195, 0.215, 1.0);
uniform vec4 grout : source_color = vec4(0.055, 0.05, 0.06, 1.0);
uniform vec4 puddle_tint : source_color = vec4(0.07, 0.075, 0.095, 1.0);
uniform vec4 moss : source_color = vec4(0.1, 0.095, 0.105, 1.0);
// engraved ritual circle (abstract glyphs, not real text) dim ash-gold engraving (kept desaturated so enemy red telegraphs own the floor)
uniform float glyph_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 glyph_color : source_color = vec4(0.78, 0.6, 0.32, 1.0);
// outer ground: ragged broken edge (0 = disabled)
uniform float edge_half = 0.0;
uniform float tile_size = 2.0;
uniform float grid_strength : hint_range(0.0, 1.0) = 1.0;
uniform float puddle_amount : hint_range(0.0, 1.0) = 0.45;
uniform float moss_amount : hint_range(0.0, 1.0) = 0.25;
uniform float ring_radius = 10.6;
uniform float ring_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 ring_color : source_color = vec4(0.46, 0.38, 0.24, 1.0);
// ember-lit fracture network and drifted ash dust (0 = off)
uniform float crack_glow : hint_range(0.0, 2.0) = 0.0;
uniform vec4 crack_color : source_color = vec4(1.0, 0.52, 0.14, 1.0);
uniform float crack_scale = 0.32;
uniform float dust_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 dust_color : source_color = vec4(0.5, 0.49, 0.5, 1.0);
// pulls the whole floor toward its mean tone (0 = off) so props, enemies and telegraphs read against it
uniform float flatten : hint_range(0.0, 1.0) = 0.0;
// Broad wear underfoot, with more of the original detail on the rim.
uniform float polished_wear : hint_range(0.0, 1.0) = 0.0;
// micro relief: perturbs the normal from a cheap height field (0 = off, used on the low tier)
uniform float relief : hint_range(0.0, 1.0) = 0.0;
// emissive weight of the engraved ritual marks and of the glowing tile seams
uniform float glyph_emit : hint_range(0.0, 2.0) = 0.14;
uniform float seam_glow : hint_range(0.0, 2.0) = 0.0;
varying vec3 wpos;

float sdbox(vec2 p, vec2 c, vec2 hs) {
	vec2 d = abs(p - c) - hs;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}
float glyph(vec2 uv, float id) {
	float d = 1.0;
	for (int i = 0; i < 5; i++) {
		float fi = float(i);
		float h1 = fract(sin(dot(vec2(id, fi + 1.0), vec2(12.9898, 78.233))) * 43758.5453);
		float h2 = fract(sin(dot(vec2(fi + 3.0, id * 1.7), vec2(39.346, 11.135))) * 24634.6345);
		float h3 = fract(sin(dot(vec2(id * 2.3, fi * 5.1), vec2(73.156, 52.235))) * 33758.5453);
		vec2 c = vec2(mix(0.22, 0.78, floor(h1 * 3.0) / 2.0), mix(0.22, 0.78, floor(h2 * 3.0) / 2.0));
		float len = mix(0.14, 0.32, h3);
		vec2 hs = (h1 + h2 > 1.0) ? vec2(len, 0.03) : vec2(0.03, len);
		d = min(d, sdbox(uv, c, hs));
	}
	return 1.0 - smoothstep(0.0, 0.03, d);
}
float line_ring(float r, float r0, float w) {
	return 1.0 - smoothstep(w * 0.5, w * 0.5 + 0.05, abs(r - r0));
}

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

vec2 hash2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}
// distance to the nearest Voronoi cell border: thin jagged fracture lines
float cell_edge(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 r = o + hash2(i + o) - f;
			float d = dot(r, r);
			if (d < d1) {
				d2 = d1;
				d1 = d;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return sqrt(d2) - sqrt(d1);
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
	float r = length(wpos.xz);
	float wear = polished_wear * mix(1.0, 0.63, smoothstep(8.5, 13.0, r));
	vec3 col = mix(stone_a.rgb, stone_b.rgb, tile_rand);
	float n = mix(fbm(p * 3.0), vnoise(p * 0.47), wear);
	col *= 0.75 + 0.5 * n;
	vec2 e = min(f, 1.0 - f);
	float edge = min(e.x, e.y) * tile_size;
	float line = 1.0 - smoothstep(0.02, 0.07, edge);
	line *= grid_strength;
	float chip = (1.0 - smoothstep(0.0, 0.1, edge)) * step(0.55, fbm(p * 5.0)) * grid_strength * (1.0 - wear);
	col = mix(col, grout.rgb, clamp(line + chip * 0.4, 0.0, 1.0));
	float crack = 1.0 - smoothstep(0.0, 0.04, abs(fbm(p * 1.3 + tile_rand * 9.0) - 0.5));
	col = mix(col, grout.rgb, crack * 0.5 * grid_strength * (1.0 - wear));
	float m = smoothstep(0.55, 0.8, fbm(p * 0.6 + 40.0)) * moss_amount;
	col = mix(col, moss.rgb, m);
	float pn = fbm(p * 0.35 + 7.0);
	float pud = smoothstep(0.58, 0.66, pn) * puddle_amount;
	col = mix(col, puddle_tint.rgb, pud * 0.85);
	float ring = (1.0 - smoothstep(0.03, 0.14, abs(r - ring_radius))) * ring_strength;
	ring *= 0.55 + 0.45 * fbm(p * 6.0);
	col = mix(col, ring_color.rgb, ring * 0.5);
	float glow = 0.0;
	float mark_v = 0.0;
	if (glyph_strength > 0.0) {
		float a = atan(wpos.z, wpos.x);
		float cells = 28.0;
		float ca = (a + 3.14159265) / 6.2831853 * cells;
		float gid = floor(ca);
		float band = smoothstep(8.2, 8.25, r) * (1.0 - smoothstep(9.55, 9.6, r));
		float g = glyph(vec2(fract(ca), (r - 8.2) / 1.4), gid) * band;
		float rings = line_ring(r, 8.05, 0.07) + line_ring(r, 9.8, 0.07) + line_ring(r, 3.5, 0.06) + line_ring(r, 3.75, 0.1);
		float spokes = 1.0 - smoothstep(0.015, 0.04, abs(fract(a / 0.7853982 + 0.5) - 0.5) * r * 0.7853982);
		spokes *= step(3.9, r) * step(r, 7.8) * 0.55;
		float petal = 1.0 - smoothstep(0.03, 0.08, abs(r - 2.7 * abs(cos(4.0 * a))));
		petal *= step(r, 3.0);
		float eye = 1.0 - smoothstep(0.55, 0.6, r);
		float mark = clamp(g + rings * 0.8 + spokes + petal * 0.9 + eye * 0.7, 0.0, 1.0);
		mark *= 0.6 + 0.4 * fbm(p * 5.0);
		float pulse = 0.8 + 0.2 * sin(TIME * 0.6 + r * 0.5);
		col = mix(col, vec3(0.09, 0.085, 0.08), mark * 0.5 * glyph_strength);
		glow = mark * pulse * glyph_strength;
		mark_v = mark * glyph_strength;
	}
	float edge_e = 1.0;
	if (edge_half > 0.0) {
		edge_e = edge_half - max(abs(wpos.x), abs(wpos.z)) + (fbm(wpos.xz * 0.6) - 0.5) * 4.0;
		if (edge_e < 0.0) {
			discard;
		}
		col *= 0.35 + 0.65 * smoothstep(0.0, 3.0, edge_e);
	}
	// ember cracks: wobbling Voronoi borders, kept off the engraved ritual marks and the
	// open centre so the play floor stays readable; they flare toward the ruined rim.
	float ember = 0.0;
	if (crack_glow > 0.0) {
		vec2 cp = p * crack_scale + (vec2(vnoise(p * 1.7), vnoise(p * 1.7 + 5.0)) - 0.5) * 0.5;
		float ce = cell_edge(cp);
		float line_m = 1.0 - smoothstep(0.012, 0.045, ce);
		float rim_w = mix(0.08, 1.0, smoothstep(7.0, 14.0, r));
		float live = smoothstep(0.55, 0.85, fbm(p * 0.45 + 31.0 + TIME * 0.05));
		float breathe = 0.75 + 0.25 * sin(TIME * 1.3 + fbm(p * 0.8) * 6.0);
		ember = line_m * live * rim_w * breathe * (1.0 - clamp(mark_v * 2.0, 0.0, 1.0)) * crack_glow;
		col = mix(col, grout.rgb * 0.6, line_m * 0.5 * (1.0 - wear) * (1.0 - clamp(mark_v * 2.0, 0.0, 1.0)));
	}
	if (dust_amount > 0.0) {
		float dn = fbm(p * 1.1 + 70.0);
		float drift = smoothstep(0.5, 0.78, dn) * dust_amount;
		float speck = step(0.93, hash(floor(p * 38.0))) * 0.18 * dust_amount * (1.0 - wear);
		col = mix(col, dust_color.rgb * (0.8 + 0.4 * n), clamp((drift * 0.5 + speck) * (1.0 - clamp(mark_v * 1.5, 0.0, 1.0)), 0.0, 0.7));
	}
	col = mix(col, vec3(0.17, 0.165, 0.18), flatten);
	// glowing seams: live stretches of the tile grout breathe like banked embers
	float seam = 0.0;
	if (seam_glow > 0.0 && grid_strength > 0.0) {
		float live_s = smoothstep(0.5, 0.8, fbm(p * 0.5 + 91.0 + TIME * 0.04));
		float rim_s = mix(0.25, 1.0, smoothstep(6.0, 12.0, r));
		seam = line * live_s * rim_s * seam_glow * (0.7 + 0.3 * sin(TIME * 1.1 + tile_rand * 6.0)) * (1.0 - clamp(mark_v * 2.0, 0.0, 1.0));
	}
	ALBEDO = col;
	float rough_v = mix(mix(0.88, 0.7, n), mix(0.12, 0.48, wear), pud);
	if (relief > 0.0 && abs(wn.y) > 0.5) {
		vec2 q = p * 5.0;
		float e0 = 0.12;
		float h0 = vnoise(q) * 0.65 + vnoise(q * 2.7) * 0.35;
		float hx = vnoise(q + vec2(e0, 0.0)) * 0.65 + vnoise((q + vec2(e0, 0.0)) * 2.7) * 0.35;
		float hz = vnoise(q + vec2(0.0, e0)) * 0.65 + vnoise((q + vec2(0.0, e0)) * 2.7) * 0.35;
		float micro = relief * 0.35 * (1.0 - wear);
		vec3 pn = normalize(vec3(-(hx - h0) / e0 * micro, 1.0, -(hz - h0) / e0 * micro));
		NORMAL = normalize((VIEW_MATRIX * vec4(pn, 0.0)).xyz);
		rough_v = clamp(rough_v + (h0 - 0.5) * 0.25 * relief, 0.1, 1.0);
	}
	ROUGHNESS = rough_v;
	SPECULAR = mix(0.35, 0.9, pud);
	EMISSION = crack_color.rgb * ember * 0.9 + crack_color.rgb * seam * 0.55 + ring_color.rgb * ring * 0.2 + puddle_tint.rgb * pud * 0.5 + glyph_color.rgb * glow * glyph_emit + glyph_color.rgb * (1.0 - smoothstep(0.0, 0.6, edge_e)) * step(0.001, edge_half) * 0.25;
}
