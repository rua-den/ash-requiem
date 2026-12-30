shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Pale light standing in the dust: soft at its sides, strongest high up, thinning to nothing at the floor.

uniform vec3 light : source_color = vec3(1.0, 0.9, 0.7);
uniform float strength = 0.26;
uniform sampler2D grain_map : filter_linear, repeat_enable;
varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float across = 1.0 - abs(UV.x * 2.0 - 1.0);
	ALBEDO = light;
	float streak = textureLod(grain_map, vec2(UV.x * 19.0 + floor(at.x * 0.18), at.y * 0.46 + at.z * 0.21) / 256.0, 0.0).r;
	float lint = 0.65 + 0.35 * streak;
	ALPHA = across * across * (1.0 - smoothstep(0.34, 1.0, UV.y)) * smoothstep(0.0, 0.18, UV.y) * strength * lint;
}
