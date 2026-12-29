// Raw RGB ratios against each swatch's encoded mean, not absolute lit colours.
// The caller supplies metres divided by the desired distance between patches.
uniform sampler2D ground_sheet : filter_linear_mipmap, repeat_disable;

vec3 ground_patch(vec2 tile, vec2 cell, vec2 delta, float lod) {
	vec3 h = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	h += dot(h, h.yzx + 33.33);
	vec2 jitter = fract((h.xx + h.yz) * h.zy) - 0.5;
	// Scatter patch centres and flip the grain without turning longitudinal wood sideways.
	delta *= mix(vec2(-1.0), vec2(1.0), step(vec2(0.5), fract(h.xy)));
	if (fract(h.z) > 0.5 && tile.y == 0.0) {
		delta = delta.yx;
	}
	// Active deltas are in [-0.7, 0.7]. Leave over 20 px of guard at mip 0.
	vec2 local = clamp(0.5 + delta * 0.37 + jitter * 0.37, vec2(0.05), vec2(0.95));
	return textureLod(ground_sheet, (tile + local) / 3.0, lod).rgb;
}

// Overlapping patches in a continuous world lattice. Fade before the edge of
// each source panel, and bound the footprint so no mip can pick up a neighbour.
vec3 ground_detail(vec2 uv, vec2 tile, vec3 mean_rgb) {
	uv += 0.18 * sin(uv.yx * vec2(1.35, 1.06) + uv * vec2(0.64, -0.56));
	vec2 cell = floor(uv);
	vec2 f = fract(uv);
	vec2 w = smoothstep(vec2(0.30), vec2(0.70), f);
	float footprint = max(length(dFdx(uv)), length(dFdy(uv))) * 155.0;
	float lod = clamp(log2(max(1.0, footprint)), 0.0, 3.0);
	vec2 x = vec2(1.0, 0.0);
	vec2 y = vec2(0.0, 1.0);
	vec3 a = mix(ground_patch(tile, cell, f, lod), ground_patch(tile, cell + x, f - x, lod), w.x);
	vec3 b = mix(ground_patch(tile, cell + y, f - y, lod), ground_patch(tile, cell + 1.0, f - 1.0, lod), w.x);
	// Restore contrast where layers cross, then fade to the mean at long distance.
	vec2 variance = w * w + (1.0 - w) * (1.0 - w);
	float gain = inversesqrt(variance.x * variance.y) * (1.0 - smoothstep(7.0, 15.0, footprint));
	return clamp(1.0 + (mix(a, b, w.y) / mean_rgb - 1.0) * gain, vec3(0.15), vec3(2.4));
}
