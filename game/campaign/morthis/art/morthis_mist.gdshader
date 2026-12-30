shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Cloud banks pass through the lower city at a fixed height below all playable terrain.

uniform sampler2D grain_map : filter_linear, repeat_enable;
uniform vec4 mist : source_color = vec4(0.68, 0.65, 0.66, 1.0);
uniform float density = 0.60;
varying vec2 metres;

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return textureLod(grain_map, (i + f + 0.5) / 256.0, 0.0).r;
}

void vertex() {
	metres = VERTEX.xz;
}

void fragment() {
	vec2 wind = vec2(TIME * 0.085, -TIME * 0.046);
	vec2 band = vec2(dot(metres, vec2(0.047, 0.081)), dot(metres, vec2(-0.163, 0.165)));
	float clouds = noise(band - wind);
	float rags = noise(band * 2.8 + wind * 1.45 + vec2(31.0, 13.0));
	float cover = smoothstep(0.13, 0.81, clouds * 0.69 + rags * 0.31);
	ALBEDO = mist.rgb * mix(0.79, 1.10, cover);
	ALPHA = density * cover;
}
