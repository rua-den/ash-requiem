shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 deep_water : source_color = vec3(0.086, 0.147, 0.174);
uniform vec3 reflected_sky : source_color = vec3(0.22, 0.31, 0.32);
uniform vec3 lap_tint : source_color = vec3(0.32, 0.42, 0.41);

uniform vec4 canal_stations[10]; // centre x, height, station z and width from section_paths.gd
varying vec2 position_xz;

void vertex() {
	position_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

// Ripples propagate from each outlet and stretch down the race.
float tailwater(vec2 position, vec2 outlet, float phase) {
	vec2 delta = position - outlet;
	float reach = length(delta * vec2(0.48, 0.77));
	float wave = sin(reach * 13.4 - TIME * 5.5 + sin(delta.y * 4.3 + phase) * 1.1);
	float shred = sin(delta.x * 11.6 + delta.y * 5.1 + sin(delta.y * 8.7 - TIME * 4.8));
	float ripple = smoothstep(0.38, 0.85, wave * 0.74 + shred * 0.28);
	return ripple * (1.0 - smoothstep(0.20, 2.45, reach)) * smoothstep(-0.86, 0.38, delta.x);
}

void fragment() {
	vec2 water = position_xz;
	// Slow bent fronts run over larger reflected changes in the current.
	float bend = sin(water.x * 0.76 + water.y * 0.21 + TIME * 0.32);
	float stream = sin(water.y * 1.15 + water.x * 0.46 + bend * 1.22 + TIME * 0.63);
	float ruffle = sin(water.y * 3.55 - water.x * 0.83 + stream * 0.98 + bend * 0.33 + TIME * 1.04);
	float drift = sin(water.y * 0.51 - water.x * 0.59 + sin(water.x * 0.38 + TIME * 0.22) + TIME * 0.35);
	float ripple = smoothstep(-0.72, 0.86, stream * 0.58 + ruffle * 0.22 + drift * 0.20);
	float sheen = smoothstep(0.45, 0.97, ruffle) * smoothstep(0.03, 0.78, drift + stream * 0.36);

	// The aqueduct deck's submerged margin and broken reflection soften into deep water.
	vec2 cross_section = vec2(-16.0, 8.6);
	if (water.x < -8.0 && water.y > -77.0 && water.y < -36.0) {
		for (int i = 1; i < 10; i++) {
			vec4 north = canal_stations[i];
			if (water.y >= north.z) {
				vec4 south = canal_stations[i - 1];
				cross_section = mix(south.xw, north.xw, (water.y - south.z) / (north.z - south.z));
				break;
			}
		}
	}
	float bank_distance = abs(abs(water.x - cross_section.x) - 0.5 * cross_section.y);
	float near_aqueduct = smoothstep(-89.5, -87.0, water.y) * (1.0 - smoothstep(-44.0, -41.0, water.y));
	float bank_shadow = near_aqueduct * exp(-bank_distance * (0.92 + 0.14 * bend));
	float broken_lap = smoothstep(0.22, 0.67, stream * 0.52 + ruffle * 0.27 + drift * 0.21);
	float wavelet = 1.0 - smoothstep(0.028, 0.18, abs(bank_distance - 0.20 - stream * 0.06));
	float outer_lap = 1.0 - smoothstep(0.043, 0.15, abs(bank_distance - 1.16 - stream * 0.16 - ruffle * 0.07));
	float lap = near_aqueduct * max(wavelet * broken_lap * 0.57, outer_lap * broken_lap * 0.74);

	vec3 color = mix(deep_water * vec3(0.61, 1.07, 1.09), reflected_sky * vec3(0.75, 1.08, 1.04), 0.10 + 0.22 * ripple + 0.12 * sheen);
	color *= (0.93 + drift * 0.065) * (1.0 - 0.48 * bank_shadow);
	// Local counter-current and broken foam sit directly below the three spill mouths.
	vec2 first = vec2(-22.48, -46.08);
	vec2 second = vec2(-23.89, -53.52);
	vec2 third = vec2(-25.19, -75.53);
	float boil = max(tailwater(water, first, 1.1),
		max(tailwater(water, second, 2.2), tailwater(water, third, 3.3)));
	// Long broken caps converge on the downstream shoulder.
	float entrained = smoothstep(0.70, 0.94, ruffle * 0.59 + drift * 0.24 + stream * 0.24);
	float foam = clamp(boil * 0.85 + lap * 0.43 +
		near_aqueduct * entrained * (0.05 + bank_shadow * 0.32), 0.0, 1.0);
	ALBEDO = mix(mix(color, lap_tint, lap * 0.54), vec3(0.50, 0.65, 0.63), foam);
	EMISSION = vec3(0.14, 0.19, 0.19) * foam;
	ROUGHNESS = 0.39 + bank_shadow * 0.09 - ripple * 0.065;
	SPECULAR = 0.40;

	vec2 slope = vec2(cos(water.x * 0.76 + water.y * 0.21 + TIME * 0.32) * 0.046 + ruffle * 0.022,
		stream * 0.055 + ruffle * 0.032);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(slope.x, 0.0, slope.y, 0.0)).xyz);
}
