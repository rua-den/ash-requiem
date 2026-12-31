shader_type spatial;
// Weapon trail: a static strip whose columns are placed on the recorded swing path in the vertex stage, so the CPU
// only records samples. One premultiplied pass: a dark-ash to steel body that blends over the floor, plus a thin
// bright leading edge and an ember erosion front that add on top. Strip UVs and noise erosion follow XSXB-Slash
// (MIT, game/vfx/textures/trails/PROVENANCE.md).
// UV.x 0 = newest sample .. 1 = oldest; UV.y 0 = hilt side .. 1 = tip path (path modes: across the ribbon).
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled,
	world_vertex_coords;

#define MAX_POINTS 24

uniform sampler2D strand_tex : filter_linear_mipmap, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

// Ring buffer, `head` = newest. points: xyz tip (blade) or path point, w = birth time. axes: xyz hilt-to-tip vector,
// w = metres travelled by the tip since the stroke began.
uniform vec4 points[MAX_POINTS];
uniform vec4 axes[MAX_POINTS];
uniform int head = 0;
uniform int count = 0;
uniform float now = 0.0;
uniform float life = 0.14;
// Age (0..1) of the oldest live sample: the textures are stretched over the visible length, so a young stroke
// still ends in the textures' dark tail instead of a straight cut.
uniform float oldest = 1.0;
// 0 = blade sweep (hilt to tip), 1 = camera-facing ribbon along the path (fist wake, whip lash, arrow wake).
uniform int path_mode = 0;
uniform float cover = 0.6; // blade sweep: share of the blade the ribbon spans from the tip inwards
uniform float width_m = 0.2; // path ribbon width
uniform float taper = 0.6;
uniform float finish = 0.0; // 0 while the stroke grows, ramps to 1 once it has ended
uniform float head_dist = 0.0;
uniform float opacity = 1.0;
uniform float seed = 0.0;
uniform vec3 ink_color : source_color = vec3(0.09, 0.08, 0.10);
uniform vec3 body_color : source_color = vec3(0.56, 0.60, 0.68);
uniform vec3 edge_color : source_color = vec3(0.94, 0.91, 0.84);
uniform vec3 accent_color : source_color = vec3(0.86, 0.40, 0.12);
uniform float body_alpha = 0.6;
uniform float edge_gain = 0.9;
uniform float accent_gain = 0.0;
uniform float erode = 0.9;

varying float v_age;
varying float v_dist;

vec3 spline(vec3 p0, vec3 p1, vec3 p2, vec3 p3, float t) {
	float t2 = t * t;
	return 0.5 * (2.0 * p1 + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
			+ (3.0 * p1 - p0 - 3.0 * p2 + p3) * t2 * t);
}

int slot(int age_index) {
	return (head + clamp(age_index, 0, max(count - 1, 0))) % MAX_POINTS;
}

void vertex() {
	float f = UV.x * float(max(count - 1, 0));
	int i = int(floor(f));
	float t = f - float(i);
	vec4 a = points[slot(i)];
	vec4 b = points[slot(i + 1)];
	vec3 before = points[slot(i - 1)].xyz;
	vec3 after = points[slot(i + 2)].xyz;
	vec3 p = spline(before, a.xyz, b.xyz, after, t);
	float age = clamp((now - mix(a.w, b.w, t)) / life, 0.0, 1.0);
	v_age = age;
	v_dist = mix(axes[slot(i)].w, axes[slot(i + 1)].w, t);
	if (count < 2) {
		VERTEX = a.xyz;
	} else if (path_mode == 0) {
		// The blade turns about the hand: spline its direction apart from its length so fast arcs stay round.
		vec3 x1 = axes[slot(i)].xyz;
		vec3 x2 = axes[slot(i + 1)].xyz;
		vec3 dir = spline(normalize(axes[slot(i - 1)].xyz), normalize(x1), normalize(x2),
				normalize(axes[slot(i + 2)].xyz), t);
		float len = mix(length(x1), length(x2), t);
		dir = normalize(dir);
		float width = len * cover * (1.0 - taper * age * age);
		VERTEX = p + dir * (0.03 * len * UV.y - width * (1.0 - UV.y));
	} else {
		vec3 tangent = spline(before, a.xyz, b.xyz, after, min(t + 0.08, 1.0))
				- spline(before, a.xyz, b.xyz, after, max(t - 0.08, 0.0));
		vec3 side = cross(tangent, INV_VIEW_MATRIX[2].xyz);
		float l = length(side);
		side = l > 0.00001 ? side / l : INV_VIEW_MATRIX[0].xyz;
		// Rounded nose, then a long taper to nothing.
		float profile = smoothstep(0.0, 0.14, UV.x + 0.02) * (1.0 - taper * UV.x) * (1.0 - smoothstep(0.8, 1.0, UV.x));
		VERTEX = p + side * (UV.y - 0.5) * width_m * profile;
	}
}

