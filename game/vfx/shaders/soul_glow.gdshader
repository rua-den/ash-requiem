shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// A soul: an ivory ember with a licking flame, a soft gold halo and two orbiting sparks. One billboard quad;
// every soul shares this material and differs only in the instance values.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 heart : source_color = vec4(1.0, 0.97, 0.88, 1.0);
uniform vec4 flame : source_color = vec4(1.0, 0.88, 0.6, 1.0);
uniform vec4 halo : source_color = vec4(1.0, 0.8, 0.5, 1.0);
instance uniform float seed = 0.0;
instance uniform float heat = 0.0;
instance uniform float fade = 1.0;
instance uniform float floor_y = -1000.0;

varying float wy;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX.xy *= vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	wy = (INV_VIEW_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * vec2(1.0, -1.0);
	float r = length(p);
	float t = TIME + seed * 1.7;
	float n = texture(noise_tex, UV * 0.9 + vec2(seed * 0.13, t * 0.55)).r;
	// Expiring souls gutter: the flicker gets faster and deeper.
	float dying = 1.0 - fade;
	float flicker = 1.0 - (0.1 + dying * 0.35) * (0.5 + 0.5 * sin(t * (11.0 + dying * 14.0)) * sin(t * 6.7));
	float up = max(p.y, 0.0);
	vec2 q = vec2(p.x + (n - 0.5) * 0.55 * up, p.y > 0.0 ? p.y * 0.55 : p.y * 1.1);
	float tongue = 1.0 - smoothstep(0.08, 0.3, length(q) + (n - 0.5) * 0.22);
	float core = 1.0 - smoothstep(0.04, 0.17, length(p * vec2(1.0, 0.92)));
	float glow = exp(-r * r * 6.5) * (1.0 - smoothstep(0.65, 1.0, r));
	float sparks = 0.0;
	for (int i = 0; i < 2; i++) {
		float a = t * 2.4 + float(i) * 3.6;
		vec2 m = vec2(cos(a) * 0.55, sin(a) * 0.2 + sin(t * 1.3 + float(i) * 2.0) * 0.14);
		vec2 d = p - m;
		sparks += exp(-dot(d, d) * 520.0);
	}
	vec3 body_color = mix(flame.rgb, heart.rgb, clamp(core + heat * 0.7, 0.0, 1.0));
	float solid = clamp(tongue * 0.75 + core, 0.0, 1.0);
	vec3 light = halo.rgb * glow * (0.3 + heat * 0.3) + mix(halo.rgb, heart.rgb, 0.45 + heat * 0.55) * sparks;
	light += flame.rgb * tongue * 0.15;
	float strength = mix(0.35, 1.0, fade) * flicker * smoothstep(floor_y, floor_y + 0.25, wy);
	ALBEDO = (body_color * solid * (0.62 + core * 0.4 + heat * 0.3) + light * (1.0 - solid * 0.6)) * strength;
	ALPHA = solid * 0.85 * strength;
}
