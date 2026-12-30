// Shared coursing, mottling and rain streaks for both masonry variants.

#ifdef MORTHIS_BRIDGE_FADE
uniform float solid = 1.0;
#else
uniform vec3 mourner_origin;
uniform mat3 mourner_inverse;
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

float gaussian(float x) {
	return exp(-x * x);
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
	float relief = (mottling - 0.5) * 0.012 + (seam - 1.0) * 0.012;
	float effigy = 0.0;
#ifndef MORTHIS_BRIDGE_FADE
	// The carved plane uses its own alpha tag. Preserve the large fractures on the other stonework.
	effigy = 1.0 - step(0.006, abs(COLOR.a - 0.03137));
#endif
	// Rain streaks down the walls.
	float streak = noise(vec2(metres.x * 3.0, metres.y * 0.25));
	color *= 1.0 - mix(0.3, 0.10, effigy) * smoothstep(0.55, 0.8, streak) * step(face.y, 0.62);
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
		float split = (1.0 - smoothstep(0.014, 0.053, cleave)) * weathering * mix(1.0, 0.26, effigy);
		cliff *= 1.0 - effigy;
		color *= (0.86 + 0.32 * veins + fleck * 0.10)
			* (1.0 - split * 0.46) * (1.0 - cliff * seam_depth * (0.14 + veins * 0.23));
		relief += (veins - 0.5) * 0.022 - split * 0.009 - cliff * seam_depth * 0.014;
	}
#ifndef MORTHIS_BRIDGE_FADE
	if (effigy > 0.5) {
		// Patina in the recesses follows the same curves as the relief mesh.
		vec2 carving = (mourner_inverse * (at - mourner_origin)).xy;
		float x = abs(carving.x);
		float y = carving.y;
		float eye_offset = x - 0.82;
		float eye = y - (0.193 - eye_offset * 0.18 - eye_offset * eye_offset * 0.44);
		float lid = gaussian(eye / 0.057) * (1.0 - smoothstep(0.28, 0.58, abs(x - 0.83)));
		float socket = gaussian((x - 0.85) / 0.54) * gaussian((y - 0.34) / 0.25);
		float lip = y + 1.20 + 0.12 * x * x;
		float mouth = gaussian(lip / 0.062) * (1.0 - smoothstep(0.32, 0.68, x));
		float nostril = gaussian((x - 0.24) / 0.12) * gaussian((y + 0.64) / 0.075);
		color *= (0.92 - 0.22 * socket) * (1.0 - max(max(lid * 0.62, mouth * 0.56), nostril * 0.39));
	}
	vec3 u = cross(dFdy(VERTEX), NORMAL);
	vec3 v = cross(NORMAL, dFdx(VERTEX));
	float det = dot(dFdx(VERTEX), u);
	NORMAL = normalize(max(abs(det), 0.000001) * NORMAL - sign(det) * (dFdx(relief) * u + dFdy(relief) * v));
#endif
	ALBEDO = color;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