void fragment() {
	float x = v_age;
	float u = clamp(x / max(oldest, 0.05), 0.0, 1.0);
	float v = UV.y;
	// Across the ribbon: 1 on the bright line (outer edge of a sweep, spine of a path ribbon), 0 at the soft side.
	float across = path_mode == 0 ? v : 1.0 - abs(v * 2.0 - 1.0);
	// The strand window narrows toward the bright side as the stroke ages. Only the bright half of the strand
	// texture is used: at this camera the ribbon is a few dozen pixels, so fewer and bolder threads read better.
	// A path ribbon takes the whole width across, so its threads are not mirrored about the spine.
	float sv = path_mode == 0 ? 1.0 - (1.0 - across) * (1.0 + 0.55 * x) : mix(0.1, 1.0, v) - 0.25 * x;
	vec2 strand = sv < 0.0 ? vec2(0.0) : texture(strand_tex, vec2(u * 0.76, 0.02 + (1.0 - sv) * 0.56)).rg;
	strand.r = smoothstep(0.12, 0.88, strand.r);
	// Stretched along the stroke and packed across it, so the body breaks into streaks rather than round holes.
	float n = texture(noise_tex, vec2(v_dist * 0.2 + seed, v * 1.7 + x * 0.12 + seed)).r;
	float cut = -0.24 + pow(x, 1.5) * erode + (1.0 - across) * 0.12;
	float margin = n - cut;
	float keep = clamp(margin * 4.5, 0.0, 1.0);
	// Once the stroke has ended its nose breaks up raggedly instead of staying a straight line at the blade.
	float nose = finish * (1.0 - smoothstep(0.0, 0.55, head_dist - v_dist));
	if (nose > 0.0) {
		keep *= smoothstep(nose * 1.15 - 0.3, nose * 1.15, n + 0.08);
	}
	float soft_out = path_mode == 0 ? 1.0 - smoothstep(0.95, 1.0, v) : 1.0;
	float soft_in = smoothstep(0.0, path_mode == 0 ? 0.3 : 0.34, across);
	float tail = 1.0 - smoothstep(0.78, 1.0, u);
	// The newest end comes to a point on the bright side instead of being cut square at the blade.
	float nib = smoothstep(0.0, 0.015 + 0.24 * (1.0 - across) * (1.0 - across), u);
	float shape = soft_in * soft_out * tail * nib * opacity;

	// Path ribbons keep less between their threads, so a wake reads as streaks of air instead of a solid tube.
	float body = clamp(((path_mode == 0 ? 0.2 : 0.04) + 1.15 * strand.r + 0.45 * strand.g) * keep, 0.0, 1.0)
			* body_alpha * shape;
	// Value ramp: ink on the soft side, the weapon's mid tone through the body, lighter threads near the line.
	vec3 tone = mix(ink_color, body_color, clamp(smoothstep(0.02, 0.48, across) * (0.5 + 0.8 * strand.r) - 0.25 * x,
			0.0, 1.0));
	tone = mix(tone, edge_color, strand.g * smoothstep(0.55, 0.9, across) * (1.0 - x) * 0.55);

	// Thin leading line, broken into threads; hot only while fresh.
	float line = path_mode == 0 ? smoothstep(0.855, 0.935, v) * soft_out : smoothstep(0.8, 1.0, across);
	// A path ribbon is all leading edge, so its bright core dies much sooner than a blade's.
	float fresh = 1.0 - smoothstep(0.02, path_mode == 0 ? 0.7 : 0.5, x);
	float e = line * fresh * fresh * clamp(0.12 + 1.25 * strand.g, 0.0, 1.0) * clamp(keep * 1.6, 0.0, 1.0) * tail * nib
			* opacity;
	// Ember on the erosion front, heavy strokes only.
	float front = clamp(1.0 - margin / 0.3, 0.0, 1.0) * keep * smoothstep(0.08, 0.35, x) * (1.0 - smoothstep(0.72, 1.0, x))
			* clamp(0.25 + strand.r, 0.0, 1.0) * shape;

	// Premultiplied: the body occludes, the edge and ember mostly add.
	ALBEDO = tone * body + edge_color * e * edge_gain + accent_color * front * accent_gain;
	ALPHA = clamp(body + e * 0.4 + front * accent_gain * 0.25, 0.0, 1.0);
}
