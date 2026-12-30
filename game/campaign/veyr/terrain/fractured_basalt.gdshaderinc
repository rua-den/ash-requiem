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

// Broken, flat-sided inclusions. Each chip stays inside its cell so the
// independent size, orientation and pigment never leave a grid boundary.
vec3 basalt_gravel(vec2 p) {
	vec2 cell = floor(p);
	vec3 seed = basalt_seed(cell);
	vec2 q = fract(p) - 0.5 - (seed.xy - 0.5) * 0.29;
	vec2 basis = normalize(seed.xy - vec2(0.15, 0.78) + vec2(0.001));
	q = vec2(dot(q, basis), dot(q, vec2(-basis.y, basis.x)));
	q.y *= 1.28;
	float bevel = max(max(abs(q.x), abs(q.y)), abs(q.x * 0.86 + q.y * 0.54));
	float radius = mix(0.075, 0.31, seed.z * seed.z);
	float coverage = 1.0 - smoothstep(radius - 0.045, radius + min(fwidth(bevel), 0.12), bevel);
	float face = smoothstep(-radius * 0.22, radius * 0.16, q.x - q.y * 0.61);
	return vec3(coverage, face, seed.z);
}

// Continuous erosion field. The surface shaders use it to break bands and
// pick deposits, while the gravel and fractures supply the hard material edges.
float basalt_weather(vec2 p) {
	vec2 cell = floor(p);
	vec2 blend = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	float south = mix(basalt_seed(cell).z, basalt_seed(cell + vec2(1.0, 0.0)).z, blend.x);
	float north = mix(basalt_seed(cell + vec2(0.0, 1.0)).z, basalt_seed(cell + 1.0).z, blend.x);
	return mix(south, north, blend.y);
}

vec2 basalt_strata(vec2 p) {
	return vec2(dot(p, vec2(0.87, 0.49)), dot(p, vec2(-0.49, 0.87)));
}

vec3 basalt_relief(vec3 point, vec3 normal, float height) {
	vec3 u = cross(dFdy(point), normal);
	vec3 v = cross(normal, dFdx(point));
	float det = dot(dFdx(point), u);
	return normalize(max(abs(det), 0.000001) * normal - sign(det) *
		(dFdx(height) * u + dFdy(height) * v));
}

// Scale-separated grains: broad surface tone comes from the bed around them.
float basalt_grit(vec2 p) {
	float grains = basalt_weather(p * 18.0) - 0.5;
	float aggregate = basalt_weather(p * 8.2 + vec2(7.8, 4.5)) - 0.5;
	float footprint = max(length(dFdx(p)), length(dFdy(p)));
	return grains * 0.62 * (1.0 - smoothstep(0.035, 0.105, footprint)) + aggregate * 0.38;
}

// Abraded scores fade where the cup of the track fills with loose debris.
float basalt_wheel_score(vec2 p, float path_x, float track, float width) {
	float packed = basalt_weather(vec2(p.x * 3.5, p.y * 0.83));
	float fill = basalt_weather(vec2(3.7 + track * 0.93, p.y * 0.63));
	float edge = basalt_weather(vec2(p.x * 5.6, p.y * 1.43));
	float skip = smoothstep(0.28, 0.77, fill * 0.73 + packed * 0.18 + edge * 0.19);
	float jitter = (packed - 0.5) * width * 0.93;
	float score = abs(path_x - track + jitter);
	return (1.0 - smoothstep(width * 0.06, width, score)) * skip;
}
