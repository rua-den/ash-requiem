shader_type spatial;
render_mode blend_mix, depth_draw_never;

uniform vec4 bronze : source_color = vec4(0.55, 0.34, 0.19, 1.0);
uniform vec4 pigment : source_color = vec4(0.43, 0.18, 0.16, 1.0);

float stroke(float distance_to_line, float width) {
	return 1.0 - smoothstep(width, width + 0.035, distance_to_line);
}

void fragment() {
	vec2 p = (UV - 0.5) * 18.0;
	float radius = length(p);
	float angle = atan(p.y, p.x);
	float tick = abs(fract(angle / (TAU / 16.0) + 0.5) - 0.5);
	float outer = stroke(abs(radius - 7.0), 0.043);
	float inner = stroke(abs(radius - 5.85), 0.026);
	float taps = (1.0 - smoothstep(0.034, 0.065, tick)) *
		(smoothstep(5.84, 5.91, radius) - smoothstep(6.24, 6.31, radius));
	float latitude = smoothstep(-1.25, 1.11, p.y);
	float bell_wall = abs(p.x) - mix(1.75, 0.69, latitude);
	float bell_shell = stroke(abs(max(bell_wall, max(p.y - 1.03, -p.y - 1.14))), 0.063);
	float skirt = stroke(abs(p.y + 1.36), 0.048) * (1.0 - smoothstep(1.72, 1.78, abs(p.x)));
	float clapper = stroke(abs(length(p - vec2(0.0, -1.71)) - 0.24), 0.045);
	float compass = stroke(abs(abs(p.x) + abs(p.y) - 3.03), 0.037);
	float wear = fract(sin(dot(floor(p * 60.0), vec2(93.17, 41.23))) * 4575.53);
	float bronze_marks = max(max(outer, taps), max(bell_shell, max(skirt, clapper)));
	float painted_marks = max(inner, compass);
	ALBEDO = mix(pigment.rgb, bronze.rgb, bronze_marks) * mix(0.73, 1.0, wear);
	ROUGHNESS = mix(0.92, 0.64, bronze_marks);
	ALPHA = max(bronze_marks, painted_marks) * mix(0.53, 0.93, wear);
}
