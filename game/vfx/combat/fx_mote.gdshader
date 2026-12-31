shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_premul_alpha, skip_vertex_transform, fog_disabled;
// Embers and ash flakes. Both wander as they drift and settle. mode 0 = ash (a ragged dark flake, tumbling),
// mode 1 = ember (a small coal that flickers and dims to red), mode 2 = a mote of stopped time (dead still).

#include "res://game/vfx/combat/fx_particle.gdshaderinc"

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

varying flat vec3 v_col;
varying flat float v_alpha;
varying flat float v_ember;
varying flat float v_seed;

void vertex() {
	float age;
	float k;
	if (!particle_alive(MODEL_MATRIX, age, k)) {
		VERTEX = vec3(0.0, 0.0, 10000.0);
	} else {
		Particle p = particle_drift(MODEL_MATRIX, INSTANCE_CUSTOM, age, k);
		v_seed = fract(MODEL_MATRIX[1].x * 13.7 + MODEL_MATRIX[2].z * 0.91);
		v_ember = step(0.5, p.mode);
		float w = v_seed * 6.28318;
		float free = 1.0 - step(1.5, p.mode);
		p.pos += vec3(sin(age * 3.1 + w), 0.35 * sin(age * 4.7 + w * 2.0), cos(age * 2.6 + w)) * 0.16 * min(age * 1.6, 1.0) * free;
		p.pos.y = max(p.pos.y, p.floor_y + 0.02);
		float size = mix(p.size.x, p.size.y, k);
		// A flake turning over shows its edge.
		vec2 shape = vec2(1.0, v_ember > 0.5 ? 1.0 : 0.3 + 0.7 * abs(sin(age * 5.0 + w)));
		vec3 view = (VIEW_MATRIX * vec4(p.pos, 1.0)).xyz;
		view.xy += spin2(VERTEX.xy * shape, p.roll) * size;
		view.z += 0.45;
		VERTEX = view;
		float flicker = 0.75 + 0.25 * sin(age * 34.0 + w * 5.0) * free;
		v_col = v_ember > 0.5 ? mix(COLOR.rgb, vec3(0.2, 0.02, 0.005), smoothstep(0.35, 0.95, k)) * flicker : COLOR.rgb;
		v_alpha = COLOR.a * smoothstep(0.0, 0.05, k) * (1.0 - smoothstep(0.65, 1.0, k));
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (v_ember > 0.5) {
		float core = 1.0 - smoothstep(0.1, 0.42, r);
		float halo = (1.0 - smoothstep(0.2, 1.0, r)) * 0.22;
		float a = (core + halo) * v_alpha;
		ALBEDO = v_col * a * (1.0 + core * 0.9);
		ALPHA = a * core * 0.6;
	} else {
		float n = texture(noise_tex, UV * 0.55 + v_seed * 3.0).r;
		float a = smoothstep(0.0, 0.16, n - 0.18 - r * 0.62) * v_alpha;
		ALBEDO = v_col * (0.55 + n * 0.9) * a;
		ALPHA = a;
	}
}
