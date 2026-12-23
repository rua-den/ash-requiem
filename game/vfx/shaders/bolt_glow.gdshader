shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// The caster's ash bolt: a white-violet heart in a burning violet body with an eroded, licking edge and a soft halo.
// One billboard quad spanning the bolt's hit radius on each side, so nothing is ever drawn outside the real danger.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 heart : source_color = vec4(0.84, 0.72, 1.0, 1.0);
uniform vec4 flame : source_color = vec4(0.7, 0.36, 1.0, 1.0);
uniform vec4 deep : source_color = vec4(0.27, 0.05, 0.62, 1.0);
instance uniform vec3 axis = vec3(1.0, 0.0, 0.0);
instance uniform float seed = 0.0;

varying vec2 back;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX.xy *= vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	// Screen direction the flames are blown toward; shorter when the bolt flies along the view.
	back = -(VIEW_MATRIX * vec4(axis, 0.0)).xy;
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * vec2(1.0, -1.0);
	float r = length(p);
	float t = TIME + seed;
	vec2 drift = back * t * 0.9;
	float a = texture(noise_tex, UV * 0.9 - vec2(drift.x, -drift.y) + vec2(0.0, t * 0.23)).r;
	float b = texture(noise_tex, UV * 2.1 + vec2(t * 0.41 - drift.x, t * 0.67 + drift.y)).r;
	float n = a * 0.6 + b * 0.4;
	float along = dot(p, back);
	vec2 q = p - back * max(along, 0.0) * 0.34;
	float ragged = length(q) + (n - 0.5) * 0.75;
	float window = 1.0 - smoothstep(0.78, 0.99, r);
	float body = (1.0 - smoothstep(0.4, 0.7, ragged)) * window;
	float core = 1.0 - smoothstep(0.08, 0.42, r + (b - 0.5) * 0.14);
	float halo = exp(-r * r * 3.6) * (1.0 - smoothstep(0.6, 1.0, r));
	float pulse = 0.9 + 0.1 * sin(t * 18.0);
	vec3 burning = mix(deep.rgb, flame.rgb, smoothstep(0.66, 0.3, ragged) * (0.55 + 0.9 * n));
	vec3 color = mix(burning, heart.rgb, core);
	float solid = clamp(body * 1.15 + core, 0.0, 1.0);
	// The small alpha under the halo dims a bright floor, so the violet never washes out to the floor's colour.
	ALBEDO = color * solid * (1.0 + core * 0.08) * pulse + flame.rgb * halo * 0.55 * (1.0 - solid);
	ALPHA = clamp(solid * 0.94 + halo * 0.3 * (1.0 - solid), 0.0, 1.0);
}
