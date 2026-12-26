shader_type spatial;
render_mode specular_schlick_ggx;
uniform vec4 iron : source_color = vec4(0.353, 0.334, 0.347, 1.0);
uniform vec4 ash : source_color = vec4(0.419, 0.397, 0.397, 1.0);
uniform vec4 seam : source_color = vec4(0.222, 0.218, 0.246, 1.0);
uniform sampler2D grain_map : filter_linear, repeat_enable;
varying vec2 floor_xz;

void vertex() {
	floor_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	// Broad iron slabs, nearly flush with the tread. No moving textures, saturation or danger-like rings.
	vec2 metres = floor_xz;
	float row = floor(metres.y / 2.8);
	metres.x += mod(row, 2.0) * 1.8;
	vec2 tile = metres / vec2(3.6, 2.8);
	vec2 cell = fract(tile);
	vec2 distance_edge = min(cell, 1.0 - cell) * vec2(3.6, 2.8);
	float edge = min(distance_edge.x, distance_edge.y);
	float aa = max(fwidth(edge), 0.006);
	float joint = 1.0 - smoothstep(0.011, 0.018 + aa, edge);
	vec2 id = floor(tile);
	float cast = fract(sin(dot(id, vec2(21.13, 73.59))) * 953.4);
	float wash = 0.24 + cast * 0.44 + 0.13 * sin(floor_xz.y * 0.85 + sin(floor_xz.x * 2.0));
	vec3 plate = mix(iron.rgb, ash.rgb, wash);
	float scale = texture(grain_map, floor_xz * 0.011).r;
	float pits = texture(grain_map, floor_xz * 0.061 + 0.08).r;
	float file_marks = texture(grain_map, floor_xz * vec2(0.024, 0.162) + 0.391).r;
	float silt = (0.53 + scale * 0.28 + pits * 0.13 + file_marks * 0.12);
	float perimeter = smoothstep(4.0, 8.0, abs(floor_xz.x));
	vec3 cured = plate * mix(0.65, 0.53, perimeter) * silt;
	vec3 oxide = cured * vec3(1.18, 0.87, 0.78);
	cured = mix(cured, oxide, smoothstep(0.46,0.79,scale) * (0.24 + perimeter * 0.45));
	// Two square-headed fasteners per plate, restricted to the outer trim and never luminous.
	vec2 bolt = vec2(abs(cell.x-0.5), abs(cell.y-0.5));
	float stud = step(0.425, bolt.x) * step(0.369, bolt.y) * (1.0 - step(0.461, bolt.x)) * (1.0 - step(0.413, bolt.y));
	cured = mix(cured, cured * 0.56, stud * perimeter);
	ALBEDO = mix(cured, seam.rgb * 0.44, joint * 0.46);
	ROUGHNESS = 0.88;
	METALLIC = 0.13;
}
