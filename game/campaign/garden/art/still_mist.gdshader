shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Ground mist that has stopped drifting. It lies below every floor.

uniform vec3 mist : source_color = vec3(0.24, 0.26, 0.4);
uniform float density = 0.34;
uniform float scale = 0.085;

varying vec2 at;

// Seeded random texels (made by garden_art.gd): one fetch where a hash would cost several.
uniform sampler2D grain_map : filter_linear, repeat_enable;

float hash(vec2 p) {
	return texelFetch(grain_map, ivec2(floor(p)) & ivec2(255), 0).r;
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return textureLod(grain_map, (i + f + 0.5) / 256.0, 0.0).r;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = at * scale;
	float n = noise(p) * 0.55 + noise(p * 2.7 + 4.0) * 0.3 + noise(p * 6.1 + 11.0) * 0.15;
	ALBEDO = mist;
	ALPHA = smoothstep(0.42, 0.78, n) * density;
}
