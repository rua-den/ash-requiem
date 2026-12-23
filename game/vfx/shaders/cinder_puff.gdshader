shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Billboard particle of wispy ash smoke: radial falloff torn apart by noise, with embers glowing inside while young.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 ember : source_color = vec4(1.0, 0.36, 0.08, 1.0);
instance uniform float floor_y = -1000.0;

varying float wy;
varying float phase;
varying float spin;

void vertex() {
	spin = INSTANCE_CUSTOM.x;
	phase = INSTANCE_CUSTOM.y;
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	float c = cos(spin);
	float n = sin(spin);
	VERTEX.xy = mat2(vec2(c, n), vec2(-n, c)) * VERTEX.xy * s;
	wy = (INV_VIEW_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	vec2 offset = vec2(spin * 0.37, spin * 0.71);
	float a = texture(noise_tex, UV * 0.8 + offset).r;
	float b = texture(noise_tex, UV * 1.7 - offset + vec2(0.0, phase * 0.35)).r;
	float body = (1.0 - smoothstep(0.1, 0.95, r + (a - 0.5) * 0.9)) * (1.0 - smoothstep(0.7, 1.0, r));
	float wisp = smoothstep(phase * 0.6 - 0.15, phase * 0.6 + 0.45, b * 0.8 + body * 0.3);
	float glow = pow(1.0 - phase, 4.0) * body * smoothstep(0.55, 0.9, a);
	ALBEDO = COLOR.rgb * (0.7 + 0.6 * a) + ember.rgb * glow * 0.7;
	ALPHA = clamp(body * 1.35, 0.0, 1.0) * wisp * COLOR.a * smoothstep(floor_y, floor_y + 0.3, wy);
}
