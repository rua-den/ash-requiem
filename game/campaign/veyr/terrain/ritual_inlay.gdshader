shader_type spatial;
render_mode blend_mix, depth_draw_never;

#include "res://game/campaign/veyr/terrain/fractured_basalt.gdshaderinc"

uniform vec4 bronze : source_color = vec4(0.40, 0.29, 0.23, 1.0);
uniform vec4 pigment : source_color = vec4(0.31, 0.24, 0.21, 1.0);

float stroke(float distance_to_line, float width) {
	return 1.0 - smoothstep(width, width + 0.035, distance_to_line);
}

void fragment() {
	vec2 p = (UV - 0.5) * 18.0;
	float radius = length(p);
	float angle = atan(p.y, p.x + 0.00001);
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
	float grit = basalt_weather(p * vec2(19.2, 16.4));
	float wear = basalt_weather(p * 1.31) * 0.74 + basalt_weather(p * 3.6 + 9.1) * 0.26;
	float trace = smoothstep(0.46, 0.67, wear + (grit - 0.5) * 0.19);
	float inset = 0.86 + 0.14 * grit;
	float bronze_marks = max(max(outer * 0.66, taps * 0.62), max(bell_shell, max(skirt, clapper)));
	float painted_marks = max(inner, compass);
	ALBEDO = mix(pigment.rgb, bronze.rgb, bronze_marks) * inset;
	ROUGHNESS = mix(0.97, 0.83, bronze_marks);
	ALPHA = max(bronze_marks, painted_marks * 0.52) * trace * 0.52;
}
