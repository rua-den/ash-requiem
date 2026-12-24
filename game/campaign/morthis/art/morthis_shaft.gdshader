shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Pale light standing in the dust: soft at its sides, strongest high up, thinning to nothing at the floor.

uniform vec3 light : source_color = vec3(1.0, 0.9, 0.7);
uniform float strength = 0.2;

void fragment() {
	float across = 1.0 - abs(UV.x * 2.0 - 1.0);
	ALBEDO = light;
	ALPHA = across * across * (1.0 - smoothstep(0.35, 1.0, UV.y)) * smoothstep(0.0, 0.18, UV.y) * strength;
}
