shader_type spatial;
// Billboard enemy bar row: dark backing, coloured fill, white damage-lag "chip" segment.
// Unshaded, ignores depth so it always renders on top, faces the camera on its own.
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled;

uniform float fill = 1.0;
uniform float chip = 1.0;
uniform float alpha = 1.0;
uniform float flash = 0.0;
uniform float glow = 0.0;
uniform float aspect = 8.0;
uniform vec4 fill_color : source_color = vec4(0.78, 0.06, 0.1, 1.0);
uniform vec4 chip_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 glow_color : source_color = vec4(1.0, 0.85, 0.3, 1.0);

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 px = UV * vec2(aspect, 1.0);
	float bt = 0.16;
	bool inside = px.x >= bt && px.x <= aspect - bt && px.y >= bt && px.y <= 1.0 - bt;
	vec3 col;
	float a = 1.0;
	if (!inside) {
		col = mix(vec3(0.02, 0.015, 0.025), glow_color.rgb, glow);
		a = 0.96;
	} else {
		float u = (px.x - bt) / (aspect - 2.0 * bt);
		float vy = (px.y - bt) / (1.0 - 2.0 * bt);
		col = vec3(0.07, 0.06, 0.08);
		a = 0.88;
		if (u <= fill) {
			col = fill_color.rgb * (1.15 - 0.45 * vy);
			col = mix(col, vec3(1.0, 0.95, 0.8), flash * 0.55);
			a = 1.0;
		} else if (u <= chip) {
			col = chip_color.rgb * (1.0 - 0.25 * vy);
			a = 1.0;
		}
	}
	ALBEDO = col;
	ALPHA = a * alpha;
}
