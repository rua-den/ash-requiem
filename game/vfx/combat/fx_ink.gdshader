shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_premul_alpha, skip_vertex_transform, fog_disabled;
// Ink and ash-wisp splashes. Each opens fast, then erodes away through noise from its thin parts inward, with a
// narrow ember rim on the eroding edge when asked for. mode = atlas cell (0..3) + rim strength in its fraction.

#include "res://game/vfx/combat/fx_particle.gdshaderinc"

uniform sampler2D sheet : filter_linear_mipmap, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 rim_color : source_color = vec3(0.8, 0.3, 0.07);

varying flat vec4 v_color;
varying flat float v_k;
varying flat float v_cell;
varying flat float v_rim;
varying flat float v_seed;
varying float v_height;

void vertex() {
	float age;
	float k;
	if (!particle_alive(MODEL_MATRIX, age, k)) {
		VERTEX = vec3(0.0, 0.0, 10000.0);
	} else {
		Particle p = particle_drift(MODEL_MATRIX, INSTANCE_CUSTOM, age, k);
		float grow = 1.0 - pow(1.0 - k, 5.0);
		float size = mix(p.size.x, p.size.y, grow);
		// spin doubles as the stretch along the roll axis: ink thrown by a blow is longer than it is wide.
		float stretch = 1.0 + INSTANCE_CUSTOM.z;
		vec2 q = spin2(VERTEX.xy * vec2(stretch, 1.0 / sqrt(stretch)), MODEL_MATRIX[2].z) * size;
		vec3 view = (VIEW_MATRIX * vec4(p.pos, 1.0)).xyz + vec3(q, 0.0);
		v_height = (INV_VIEW_MATRIX * vec4(view, 1.0)).y - p.floor_y;
		view.z += 0.35; // only a little: the struck body hides part of it, so it reads as thrown out of it
		VERTEX = view;
		v_k = k;
		v_cell = floor(p.mode);
		v_rim = fract(p.mode);
		v_seed = fract(MODEL_MATRIX[1].x * 3.17 + MODEL_MATRIX[2].z);
		v_color = COLOR;
	}
}

void fragment() {
	vec2 cell = vec2(mod(v_cell, 2.0), floor(v_cell / 2.0));
	float n = texture(noise_tex, UV * 1.3 + v_seed).r;
	vec2 warp = (vec2(n, texture(noise_tex, UV * 1.1 - v_seed).r) - 0.5) * 0.09 * (0.3 + v_k);
	float m = texture(sheet, (cell + clamp(UV + warp, vec2(0.004), vec2(0.996))) * 0.5).r;
	float body = m * 0.75 + n * 0.45;
	float gate = mix(0.2, 1.08, pow(v_k, 0.75));
	float alpha = smoothstep(gate, gate + 0.22, body) * smoothstep(0.02, 0.3, m);
	float rim = (1.0 - smoothstep(gate + 0.02, gate + 0.11, body)) * alpha;
	alpha *= v_color.a * (1.0 - smoothstep(0.7, 1.0, v_k)) * smoothstep(-0.2, 0.25, v_height);
	vec3 col = v_color.rgb * (0.55 + m * 0.75);
	col += rim_color * rim * v_rim * 1.8 * (1.0 - v_k);
	ALBEDO = col * alpha;
	ALPHA = alpha;
}
