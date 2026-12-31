shader_type spatial;
render_mode unshaded, cull_disabled, skip_vertex_transform, fog_disabled;
// A few real stone chips: thrown, tumbling, bouncing, then sinking out of sight. Solid geometry, lit by hand from
// the upper left so they cost no light pass.

#include "res://game/vfx/combat/fx_particle.gdshaderinc"

varying flat vec3 v_col;

vec3 turn(vec3 v, vec3 axis, float a) {
	return v * cos(a) + cross(axis, v) * sin(a) + axis * dot(axis, v) * (1.0 - cos(a));
}

void vertex() {
	float age;
	float k;
	if (!particle_alive(MODEL_MATRIX, age, k)) {
		VERTEX = vec3(0.0, 0.0, 10000.0);
	} else {
		Particle p = particle_bounce(MODEL_MATRIX, INSTANCE_CUSTOM, age, k);
		float seed = fract(MODEL_MATRIX[1].x * 5.3 + MODEL_MATRIX[2].z);
		vec3 axis = normalize(vec3(sin(seed * 40.0), 0.4, cos(seed * 23.0)));
		float size = p.size.x * (1.0 - smoothstep(0.75, 1.0, k));
		vec3 local = turn(VERTEX * vec3(1.0, 0.6 + seed * 0.5, 0.7), axis, p.roll);
		vec3 n = turn(NORMAL, axis, p.roll);
		vec3 world = p.pos + local * size + vec3(0.0, size * 0.3, 0.0);
		VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
		NORMAL = mat3(VIEW_MATRIX) * n;
		v_col = COLOR.rgb * (0.45 + 0.9 * max(dot(n, normalize(vec3(-0.5, 0.75, 0.3))), 0.0));
	}
}

void fragment() {
	ALBEDO = v_col;
}
