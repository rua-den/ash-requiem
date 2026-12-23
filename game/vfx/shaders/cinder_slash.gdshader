shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
// Arrival cut: a billboard crescent with needle tips that sweeps open, thins and fades.
uniform vec4 edge : source_color = vec4(0.85, 0.07, 0.05, 1.0);
uniform vec4 core : source_color = vec4(1.0, 0.72, 0.45, 1.0);
instance uniform float progress = 0.0;
instance uniform float roll = -0.5;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX.xy *= vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * vec2(1.0, -1.0);
	float c = cos(roll);
	float s = sin(roll);
	p = mat2(vec2(c, -s), vec2(s, c)) * p;
	p.x *= sign(roll) * -1.0;
	// Arc of a circle whose centre sits below the quad, flattened for the three-quarter camera.
	vec2 q = vec2(p.x, p.y * 1.25 + 0.72);
	float ang = atan(q.x, q.y) / 1.05;
	float span = max(1.0 - ang * ang, 0.0);
	float d = length(q) - (0.86 + 0.04 * ang);
	float width = 0.17 * span * span * (1.0 - progress * 0.65);
	float body = (1.0 - smoothstep(0.0, width + 0.008, d > 0.0 ? d * 2.6 : -d)) * step(0.001, width);
	float halo = exp(-d * d * 70.0) * span * span * 0.45;
	float sweep = 1.0 - smoothstep(-0.15, 0.15, (ang * 0.5 + 0.5) - min(progress * 5.0, 1.2));
	float fade = (1.0 - progress) * (1.0 - smoothstep(0.82, 1.0, max(abs(UV.x * 2.0 - 1.0), abs(UV.y * 2.0 - 1.0))));
	ALBEDO = mix(edge.rgb, core.rgb, smoothstep(0.45, 1.0, body));
	ALPHA = clamp(body + halo, 0.0, 1.0) * sweep * fade;
}
