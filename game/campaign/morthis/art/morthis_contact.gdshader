shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D grain_map : filter_linear, repeat_enable;
varying vec2 metres;

void vertex() {
	metres = VERTEX.xz;
}

void fragment() {
	float weather = textureLod(grain_map, (metres * 2.6 + 0.5) / 256.0, 0.0).r;
	float falloff = 1.0 - smoothstep(0.02, 0.80 + 0.14 * weather, UV.y);
	ALBEDO = vec3(0.040, 0.032, 0.039);
	ALPHA = falloff * falloff * (0.31 + 0.17 * weather);
}
