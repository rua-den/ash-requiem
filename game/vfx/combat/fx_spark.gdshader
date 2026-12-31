shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_premul_alpha, skip_vertex_transform, fog_disabled;
// Struck sparks: a thin streak along the velocity, as long as it is fast, falling and skipping off the floor, and
// cooling from a pale head through the tint to a dull red. mode = streak length in seconds of travel.

#include "res://game/vfx/combat/fx_particle.gdshaderinc"

varying flat vec3 v_col;
varying flat float v_alpha;
varying flat float v_heat;

void vertex() {
	float age;
	float k;
	if (!particle_alive(MODEL_MATRIX, age, k)) {
		VERTEX = vec3(0.0, 0.0, 10000.0);
	} else {
		Particle p = particle_bounce(MODEL_MATRIX, INSTANCE_CUSTOM, age, k);
		vec3 view = (VIEW_MATRIX * vec4(p.pos, 1.0)).xyz;
		vec2 v = (mat3(VIEW_MATRIX) * p.vel).xy;
		float speed = length(v);
		vec2 dir = speed > 0.05 ? v / speed : vec2(1.0, 0.0);
		float width = mix(p.size.x, p.size.y, k);
		float len = max(speed * p.mode, width * 3.0);
		// VERTEX.x runs from the head (+0.5) back along the path.
		view.xy += dir * (VERTEX.x - 0.4) * len + vec2(-dir.y, dir.x) * VERTEX.y * width;
		view.z += 0.45;
		VERTEX = view;
		v_heat = 1.0 - k;
		v_col = COLOR.rgb;
		v_alpha = COLOR.a * (1.0 - smoothstep(0.6, 1.0, k));
	}
}

void fragment() {
	float across = 1.0 - abs(UV.y * 2.0 - 1.0);
	float along = UV.x;
	// A hair-thin needle: a bright head and a tail that runs out to nothing.
	float shape = pow(across, 2.5) * pow(along, 1.6) * (1.0 - smoothstep(0.9, 1.0, along));
	float a = clamp(shape * 2.2, 0.0, 1.0) * v_alpha;
	vec3 dull = vec3(0.16, 0.018, 0.004);
	vec3 col = mix(dull, v_col, smoothstep(0.0, 0.55, v_heat));
	col = mix(col, vec3(1.5, 1.2, 0.8), smoothstep(0.7, 1.0, v_heat) * smoothstep(0.55, 0.9, along) * across);
	ALBEDO = col * a;
	ALPHA = a * 0.35; // mostly light, a little body so it holds on pale stone
}
