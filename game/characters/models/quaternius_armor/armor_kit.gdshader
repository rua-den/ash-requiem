shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Material pass for the procedural Quaternius armor kit. One shader, five material kinds (uniform `kind`):
//   0 plate   worn dark steel: patina, thin brushed scratches, bright rolled edges, gilded edge lines, hammered bump
//   1 cloth   dyed weave: soft vertical folds, hem soot and ember scorch, trim hem band and stripe, frayed wear
//   2 leather matte grain, creases, stitched seams along the edges, burnished edges
//   3 accent  muted gold / ember metal: brighter, a little self-lit so it reads as a small bright detail
//   4 hair    dark strands: streaks along the strand (vertex mask a = strand coordinate), a broad sheen band in trim colour, hair tie in wear colour
// Vertex COLOR (baked by AshArmorKit): r = rounded-edge mask, g = cloth hang weight (sway), b = ground-dirt mask
// (rises from the boots up the legs and along low hems), a = trim-stripe mask. Cloth also sways (instance `sway` and `seam_shift`,
// driven by AshArmorCloth). All noise is object space (bone-local), so it never swims under animation.
uniform int kind : hint_range(0, 4) = 0;
uniform vec4 base_color : source_color = vec4(0.22, 0.23, 0.26, 1.0);
uniform vec4 trim_color : source_color = vec4(0.42, 0.31, 0.17, 1.0);
uniform vec4 wear_color : source_color = vec4(0.62, 0.6, 0.57, 1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 0.5, 0.2, 1.0);
uniform float metallic_amount : hint_range(0.0, 1.0) = 0.6;
uniform float roughness_amount : hint_range(0.0, 1.0) = 0.6;
uniform float desaturate : hint_range(0.0, 1.0) = 0.15;
uniform float grime_amount : hint_range(0.0, 1.0) = 0.55;
uniform float wear_amount : hint_range(0.0, 1.0) = 0.8;
instance uniform vec3 sway = vec3(0.0);
// Lower pieces of a two-part cloth: shift of the pinned top edge so it follows the upper piece's hem (weight fades down the piece).
instance uniform vec3 seam_shift = vec3(0.0);
// ... and its turn: the edge is wide, so when the two bones twist apart its ends need their own shift. `seam_axis` is the
// edge direction (xyz) and the offset (w) that puts zero at the edge's middle; `seam_twist` is the shift per metre along it.
instance uniform vec3 seam_twist = vec3(0.0);
instance uniform vec4 seam_axis = vec4(0.0);
uniform float rim_power : hint_range(0.5, 8.0) = 2.6;
uniform float rim_strength : hint_range(0.0, 4.0) = 0.8;
// Cloth sheets are thin and often seen edge-on, where the Fresnel rim peaks: scale it down so streamers stay cloth coloured.
uniform float cloth_rim_scale : hint_range(0.0, 1.0) = 0.3;
// Readability lift: gamma-lifts the albedo (hue kept), tames metallic so plate does not mirror the dark arena
// into a black blob, and adds a sky fill from above so every form gets a lit top and a darker underside.
uniform float lift : hint_range(0.3, 1.0) = 0.88;
uniform float metal_scale : hint_range(0.0, 1.0) = 0.7;
uniform float fill_strength : hint_range(0.0, 1.0) = 0.19;
uniform float bump_strength : hint_range(0.0, 2.0) = 1.0;

varying vec3 opos;
varying float edge_mask;
varying float hang;
varying float dirt;
varying float mark;

float hash31(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.71, 0.113, 0.419));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(hash31(i), hash31(i + vec3(1, 0, 0)), f.x), mix(hash31(i + vec3(0, 1, 0)), hash31(i + vec3(1, 1, 0)), f.x), f.y);
	float b = mix(mix(hash31(i + vec3(0, 0, 1)), hash31(i + vec3(1, 0, 1)), f.x), mix(hash31(i + vec3(0, 1, 1)), hash31(i + vec3(1, 1, 1)), f.x), f.y);
	return mix(a, b, f.z);
}

void vertex() {
	opos = VERTEX;
	edge_mask = COLOR.r;
	hang = UV.x; // soot weight (equals the sway weight unless the piece sets its own span)
	dirt = COLOR.b;
	mark = COLOR.a;
	float pin = 1.0 - COLOR.g;
	VERTEX += sway * COLOR.g + (seam_shift + seam_twist * (dot(VERTEX, seam_axis.xyz) + seam_axis.w)) * (pin * pin * pin);
}

