shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// The ash silhouette left behind: a soft hooded figure that burns away from the top and drifts apart.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 ash : source_color = vec4(0.07, 0.045, 0.075, 1.0);
uniform vec4 ember : source_color = vec4(1.0, 0.34, 0.07, 1.0);
instance uniform float progress = 0.0;
instance uniform float floor_y = -1000.0;

varying float wy;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX.xy *= vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	wy = (INV_VIEW_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float a = texture(noise_tex, UV * vec2(1.1, 0.8) + vec2(0.0, progress * 0.5)).r;
	float b = texture(noise_tex, UV * vec2(2.6, 1.9) + vec2(0.31, progress * 0.9)).r;
	vec2 p = UV - vec2(0.5);
	p.x += (a - 0.5) * (0.08 + progress * 0.3);
	// Cloak widening toward the hem, plus a hood.
	float hem = mix(0.13, 0.3, smoothstep(-0.2, 0.35, p.y));
	float cloak = length(vec2(p.x / hem, (p.y - 0.08) / 0.38));
	float hood = length(vec2(p.x / 0.14, (p.y + 0.27) / 0.12));
	float body = 1.0 - smoothstep(0.55, 1.2, min(cloak, hood));
	float n = a * 0.55 + b * 0.45;
	float burn = progress * 1.15 - 0.1 + (0.5 - UV.y) * 0.35;
	float left = smoothstep(burn - 0.05, burn + 0.12, n);
	float rim = left * (1.0 - smoothstep(burn, burn + 0.11, n)) * smoothstep(0.02, 0.2, progress);
	ALBEDO = ash.rgb + ember.rgb * rim * rim * 1.2;
	ALPHA = body * left * (1.0 - progress * progress) * 0.85 * smoothstep(floor_y, floor_y + 0.25, wy);
}
