shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The land under the terraces: Veyr's ash waste in the south, becoming a clipped parterre in the north. Nothing moves.

uniform vec3 ash : source_color = vec3(0.17, 0.16, 0.19);
uniform vec3 earth : source_color = vec3(0.11, 0.15, 0.16);
uniform vec3 hedge : source_color = vec3(0.14, 0.2, 0.23);
uniform vec3 bloom : source_color = vec3(0.3, 0.09, 0.19);
uniform float garden_from = -30.0;
uniform float garden_to = -105.0;
uniform bool dry_entrance = false;

varying vec3 at;

// Seeded random texels (made by garden_art.gd): one fetch where a hash would cost several.
uniform sampler2D grain_map : filter_linear, repeat_enable;

float hash(vec2 p) {
	return texelFetch(grain_map, ivec2(floor(p)) & ivec2(255), 0).r;
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return textureLod(grain_map, (i + f + 0.5) / 256.0, 0.0).r;
}

float band(float distance_m, float width) {
	return 1.0 - smoothstep(width, width + 0.08, distance_m);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = at.xz;
	float broad = noise(p * 0.16) * 0.65 + noise(p * 0.6 + 9.0) * 0.35;
	float fine = noise(p * 3.4);
	float garden = smoothstep(0.0, 1.0, clamp((at.z - garden_from) / (garden_to - garden_from), 0.0, 1.0));

	// Ash waste: drifts and dry fractures.
	vec2 q = p * 0.55 + vec2(noise(p * 0.8), noise(p * 0.8 + 5.0)) * 0.9;
	float fracture = 1.0 - smoothstep(0.0, 0.035, abs(noise(q) - 0.5));
	vec3 waste = ash * (0.7 + 0.6 * broad) * (0.9 + 0.2 * fine) * (1.0 - fracture * 0.4);

	// Parterre: 7 m squares of clipped border, a diamond and a round bed inside each, gravel walks between.
	vec2 cell = mod(p + 3.5, 7.0) - 3.5;
	float square = max(abs(cell.x), abs(cell.y));
	float diamond = abs(cell.x) + abs(cell.y);
	float round_bed = length(cell);
	float border = max(band(abs(square - 2.75), 0.22), band(abs(diamond - 2.45), 0.14));
	border = max(border, band(abs(round_bed - 0.95), 0.14));
	float beds = step(round_bed, 0.85) + step(2.6, diamond) * step(square, 2.5);
	vec3 bed = earth * (0.8 + 0.5 * broad) * (0.85 + 0.3 * fine);
	bed = mix(bed, earth * 1.55, step(2.95, square) * 0.6);
	bed = mix(bed, bloom * (0.55 + 0.9 * fine), beds * smoothstep(0.45, 0.62, noise(p * 2.2 + 3.0)) * 0.7);
	bed = mix(bed, hedge * (0.75 + 0.6 * noise(p * 5.0)), border);
	if (dry_entrance) {
		// Quiet the old parterre just below the dry entrance terraces.
		float dry = smoothstep(-28.0, -3.0, p.y);
		vec3 silt = earth * (0.61 + 0.48 * broad) * (0.91 + 0.18 * fine);
		bed = mix(bed, silt, dry * 0.7);
	}

	ALBEDO = mix(waste, bed, step(noise(p * 0.3 + 21.0) * 0.6 + 0.2, garden));
	ROUGHNESS = 0.97;
	SPECULAR = 0.15;
}
