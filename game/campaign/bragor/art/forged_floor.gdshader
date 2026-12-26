shader_type spatial;
render_mode specular_schlick_ggx;
uniform vec4 iron : source_color = vec4(0.353, 0.334, 0.347, 1.0);
uniform vec4 ash : source_color = vec4(0.419, 0.397, 0.397, 1.0);
uniform vec4 seam : source_color = vec4(0.222, 0.218, 0.246, 1.0);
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
	ALBEDO = mix(plate, seam.rgb, joint * 0.75);
	ROUGHNESS = 0.88;
	METALLIC = 0.13;
}
