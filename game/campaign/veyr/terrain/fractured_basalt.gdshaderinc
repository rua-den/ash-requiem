// Distorted cells give the exposed rock large plates and chipped cleavage lines.
// Coordinates are in world metres so seams meet across the section boundaries.
vec3 basalt_seed(vec2 cell) {
	vec3 seed = fract(cell.xyx * vec3(0.1031, 0.11369, 0.13787));
	seed += dot(seed, seed.yzx + 19.19);
	return fract((seed.xxy + seed.yzz) * seed.zyx);
}

vec2 basalt_fracture(vec2 p) {
	vec2 cell = floor(p);
	vec2 local = fract(p);
	float nearest = 16.0;
	float next = 16.0;
	float tint = 0.0;
	for (int z = -1; z <= 1; z++) {
		for (int x = -1; x <= 1; x++) {
			vec2 offset = vec2(float(x), float(z));
			vec3 seed = basalt_seed(cell + offset);
			vec2 point = offset + 0.2 + seed.xy * 0.6 - local;
			float distance_sq = dot(point, point);
			if (distance_sq < nearest) {
				next = nearest;
				nearest = distance_sq;
				tint = seed.z;
			} else {
				next = min(next, distance_sq);
			}
		}
	}
	return vec2(next - nearest, tint);
}

vec2 basalt_chips(vec2 plate) {
	float blur = min(fwidth(plate.x) * 0.67, 0.04);
	float seam = 1.0 - smoothstep(0.0, 0.027 + blur, plate.x);
	float lip = (1.0 - smoothstep(0.025, 0.068 + blur, plate.x)) * (1.0 - seam);
	return vec2(seam, lip);
}
