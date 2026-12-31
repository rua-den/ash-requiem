// One MultiMesh instance is one particle. AshFxPool writes it once at birth and the motion runs here, so a live
// particle costs no script time. The instance transform is a record, not a transform:
//   column 0 = velocity (m/s)         column 1 = birth, life (s), floor height (world y)
//   column 2 = size at birth, size at death (m), roll (rad)     column 3 = spawn position
//   COLOR = linear tint, a = opacity  INSTANCE_CUSTOM = drag (1/s), gravity (m/s2, negative rises), spin (rad/s), mode

uniform float fx_now = 0.0;

struct Particle {
	vec3 pos;
	vec3 vel;
	float age;
	float k;
	float floor_y;
	vec2 size;
	float roll;
	float mode;
};

bool particle_alive(mat4 m, out float age, out float k) {
	age = fx_now - m[1].x;
	k = age / max(m[1].y, 0.001);
	return age >= 0.0 && k < 1.0;
}

// Drag slows the throw; gravity adds on top and is never damped.
Particle particle_drift(mat4 m, vec4 d, float age, float k) {
	Particle p;
	float drag = max(d.x, 0.001);
	float decay = exp(-drag * age);
	float reach = (1.0 - decay) / drag;
	p.pos = m[3].xyz + m[0].xyz * reach;
	p.pos.y -= 0.5 * d.y * age * age;
	p.vel = m[0].xyz * decay;
	p.vel.y -= d.y * age;
	p.age = age;
	p.k = k;
	p.floor_y = m[1].z;
	p.size = m[2].xy;
	p.roll = m[2].z + d.z * age;
	p.mode = d.w;
	return p;
}

// Gravity with two bounces off the floor, then at rest. Closed form, so no stepping.
Particle particle_bounce(mat4 m, vec4 d, float age, float k) {
	Particle p = particle_drift(m, d, age, k);
	float g = max(d.y, 0.1);
	float y0 = max(m[3].y - m[1].z, 0.0);
	float vy = m[0].y;
	float t = age;
	float t1 = (vy + sqrt(vy * vy + 2.0 * g * y0)) / g;
	float h = y0 + vy * t - 0.5 * g * t * t;
	float v = vy - g * t;
	float stop = age;
	if (t > t1) {
		float v1 = (g * t1 - vy) * 0.34;
		float u = t - t1;
		h = v1 * u - 0.5 * g * u * u;
		v = v1 - g * u;
		float t2 = 2.0 * v1 / g;
		if (u > t2) {
			float v2 = v1 * 0.34;
			float w = u - t2;
			h = v2 * w - 0.5 * g * w * w;
			v = v2 - g * w;
			float t3 = 2.0 * v2 / g;
			if (w > t3) {
				h = 0.0;
				v = 0.0;
				stop = t1 + t2 + t3;
			}
		}
	}
	float drag = max(d.x, 0.001);
	float reach = (1.0 - exp(-drag * stop)) / drag;
	p.pos = vec3(m[3].x + m[0].x * reach, m[1].z + max(h, 0.0), m[3].z + m[0].z * reach);
	p.vel = vec3(m[0].x * exp(-drag * stop), v, m[0].z * exp(-drag * stop));
	if (stop < age) {
		p.vel = vec3(0.0);
		p.roll = m[2].z + d.z * stop;
	}
	return p;
}

vec2 spin2(vec2 v, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec2(v.x * c - v.y * s, v.x * s + v.y * c);
}
