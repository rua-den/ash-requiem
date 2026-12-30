shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Walls, piers, props and foundations: the vertex colour, coursed, mottled and stained darker low down.

varying vec3 at;
varying vec3 normal_local;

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

void vertex() {
	at = VERTEX;
	normal_local = NORMAL;
}

void fragment() {
	vec3 face = abs(normal_local);
	vec2 metres = at.xz;
	vec2 unit = vec2(1.1, 1.4);
	if (face.y < 0.62) {
		metres = vec2(face.x > face.z ? at.z : at.x, at.y);
		unit = vec2(1.25, 0.42);
	}
	vec2 g = metres / unit;
	g.x += 0.5 * mod(floor(g.y), 2.0);
	vec2 f = fract(g);
	vec2 border = min(f, 1.0 - f) * unit;
	float wear = noise(metres * 7.3 + 18.0);
	float joint = min(border.x, border.y) + (wear - 0.5) * 0.013;
	float seam = smoothstep(0.007, 0.027, joint);
	float mottling = noise(metres * 2.6) * 0.68 + noise(metres * 11.0) * 0.32;
	float chalk = smoothstep(0.51, 0.79, wear) * smoothstep(0.49, 0.73, mottling);
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	vec3 color = base * (0.80 + 0.12 * hash(floor(g)) + 0.25 * mottling) * mix(0.67, 1.0, seam);
	color += base * vec3(0.42, 0.39, 0.30) * chalk;
	// Mineral deposits give way to darker, greener damp on the face.
	float damp = smoothstep(0.43, 0.78, noise(metres * 0.82 + 13.0)) * step(face.y, 0.62);
	color *= mix(vec3(1.0), vec3(0.68, 0.79, 0.75), damp);
	ALBEDO = color;
	ROUGHNESS = 0.93;
	SPECULAR = 0.2;
}
