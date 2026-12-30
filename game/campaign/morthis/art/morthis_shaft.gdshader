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
	float across = UV.x * 2.0 - 1.0;
	float streak = textureLod(grain_map, (vec2(UV.x * 21.0 + floor(at.x * 0.18), at.y * 0.36 + at.z * 0.21) + 0.5) / 256.0, 0.0).r;
	float veil = textureLod(grain_map, (vec2(UV.x * 5.7 + 11.0, at.y * 0.19 - TIME * 0.18) + 0.5) / 256.0, 0.0).r;
	float column = exp(-5.8 * across * across) * (1.0 - smoothstep(0.78, 1.0, abs(across)));
	float height = (1.0 - smoothstep(0.37, 1.0, UV.y)) * smoothstep(0.0, 0.15, UV.y);
	ALBEDO = light;
	ALPHA = column * height * strength * (0.68 + 0.21 * streak + 0.11 * veil);
}
