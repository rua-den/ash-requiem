shader_type spatial;
render_mode unshaded, cull_disabled;
// Emissive lantern window with a gentle flicker.
uniform vec4 glow : source_color = vec4(1.0, 0.55, 0.2, 1.0);
uniform float energy = 5.0;
uniform float seed = 0.0;

void fragment() {
	float fl = 0.85 + 0.15 * sin(TIME * 9.0 + seed) * sin(TIME * 5.3 + seed * 2.0);
	ALBEDO = glow.rgb * energy * fl;
}
