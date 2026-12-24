shader_type canvas_item;
render_mode blend_mix;
// The instant the world holds its breath: the frame darkens toward its edges, never to black and never white.

uniform float amount = 0.0;
uniform vec4 ink : source_color = vec4(0.03, 0.01, 0.02, 1.0);
uniform vec2 centre = vec2(0.5, 0.5);

void fragment() {
	vec2 p = (UV - centre) * vec2(1.6, 1.0);
	float edge = smoothstep(0.08, 0.75, length(p));
	COLOR = vec4(ink.rgb, amount * mix(0.22, 0.78, edge));
}
