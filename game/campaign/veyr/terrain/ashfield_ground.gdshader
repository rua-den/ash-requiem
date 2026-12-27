shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Ash Field only: compacted ash on the old avenue, not a new tiled arena.
// Keep the broad play lane low-frequency and quiet; broken masonry is only
// occasionally visible under the ash, with warmer drift and gravel at the shoulders.
uniform vec4 lane_color : source_color = vec4(0.40, 0.37, 0.33, 1.0);
uniform vec4 shoulder_color : source_color = vec4(0.30, 0.29, 0.28, 1.0);
uniform vec4 buried_stone : source_color = vec4(0.42, 0.39, 0.35, 1.0);
varying vec3 at;
varying vec3 normal_world;

float hash_cell(vec2 cell) {
	return fract(sin(dot(cell, vec2(53.193, 127.111))) * 3129.238);
}

float drift(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash_cell(cell), hash_cell(cell + vec2(1.0, 0.0)), f.x),
		mix(hash_cell(cell + vec2(0.0, 1.0)), hash_cell(cell + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_world = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec2 p = at.xz;
	float cloud = drift(p * 0.29);
	// Soft compacted surface across most of the walkable 14 m span.
	float lane = 1.0 - smoothstep(3.1, 6.9, abs(p.x + 0.65 * (cloud - 0.5)));
	float grain = hash_cell(floor(p * 15.0));
	vec3 ash = mix(shoulder_color.rgb, lane_color.rgb, lane);
	ash *= 0.92 + 0.14 * cloud + 0.035 * grain;
	// Sparse buried slabs survive more often toward the old gate than the southern ash.
	vec2 stone = p / vec2(1.72, 1.24);
	stone.x += 0.5 * mod(floor(stone.y), 2.0);
	vec2 edge = min(fract(stone), 1.0 - fract(stone));
	float masonry = smoothstep(0.40, 0.82, hash_cell(floor(stone) + 13.0));
	masonry *= smoothstep(0.26, 0.69, cloud) * lane * (0.18 + 0.82 * (1.0 - smoothstep(-9.0, 5.0, p.y)));
	float slab = smoothstep(0.015, 0.043, min(edge.x, edge.y));
	vec3 stone_color = buried_stone.rgb * (0.86 + 0.18 * hash_cell(floor(stone)));
	ash = mix(ash, stone_color, masonry * slab * 0.62);
	ash *= 1.0 - masonry * (1.0 - slab) * 0.16;
	// Fine grains never dominate the live combat silhouette; the side cut is darker.
	ALBEDO = ash * mix(0.62, 1.0, smoothstep(0.10, 0.75, abs(normal_world.y)));
	ROUGHNESS = 0.94;
	SPECULAR = 0.12;
}
