shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://game/campaign/veyr/terrain/fractured_basalt.gdshaderinc"

uniform vec3 deep_water : source_color = vec3(0.064, 0.143, 0.159);
uniform vec3 reflected_sky : source_color = vec3(0.19, 0.34, 0.35);
uniform vec3 lap_tint : source_color = vec3(0.32, 0.42, 0.41);
uniform vec4 canal_stations[10]; // centre x, height, station z and width from section_paths.gd
varying vec2 position_xz;

void vertex() {
	position_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

vec2 aqueduct_distance(vec2 at) {
	vec2 cross_section = vec2(-16.0, 8.6);
	if (at.y > -77.0 && at.y < -36.0) {
		for (int i = 1; i < 10; i++) {
			vec4 north = canal_stations[i];
			if (at.y >= north.z) {
				vec4 south = canal_stations[i - 1];
				cross_section = mix(south.xw, north.xw, (at.y - south.z) / (north.z - south.z));
				break;
			}
		}
	}
	return vec2(abs(abs(at.x - cross_section.x) - 0.5 * cross_section.y),
		smoothstep(-90.0, -86.0, at.y) * (1.0 - smoothstep(-42.0, -37.0, at.y)));
}

vec2 eddy(vec2 at, vec2 centre, float phase) {
	vec2 drift = (at - centre) * vec2(1.03, 0.83);
	float radius = length(drift);
	if (radius > 2.80) {
		return vec2(0.0);
	}
	float angle = atan(drift.y, drift.x + 0.0001);
	float angle_time = angle + TIME * 0.69 + phase;
	vec2 wrapped = vec2(cos(angle_time), sin(angle_time));
	float churn = basalt_weather(wrapped * (3.9 + radius * 4.5) + radius * 4.7);
	float filament = sin(radius * 15.2 + angle_time * 3.0 + churn * 2.6);
	float curls_break = smoothstep(0.13, 0.73, churn);
	float curl = curls_break * smoothstep(0.42, 0.96, filament * 0.46 + churn * 0.74)
		* smoothstep(0.27, 0.83, radius) * (1.0 - smoothstep(1.39, 2.72, radius));
	return vec2(curl, 1.0 - smoothstep(0.10, 0.93, radius));
}

void fragment() {
	vec2 water = position_xz;
	vec2 shore = aqueduct_distance(water);
	float bank = shore.x;
	float near_aqueduct = shore.y;
	float drift = basalt_weather(water * vec2(0.31, 0.13) + vec2(0.0, TIME * 0.11));
	float race = near_aqueduct * exp(-bank * 0.24);
	vec2 flow = water + vec2(drift * 1.48, TIME * (0.30 + 0.17 * race));
	float swell = basalt_weather(flow * vec2(0.84, 0.39));
	float broken = basalt_weather(flow * vec2(2.47, 1.15) + vec2(swell * 1.6, 0.0));
	float chop = basalt_weather(flow * vec2(7.1, 3.1) + vec2(broken * 0.86, -TIME * 0.34));
	float brightness = smoothstep(0.12, 0.98, swell * 0.53 + broken * 0.28 + chop * 0.19);
	float crest = smoothstep(0.59, 0.86, broken * 0.48 + chop * 0.34 + swell * 0.28);

	float wash = bank + (broken - 0.5) * 0.87 + (swell - 0.5) * 0.85;
	float seam = 1.0 - smoothstep(0.045, 0.32, abs(wash - 0.37 - chop * 0.32));
	float lap = near_aqueduct * seam * smoothstep(0.24, 0.84, broken * 0.48 + chop * 0.68);
	vec2 curl = max(eddy(water, vec2(-23.62, -43.92), 1.12), eddy(water, vec2(-24.04, -50.10), 2.31));
	float shadow = near_aqueduct * exp(-bank * 1.28);
	vec3 base = mix(deep_water, reflected_sky, brightness * 0.48 + crest * 0.10);
	vec3 green = vec3(0.056, 0.251, 0.251);
	base = mix(base, green, race * (0.13 + 0.43 * swell));
	base *= 1.0 - shadow * 0.46 - curl.y * 0.66;
	float fizz = race * crest * smoothstep(0.44, 0.83, swell) * 0.79;
	float foam = clamp(fizz * 0.56 + lap * 0.58 + curl.x * 0.76, 0.0, 1.0);
	ALBEDO = mix(mix(base, lap_tint, lap * 0.25), vec3(0.69, 0.82, 0.79), foam);
	EMISSION = vec3(0.12, 0.23, 0.23) * foam + green * curl.x * 0.22;
	ROUGHNESS = 0.36 + shadow * 0.13 + foam * 0.20;
	SPECULAR = 0.44;
	NORMAL = basalt_relief(VERTEX, NORMAL, (swell * 0.55 + broken * 0.34 + chop * 0.11) * 0.115);
}
