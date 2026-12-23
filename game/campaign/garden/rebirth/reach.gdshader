shader_type canvas_item;
// R03 is one painting with both hands. Hers starts in shadow and comes out from her side towards Kane's.

uniform float reach : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float edge = mix(1.06, 0.38, reach);
	float hidden = smoothstep(0.43, 0.50, UV.x) * (1.0 - smoothstep(edge - 0.04, edge + 0.04, UV.x))
		* (1.0 - smoothstep(0.57, 0.68, UV.y));
	COLOR.rgb = mix(COLOR.rgb, vec3(0.074, 0.055, 0.066), hidden);
}
