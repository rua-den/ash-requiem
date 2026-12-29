shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://game/campaign/veyr/terrain/fractured_basalt.gdshaderinc"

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
	float turn = atan(delta.y, delta.x + 0.001);
	float wave = sin(reach * 16.4 + turn * 2.0 - TIME * 5.5 + sin(delta.y * 4.3 + phase) * 1.1);
	float shred = basalt_weather(position * vec2(6.7, 4.8) + vec2(-TIME * 0.59, 0.0));
	float ripple = smoothstep(0.52, 0.88, wave * 0.68 + shred * 0.41);
	float impact = ripple * (1.0 - smoothstep(0.24, 1.43, reach)) * smoothstep(-0.64, 0.31, delta.x);

	// Return flow curls into the race along the upstream edge of the falling sheet.
	vec2 return_flow = (delta - vec2(0.22, 0.87)) * vec2(0.72, 0.55);
	float radius = length(return_flow);
	float angle = atan(return_flow.y, return_flow.x + 0.00001);
	float twist = angle + radius * 4.1 + phase;
	float crest = abs(sin(radius * 9.4 - twist + TIME * 1.23 + (shred - 0.5) * 0.44));
	float arc = (1.0 - smoothstep(0.12, 0.30, crest)) * smoothstep(-0.28, 0.78, sin(twist + TIME * 0.67));
	float froth = arc * smoothstep(0.13, 0.39, radius) * (1.0 - smoothstep(0.92, 1.86, radius));
	froth *= (0.46 + 0.54 * shred) * smoothstep(-1.42, -0.43, delta.x);
	return max(impact, froth * 0.83);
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
	vec2 current = vec2(bank_distance, water.y);
	float threads = basalt_weather(current * vec2(5.7, 1.94) + vec2(stream * 0.61, -TIME * 0.43));
	float eddy = basalt_weather(current * vec2(2.1, 0.63) + vec2(0.0, -TIME * 0.18));
	float washed = bank_distance + 0.29 * stream + 0.17 * ruffle + (eddy - 0.5) * 0.72;
	float wavelet = 1.0 - smoothstep(0.023, 0.115, abs(washed - 0.42));
	float outer_lap = 1.0 - smoothstep(0.029, 0.153, abs(washed - 0.99 - eddy * 0.44));
	float broken_lap = smoothstep(0.31, 0.69, threads * 0.67 + eddy * 0.32);
	float lap = near_aqueduct * max(wavelet * broken_lap, outer_lap * broken_lap * 0.71);

	vec3 color = mix(deep_water * vec3(0.61, 1.07, 1.09), reflected_sky * vec3(0.75, 1.08, 1.04), 0.10 + 0.22 * ripple + 0.12 * sheen);
	color *= (0.93 + drift * 0.065) * (1.0 - 0.48 * bank_shadow);
	// Local counter-current and broken foam sit directly below the three spill mouths.
	vec2 first = vec2(-22.48, -46.08);
	vec2 second = vec2(-23.89, -53.52);
	vec2 third = vec2(-25.19, -75.53);
	float boil = max(tailwater(water, first, 1.1),
		max(tailwater(water, second, 2.2), tailwater(water, third, 3.3)));
	// Long broken caps converge on the downstream shoulder.
	float entrained = smoothstep(0.60, 0.83, threads * 0.55 + 0.31 * ruffle + 0.22 * eddy);
	float foam = clamp(boil * 0.82 + lap * 0.56 +
		near_aqueduct * entrained * exp(-bank_distance * 1.32) * 0.48, 0.0, 1.0);
	vec3 shallow = vec3(0.059, 0.289, 0.275);
	color = mix(color, shallow, near_aqueduct * eddy * exp(-bank_distance * 0.79));
	ALBEDO = mix(mix(color, lap_tint, lap * 0.52), vec3(0.58, 0.75, 0.70), foam);
	EMISSION = vec3(0.13, 0.24, 0.22) * foam;
	ROUGHNESS = 0.39 + bank_shadow * 0.09 - ripple * 0.065;
	SPECULAR = 0.40;

	vec2 slope = vec2(cos(water.x * 0.76 + water.y * 0.21 + TIME * 0.32) * 0.046 + ruffle * 0.022,
		stream * 0.055 + ruffle * 0.032);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(slope.x, 0.0, slope.y, 0.0)).xyz);
}
