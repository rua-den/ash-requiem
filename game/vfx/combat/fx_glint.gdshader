shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, blend_premul_alpha, skip_vertex_transform, fog_disabled;
// The instant of contact: a tiny pale heart, a short asymmetric star in the tint, gone within a few frames.

#include "res://game/vfx/combat/fx_particle.gdshaderinc"

uniform sampler2D star_tex : filter_linear_mipmap, repeat_disable;

varying flat vec3 v_col;
varying flat float v_fade;
varying flat float v_hot;

void vertex() {
	float age;
	float k;
	if (!particle_alive(MODEL_MATRIX, age, k)) {
		VERTEX = vec3(0.0, 0.0, 10000.0);
	} else {
		Particle p = particle_drift(MODEL_MATRIX, INSTANCE_CUSTOM, age, k);
		float size = mix(p.size.x, p.size.y, sqrt(k));
		vec3 view = (VIEW_MATRIX * vec4(p.pos, 1.0)).xyz;
		view.xy += spin2(VERTEX.xy, p.roll) * size;
		VERTEX = view;
		v_col = COLOR.rgb;
		v_fade = COLOR.a * (1.0 - smoothstep(0.25, 1.0, k));
		v_hot = 1.0 - smoothstep(0.0, 0.45, k);
	}
}

void fragment() {
	float s = texture(star_tex, UV).r;
	vec2 p = UV * 2.0 - 1.0;
	float r2 = dot(p, p);
	float halo = exp(-r2 * 11.0) * 0.28;
	float heart = exp(-r2 * 120.0) * v_hot;
	float ray = pow(s, 1.35) * 1.5;
	vec3 col = v_col * (ray + halo) + vec3(1.9, 1.65, 1.3) * (heart + pow(s, 4.0) * v_hot);
	ALBEDO = col * v_fade;
	ALPHA = clamp(heart * 0.5, 0.0, 1.0) * v_fade;
}