void fragment() {
	float n = vnoise(opos * 18.0) * 0.55 + vnoise(opos * 61.0) * 0.3 + vnoise(opos * 6.0) * 0.15;
	vec3 col = base_color.rgb;
	float metal = 0.0;
	float rough = roughness_amount;
	float height = 0.0;
	float bump = 0.0;
	vec3 glow = vec3(0.0);
	float self_lit = 0.0;
	float dirty = dirt * smoothstep(0.25, 0.75, n + 0.25);

	if (kind == 0) {
		// Plate: broad patina, thin brushed scratches in all three axes, bright rolled edge, gilded edge line.
		float patina = vnoise(opos * 9.0) * 0.6 + vnoise(opos * 33.0) * 0.4;
		col *= 0.78 + 0.5 * patina;
		float s1 = vnoise(opos * vec3(2.0, 150.0, 2.0));
		float s2 = vnoise(opos * vec3(150.0, 2.0, 2.0));
		float s3 = vnoise(opos * vec3(2.0, 2.0, 150.0));
		float scratch_zone = smoothstep(0.5, 0.8, vnoise(opos * 7.0 + 3.7));
		float scratch = max(max(smoothstep(0.78, 0.9, s1), smoothstep(0.8, 0.9, s2)), smoothstep(0.8, 0.9, s3)) * scratch_zone;
		col = mix(col, wear_color.rgb, scratch * 0.3 * wear_amount);
		float grime = smoothstep(0.32, 0.85, n) * grime_amount * 0.7;
		col = mix(col, col * 0.35, grime);
		float rolled = smoothstep(0.28, 0.6, edge_mask);
		col = mix(col, wear_color.rgb, rolled * (0.4 + 0.45 * wear_amount));
		float line = smoothstep(0.52, 0.6, edge_mask);
		col = mix(col, trim_color.rgb, line * 0.55);
		col = mix(col, col * vec3(0.6, 0.45, 0.35), dirty * 0.8);
		metal = metallic_amount * (1.0 - grime * 0.6) * (1.0 - dirty * 0.5);
		rough = clamp(roughness_amount + grime * 0.3 - scratch * 0.15 - rolled * 0.2 + dirty * 0.25, 0.1, 1.0);
		height = vnoise(opos * 14.0) * 0.7 + vnoise(opos * 40.0) * 0.3;
		bump = 0.12;
		// Ember glints in the deepest crevices.
		glow = rim_color.rgb * smoothstep(0.82, 0.95, vnoise(opos * 44.0)) * smoothstep(0.5, 0.8, grime) * 0.5;
	} else if (kind == 1) {
		// Cloth: soft vertical folds, woven tone, trim hem band and stripe, soot and ember scorch at the hem.
		float folds = vnoise(opos * vec3(34.0, 4.0, 34.0));
		float weave = vnoise(opos * vec3(120.0, 120.0, 120.0));
		col *= 0.62 + 0.6 * folds;
		col *= 0.9 + 0.2 * weave;
		float hem = smoothstep(0.42, 0.5, edge_mask);
		float stripe = mark;
		vec3 band = mix(base_color.rgb, trim_color.rgb, 0.9);
		col = mix(col, band * (0.75 + 0.5 * folds), max(hem, stripe));
		float soot = smoothstep(0.35, 1.0, hang) * grime_amount;
		col = mix(col, col * vec3(0.45, 0.4, 0.38), soot * smoothstep(0.25, 0.7, n + 0.2) * 0.85);
		col = mix(col, wear_color.rgb, smoothstep(0.62, 0.85, n) * wear_amount * 0.35);
		col = mix(col, col * vec3(0.55, 0.45, 0.4), dirty * 0.85);
		float scorch = smoothstep(0.75, 1.0, hang + (n - 0.5) * 0.4) * smoothstep(0.78, 0.92, vnoise(opos * 40.0));
		glow = rim_color.rgb * scorch * 0.2;
		rough = clamp(roughness_amount, 0.8, 1.0);
		height = weave * 0.3 + folds * 0.7;
		bump = 0.05;
	} else if (kind == 2) {
		// Leather: grain, creases, stitching along the seam, burnished edge.
		float grain = vnoise(opos * 140.0) * 0.5 + vnoise(opos * 55.0) * 0.5;
		float crease = vnoise(opos * vec3(9.0, 28.0, 9.0));
		col *= 0.7 + 0.45 * grain;
		col *= 0.75 + 0.5 * crease;
		float seam = 1.0 - smoothstep(0.0, 0.05, abs(edge_mask - 0.3));
		float dash = step(0.5, fract((opos.x + opos.y * 1.3 + opos.z * 0.7) * 46.0));
		col = mix(col, wear_color.rgb, seam * dash * 0.85);
		float burnish = smoothstep(0.45, 0.75, edge_mask);
		col = mix(col, trim_color.rgb, burnish * 0.5);
		float grime = smoothstep(0.35, 0.9, n) * grime_amount * 0.6;
		col = mix(col, col * 0.4, grime);
		col = mix(col, col * vec3(0.7, 0.58, 0.48), dirty * 0.8);
		col = mix(col, wear_color.rgb, smoothstep(0.7, 0.9, n) * wear_amount * 0.25);
		rough = clamp(roughness_amount + grime * 0.1 - burnish * 0.3, 0.3, 1.0);
		height = vnoise(opos * 60.0);
		bump = 0.06;
	} else if (kind == 4) {
		// Hair: fine streaks that run along the strand (mark = coordinate across the strands), a slow sheen band and tip lightening.
		float streak = vnoise(vec3(mark * 90.0, 3.1, 7.7));
		float fine = vnoise(vec3(mark * 260.0, 1.7, 4.3));
		float sheen = smoothstep(0.35, 0.95, vnoise(vec3(mark * 11.0, 5.5, 2.2)));
		col *= 0.62 + 0.55 * streak + 0.2 * fine;
		col = mix(col, trim_color.rgb, sheen * 0.28 * (0.5 + 0.5 * streak));
		col = mix(col, trim_color.rgb, smoothstep(0.5, 1.0, hang) * 0.25);
		float tie = smoothstep(0.4, 0.55, edge_mask);
		col = mix(col, wear_color.rgb, tie);
		rough = clamp(roughness_amount - sheen * 0.1, 0.45, 1.0);
		metal = 0.0;
		self_lit = 0.1 + sheen * 0.05;
	} else {
		// Accent: gilded / ember metal, bright, lightly self-lit, worn through to darker metal on the high spots.
		float patina = vnoise(opos * 22.0);
		col *= 0.8 + 0.4 * patina;
		float s1 = vnoise(opos * vec3(2.0, 130.0, 2.0));
		float s2 = vnoise(opos * vec3(130.0, 2.0, 2.0));
		col = mix(col, wear_color.rgb, max(smoothstep(0.72, 0.88, s1), smoothstep(0.72, 0.88, s2)) * 0.4);
		float rolled = smoothstep(0.1, 0.55, edge_mask);
		col = mix(col, wear_color.rgb * 1.2, rolled * 0.35);
		float grime = smoothstep(0.45, 0.9, n) * grime_amount * 0.5;
		col = mix(col, col * 0.45, grime);
		metal = metallic_amount * (1.0 - grime * 0.5);
		rough = clamp(roughness_amount + grime * 0.3, 0.15, 1.0);
		self_lit = 0.22;
		height = vnoise(opos * 40.0);
		bump = 0.15;
	}

	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(col, vec3(lum), desaturate);
	col = pow(col, vec3(lift));
	ALBEDO = col;
	METALLIC = metal * metal_scale;
	ROUGHNESS = rough;

	// Screen-space bump from the height field (view-space, no tangents needed).
	if (bump > 0.0 && bump_strength > 0.0) {
		vec3 sx = dFdx(VERTEX);
		vec3 sy = dFdy(VERTEX);
		vec3 r1 = cross(sy, NORMAL);
		vec3 r2 = cross(NORMAL, sx);
		float det = dot(sx, r1);
		vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
		NORMAL = normalize(abs(det) * NORMAL - bump * bump_strength * 0.05 * grad);
	}

	float f = smoothstep(0.0, 1.0, pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power));
	if (kind == 1) {
		f *= cloth_rim_scale;
	} else if (kind == 4) {
		f *= 0.5; // hair: a thinner rim so a tube does not read as a glossy rod
	}
	vec3 world_n = normalize((INV_VIEW_MATRIX * vec4(normalize(NORMAL), 0.0)).xyz);
	float sky = clamp(world_n.y * 0.5 + 0.5, 0.0, 1.0);
	EMISSION = col * (0.1 + fill_strength * sky + self_lit) + rim_color.rgb * f * rim_strength + glow;
}
