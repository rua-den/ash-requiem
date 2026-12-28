shader_type spatial;
render_mode diffuse_burley;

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
	vec2 unit = vec2(1.32, 1.58);
	vec2 slabs = metres / unit;
	slabs.x += 0.5 * mod(floor(slabs.y), 2.0);
	vec2 rim = min(fract(slabs), 1.0 - fract(slabs)) * unit;
	float seam = smoothstep(0.009, 0.035, min(rim.x, rim.y));
	float worn = weather(metres * 0.64) * 0.75 + weather(metres * 3.3) * 0.25;
	float grain = hash_cell(floor(metres * 29.0));

	vec3 stone = mix(vec3(0.31, 0.29, 0.32), vec3(0.44, 0.41, 0.42), worn);
	float workbay = shop * smoothstep(4.6, 6.3, across + (worn - 0.5) * 1.2);
	vec3 apron = mix(vec3(0.20, 0.24, 0.29), vec3(0.32, 0.36, 0.39), worn);
	stone = mix(stone, apron, workbay * 0.92);

	// Interrupted drag marks curl from the casting bench to the nearest cover.
	float run = clamp((metres.y + 2.8) / 7.8, 0.0, 1.0);
	float trail_x = mix(-2.0, -7.75, run * run);
	float offset = abs(metres.x - trail_x);
	float track = max(1.0 - smoothstep(0.034, 0.13, abs(offset - 0.26)),
		(1.0 - smoothstep(0.22, 0.70, offset)) * 0.43);
	float traced = smoothstep(-3.3, -1.9, metres.y) * (1.0 - smoothstep(4.4, 5.6, metres.y));
	stone = mix(stone, vec3(0.34, 0.22, 0.17), traced * track * (0.29 + 0.6 * worn));

	// Low contrast burnished bed for the amber warning and the hot strike.
	float hammer = (1.0 - smoothstep(1.68, 2.0, across)) *
		smoothstep(-19.7, -18.8, metres.y) * (1.0 - smoothstep(-13.3, -12.3, metres.y));
	stone = mix(stone, vec3(0.25, 0.23, 0.26), hammer * 0.60);
	seam = mix(seam, 0.96, hammer * 0.55);
	ALBEDO = stone * (0.90 + 0.15 * hash_cell(floor(slabs)) + 0.060 * grain) * mix(0.51, 1.0, seam);
	ROUGHNESS = mix(0.84, 0.98, worn);
}
