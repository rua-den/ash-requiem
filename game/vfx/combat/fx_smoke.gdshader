shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_premul_alpha, skip_vertex_transform, fog_disabled;
// Smoke and dust from a fluid-sim flipbook: two frames cross-faded, eroded by noise as it thins, and faded out
// toward the floor so it never ends in a hard line. COLOR tints the lit grey of the sheet.

#include "res://game/vfx/combat/fx_particle.gdshaderinc"

uniform sampler2D sheet : filter_linear_mipmap, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float grid = 5.0;

varying flat vec2 v_frame;
varying flat float v_mix;
varying flat float v_fade;
varying flat float v_seed;
varying flat float v_floor;
varying flat vec4 v_color;
varying float v_height;

vec2 cell(float i) {
	return vec2(mod(i, grid), floor(i / grid));
}

void vertex() {
	float age;
	float k;
	if (!particle_alive(MODEL_MATRIX, age, k)) {
		VERTEX = vec3(0.0, 0.0, 10000.0);
	} else {
		Particle p = particle_drift(MODEL_MATRIX, INSTANCE_CUSTOM, age, k);
		float grow = 1.0 - (1.0 - k) * (1.0 - k) * (1.0 - k);
		float size = mix(p.size.x, p.size.y, grow);
		// A mode above 1 lays the billow low: wider than tall.
		float low = step(1.0, p.mode);
		vec2 q = spin2(VERTEX.xy, p.roll * (1.0 - low * 0.8)) * size * mix(vec2(1.0), vec2(1.18, 0.66), low);
		vec3 view = (VIEW_MATRIX * vec4(p.pos, 1.0)).xyz + vec3(q, 0.0);
		v_height = (INV_VIEW_MATRIX * vec4(view, 1.0)).y - p.floor_y;
		view.z += size * 0.55; // toward the camera: the floor never cuts the puff in two
		VERTEX = view;
		float frames = grid * grid;
		// mode picks the part of the sheet: its whole life, or only its thin late frames.
		float at = mix(fract(p.mode), 1.0, pow(k, 0.8)) * (frames - 1.001);
		v_frame = vec2(floor(at), min(floor(at) + 1.0, frames - 1.0));
		v_mix = fract(at);
		v_fade = smoothstep(0.0, 0.07, k) * (1.0 - smoothstep(0.45, 1.0, k));
		v_seed = fract(MODEL_MATRIX[1].x * 7.31 + p.roll);
		v_floor = smoothstep(0.35, 0.8, k);
		v_color = COLOR;
	}
}

void fragment() {
	vec2 uv = clamp(UV, vec2(0.006), vec2(0.994));
	vec2 a = texture(sheet, (cell(v_frame.x) + uv) / grid).ra;
	vec2 b = texture(sheet, (cell(v_frame.y) + uv) / grid).ra;
	vec2 s = mix(a, b, v_mix);
	float n = texture(noise_tex, UV * 0.8 + v_seed).r;
	float alpha = s.y * v_fade * v_color.a;
	alpha *= smoothstep(v_floor * 0.8 - 0.25, v_floor * 0.8 + 0.15, n);
	alpha *= smoothstep(-0.05, 0.45, v_height);
	// Value ramp: deep folds stay dark, only the lit crowns reach the tint.
	vec3 col = v_color.rgb * mix(0.3, 1.75, smoothstep(0.2, 0.85, s.x));
	ALBEDO = col * alpha;
	ALPHA = alpha;
}
