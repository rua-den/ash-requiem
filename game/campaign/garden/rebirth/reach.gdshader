shader_type canvas_item;
// R03 is one painting with both hands already clasped, so nothing moves and nothing is cut out: her arm and hand
// start in soft shadow, his open hand fully lit, and light then rises from her side towards his.

uniform float reach : hint_range(0.0, 1.0) = 0.0;

// Distance to a thick line, in the painting's own 1920x1080 coordinates.
float arm(vec2 p, vec2 a, vec2 b, float radius) {
	vec2 ab = b - a;
	float t = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
	return distance(p, a + ab * t) - radius;
}

void fragment() {
	vec2 p = UV * vec2(1920.0, 1080.0);
	float d = arm(p, vec2(2050.0, 290.0), vec2(1480.0, 560.0), 125.0); // forearm
	d = min(d, arm(p, vec2(1480.0, 560.0), vec2(1220.0, 500.0), 95.0)); // wrist and palm
	d = min(d, arm(p, vec2(1200.0, 460.0), vec2(1080.0, 440.0), 55.0)); // knuckles
	d = min(d, arm(p, vec2(1060.0, 450.0), vec2(960.0, 560.0), 42.0)); // fingers
	d = min(d, arm(p, vec2(1200.0, 575.0), vec2(1100.0, 590.0), 40.0)); // thumb
	float hers = 1.0 - smoothstep(-15.0, 130.0, d);
	float edge = mix(1.35, 0.42, reach);
	float shown = smoothstep(edge - 0.35, edge, UV.x); // the light, coming in from the right
	COLOR.rgb *= 1.0 - 0.83 * hers * (1.0 - shown);
}
