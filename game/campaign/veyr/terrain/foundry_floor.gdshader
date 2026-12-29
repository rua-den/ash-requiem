shader_type spatial;
render_mode diffuse_burley;

#include "res://game/campaign/veyr/terrain/fractured_basalt.gdshaderinc"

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

	vec3 stone = mix(vec3(0.133, 0.103, 0.084), vec3(0.253, 0.188, 0.149), worn);
	float workbay = shop * smoothstep(4.6, 6.3, across + (worn - 0.5) * 1.2);
	vec3 apron = mix(vec3(0.057, 0.062, 0.075), vec3(0.159, 0.138, 0.118), worn);
	stone = mix(stone, apron, workbay * 0.92);

	// Interrupted drag marks curl from the casting bench to the nearest cover.
	float run = clamp((metres.y + 2.8) / 7.8, 0.0, 1.0);
	float trail_x = mix(-2.0, -7.75, run * run);
	float offset = abs(metres.x - trail_x);
	float track = max(1.0 - smoothstep(0.034, 0.13, abs(offset - 0.26)),
		(1.0 - smoothstep(0.22, 0.70, offset)) * 0.43);
	float traced = smoothstep(-3.3, -1.9, metres.y) * (1.0 - smoothstep(4.4, 5.6, metres.y));
	stone = mix(stone, vec3(0.12, 0.076, 0.052), traced * track * (0.29 + 0.6 * worn));
	float oxide = weather(metres * vec2(3.29, 4.63) + vec2(worn, 0.0));
	vec2 warped = metres + vec2(oxide, worn) * 0.16;
	vec2 plate = basalt_fracture(vec2(dot(warped, vec2(0.54, 0.25)),
		dot(warped, vec2(-0.21, 0.71))));
	vec2 fractures = basalt_chips(plate);
	float slag = smoothstep(0.37, 0.71, worn * 0.67 + oxide * 0.33);
	stone *= 0.77 + 0.24 * oxide + 0.23 * plate.y - 0.35 * fractures.x + 0.21 * fractures.y;
	stone = mix(stone, vec3(0.033, 0.030, 0.034), slag * 0.26);
	float rim = abs(length((metres - vec2(3.0, -10.0)) * vec2(1.1, 0.49)) - 5.8);
	float arc = (1.0 - smoothstep(0.035, 0.10, abs(rim - 0.17))) * smoothstep(0.2, 0.58, worn);
	stone *= 1.0 - arc * 0.23;

	// Low contrast burnished bed for the amber warning and the hot strike.
	float hammer = (1.0 - smoothstep(1.68, 2.0, abs(metres.x - hammer_center_x))) *
		smoothstep(-19.7, -18.8, metres.y) * (1.0 - smoothstep(-13.3, -12.3, metres.y));
	stone = mix(stone, vec3(0.100, 0.074, 0.061), hammer * 0.22);
	ALBEDO = stone * (0.95 + 0.090 * grain);
	EMISSION = vec3(0.012, 0.0085, 0.006) * (1.0 - 0.55 * slag);
	ROUGHNESS = mix(0.84, 0.98, worn);
}
