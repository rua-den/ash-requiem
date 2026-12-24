shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Morthis masonry: the vertex colour, coursed, mottled and streaked by rain. `solid` below 1 thins the surface out
// with a screen-door pattern (the great bridge, while it stands between the camera and Kane).

uniform float solid = 1.0;

varying vec3 at;
varying vec3 normal_local;

// Seeded random texels (made by morthis_art.gd): one fetch where a hash would cost several.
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
	if (solid < 0.999) {
		// Interleaved gradient noise: an even screen-door without a visible grid.
		float threshold = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (threshold > solid) {
			discard;
		}
	}
	vec3 face = abs(normal_local);
	vec2 metres = at.xz;
	vec2 unit = vec2(0.9, 0.9);
	if (face.y < 0.62) {
		metres = vec2(face.x > face.z ? at.z : at.x, at.y);
		unit = vec2(0.9, 0.34);
	}
	vec2 g = metres / unit;
	g.x += 0.5 * mod(floor(g.y), 2.0);
	vec2 f = fract(g);
	vec2 border = min(f, 1.0 - f) * unit;
	float seam = smoothstep(0.01, 0.035, min(border.x, border.y));
	float mottling = noise(metres * 2.6) * 0.6 + noise(metres * 8.0) * 0.4;
	vec3 color = pow(COLOR.rgb, vec3(2.2)) * (0.76 + 0.34 * hash(floor(g)) + 0.2 * mottling) * mix(0.5, 1.0, seam);
	// Rain streaks down the walls.
	float streak = noise(vec2(metres.x * 3.0, metres.y * 0.25));
	color *= 1.0 - 0.3 * smoothstep(0.55, 0.8, streak) * step(face.y, 0.62);
	ALBEDO = color;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
