shader_type spatial;
render_mode diffuse_burley;

uniform vec4 stone_color : source_color = vec4(0.52, 0.47, 0.42, 1.0);
uniform vec4 deposit_color : source_color = vec4(0.21, 0.22, 0.20, 1.0);
varying vec3 world_position;
varying vec3 world_normal;

float hash_cell(vec2 cell) {
	return fract(sin(dot(cell, vec2(53.193, 127.111))) * 3129.238);
}

float weather(vec2 p) {
	vec2 tile = floor(p);
	vec2 blend = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash_cell(tile), hash_cell(tile + vec2(1.0, 0.0)), blend.x),
		mix(hash_cell(tile + vec2(0.0, 1.0)), hash_cell(tile + vec2(1.0, 1.0)), blend.x), blend.y);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 face = abs(normalize(world_normal));
	vec2 metres = world_position.xz;
	vec2 unit = vec2(1.32, 1.71);
	if (face.y < 0.62) {
		metres = vec2(face.x > face.z ? world_position.z : world_position.x, world_position.y);
		unit = vec2(1.45, 0.48);
	}
	vec2 stone = metres / unit;
	stone.x += 0.5 * mod(floor(stone.y), 2.0);
	vec2 offset = fract(stone);
	vec2 border = min(offset, 1.0 - offset) * unit;
	float seam = smoothstep(0.009, 0.027, min(border.x, border.y));
	float mottling = hash_cell(floor(stone));
	float speckle = hash_cell(floor(metres * 32.0));
	float deposit = smoothstep(0.27, 0.79, weather(metres * 0.37) * 0.74 + weather(metres * 1.74) * 0.26);
	vec3 worn_color = mix(stone_color.rgb, deposit_color.rgb, deposit * 0.48);
	ALBEDO = worn_color * (0.83 + 0.20 * mottling + 0.05 * speckle) * mix(0.58, 1.0, seam);
	ROUGHNESS = mix(0.80, 0.95, deposit);
}
