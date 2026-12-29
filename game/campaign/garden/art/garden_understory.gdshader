shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Ash drifts turn into quiet, mossed ravine walls below the Garden.

uniform vec3 ash : source_color = vec3(0.17, 0.16, 0.19);
uniform vec3 earth : source_color = vec3(0.11, 0.15, 0.16);
uniform vec3 hedge : source_color = vec3(0.14, 0.2, 0.23);
uniform vec3 bloom : source_color = vec3(0.3, 0.09, 0.19);
uniform float garden_from = -30.0;
uniform float garden_to = -105.0;

varying vec3 at;

// Seeded random texels (made by garden_art.gd): one fetch where a hash would cost several.
uniform sampler2D grain_map : filter_linear, repeat_enable;

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return textureLod(grain_map, (i + f + 0.5) / 256.0, 0.0).r;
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

	// Silt and moss carry the contours through the ravine without a repeated garden grid.
	float channel = sin(p.x * 0.24 + broad * 3.2 + sin(p.y * 0.18) * 1.7);
	float shallow = smoothstep(-0.69, 0.44, channel);
	float leaves = smoothstep(0.54, 0.83, noise(p * 0.35 + 32.0)) * smoothstep(0.42, 0.75, fine);
	vec3 bed = earth * (0.66 + 0.39 * broad + 0.20 * fine);
	bed = mix(bed * vec3(0.72, 0.96, 1.12), hedge, shallow * 0.35);
	bed = mix(bed, bloom, leaves * 0.42);

	ALBEDO = mix(waste, bed, step(noise(p * 0.3 + 21.0) * 0.6 + 0.2, garden));
	ROUGHNESS = 0.97;
	SPECULAR = 0.15;
}
