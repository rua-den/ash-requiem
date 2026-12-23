// A thin red edge light on demon Kagari, so her dark cloth keeps a silhouette on a dark floor.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

uniform vec3 rim_color : source_color = vec3(1.0, 0.09, 0.06);
uniform float power = 3.6;
uniform float strength = 0.45;

void fragment() {
	float edge = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), power);
	ALBEDO = rim_color * edge * strength;
}
