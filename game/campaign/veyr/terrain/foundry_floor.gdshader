shader_type spatial;
render_mode diffuse_burley;

uniform float hammer_center_x = 0.0;
varying vec2 metres;

float hash_cell(vec2 at) {
	return fract(sin(dot(at, vec2(43.17, 117.93))) * 43571.31);
}

float weather(vec2 at) {
	vec2 cell = floor(at);
	vec2 t = smoothstep(0.0, 1.0, fract(at));
	return mix(mix(hash_cell(cell), hash_cell(cell + vec2(1.0, 0.0)), t.x),
		mix(hash_cell(cell + vec2(0.0, 1.0)), hash_cell(cell + vec2(1.0, 1.0)), t.x), t.y);
}

void vertex() {
	metres = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float across = abs(metres.x);
	float shop = smoothstep(-30.0, -25.0, metres.y);
	float worn = weather(metres * 0.64) * 0.75 + weather(metres * 3.3) * 0.25;
	float grain = hash_cell(floor(metres * 29.0));

	vec3 stone = mix(vec3(0.15, 0.105, 0.089), vec3(0.31, 0.215, 0.157), worn);
	float workbay = shop * smoothstep(4.6, 6.3, across + (worn - 0.5) * 1.2);
	vec3 apron = mix(vec3(0.10, 0.108, 0.123), vec3(0.24, 0.212, 0.19), worn);
	stone = mix(stone, apron, workbay * 0.92);

	// Interrupted drag marks curl from the casting bench to the nearest cover.
	float run = clamp((metres.y + 2.8) / 7.8, 0.0, 1.0);
	float trail_x = mix(-2.0, -7.75, run * run);
	float offset = abs(metres.x - trail_x);
	float track = max(1.0 - smoothstep(0.034, 0.13, abs(offset - 0.26)),
		(1.0 - smoothstep(0.22, 0.70, offset)) * 0.43);
	float traced = smoothstep(-3.3, -1.9, metres.y) * (1.0 - smoothstep(4.4, 5.6, metres.y));
	stone = mix(stone, vec3(0.34, 0.22, 0.17), traced * track * (0.29 + 0.6 * worn));
	float oxide = weather(metres * vec2(3.29, 4.63) + vec2(worn, 0.0));
	float single_edge = abs(fract(0.73 * metres.y + 0.33 * metres.x + 0.19 * oxide) - 0.5);
	float split = (1.0 - smoothstep(0.008, 0.047, single_edge)) * smoothstep(0.52, 0.83, worn * 0.38 + oxide * 0.62);
	stone *= 0.78 + 0.33 * oxide - 0.15 * split;
	float rim = abs(length((metres - vec2(3.0, -10.0)) * vec2(1.1, 0.49)) - 5.8);
	float arc = (1.0 - smoothstep(0.035, 0.10, abs(rim - 0.17))) * smoothstep(0.2, 0.58, worn);
	stone *= 1.0 - arc * 0.23;

	// Low contrast burnished bed for the amber warning and the hot strike.
	float hammer = (1.0 - smoothstep(1.68, 2.0, abs(metres.x - hammer_center_x))) *
		smoothstep(-19.7, -18.8, metres.y) * (1.0 - smoothstep(-13.3, -12.3, metres.y));
	stone = mix(stone, vec3(0.16, 0.125, 0.114), hammer * 0.60);
	ALBEDO = stone * (0.95 + 0.090 * grain);
	ROUGHNESS = mix(0.84, 0.98, worn);
}
