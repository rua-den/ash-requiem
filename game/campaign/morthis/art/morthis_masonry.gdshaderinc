// Shared coursing, mottling and rain streaks for both masonry variants.

#ifdef MORTHIS_BRIDGE_FADE
uniform float solid = 1.0;
#endif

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
#ifdef MORTHIS_BRIDGE_FADE
	if (solid < 0.999) {
		// Interleaved gradient noise: an even screen-door without a visible grid.
		float threshold = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (threshold > solid) {
			discard;
		}
	}
#endif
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
	// Low alpha selects uncut stone. Both variants remain opaque.
	float seam = mix(1.0, smoothstep(0.006, 0.025, min(border.x, border.y)), COLOR.a);
	float mottling = noise(metres * 2.6) * 0.6 + noise(metres * 8.0) * 0.4;
	vec3 color = pow(COLOR.rgb, vec3(2.2)) * (0.76 + 0.34 * mix(0.5, hash(floor(g)), COLOR.a) + 0.2 * mottling) * mix(0.65, 1.0, seam);
	// Rain streaks down the walls.
	float streak = noise(vec2(metres.x * 3.0, metres.y * 0.25));
	color *= 1.0 - 0.3 * smoothstep(0.55, 0.8, streak) * step(face.y, 0.62);
	// Uncut stone shares shifts of mineral tone and hairline faults across
	// the joins between the fragments of the effigies and the broken rims.
	if (COLOR.a < 0.24) {
		vec3 weighted = max(face - 0.14, vec3(0.0));
		weighted /= max(weighted.x + weighted.y + weighted.z, 0.001);
		float veins = noise(at.zy * 0.92) * weighted.x + noise(at.xz * 0.92) * weighted.y
			+ noise(at.xy * 0.92) * weighted.z;
		float fleck = noise(metres * 16.0);
		float cleave = abs(fract(at.y * 0.37 + at.z * 0.11 - at.x * 0.23 + veins * 0.76) - 0.5);
		float weathering = smoothstep(0.30, 0.76, veins);
		float bedding = at.y * 3.8 + at.x * 0.23 - at.z * 0.32 + veins * 0.68;
		float seam_depth = 1.0 - smoothstep(0.021, 0.15, abs(fract(bedding) - 0.5));
		float cliff = smoothstep(0.014, 0.05, COLOR.a) * (1.0 - smoothstep(0.63, 0.95, face.y));
		color *= (0.86 + 0.32 * veins + fleck * 0.10)
			* (1.0 - (1.0 - smoothstep(0.014, 0.053, cleave)) * weathering * 0.47)
			* (1.0 - cliff * seam_depth * (0.13 + veins * 0.23));
	}
	ALBEDO = color;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
