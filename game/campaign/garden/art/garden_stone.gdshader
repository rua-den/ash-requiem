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
	float seam = smoothstep(0.008, 0.028, min(border.x, border.y));
	float mottling = noise(metres * 2.6) * 0.6 + noise(metres * 8.0) * 0.4;
	vec3 color = pow(COLOR.rgb, vec3(2.2)) * (0.82 + 0.22 * hash(floor(g)) + 0.18 * mottling) * mix(0.55, 1.0, seam);
	// Old damp climbing from the ground.
	color *= 1.0 - 0.3 * smoothstep(0.45, 0.75, noise(metres * 0.8 + 13.0)) * step(face.y, 0.62);
	ALBEDO = color;
	ROUGHNESS = 0.93;
	SPECULAR = 0.2;
}
