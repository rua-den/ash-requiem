// View-facing tapered ribbon feathered on every edge: UV.x runs tail (0) to head (1), UV.y across. Unless the
// including shader defines ASH_CURVE (and its own vertex()), the mesh comes from AshCinderFxLib.build_ribbon:
// VERTEX is the centre line, NORMAL the tangent, UV2.x the half width.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float tear : hint_range(0.0, 1.0) = 0.5;
uniform float hot = 0.0;
instance uniform float erase = 0.0;
instance uniform float opacity = 1.0;
instance uniform float length_m = 1.0;

#ifndef ASH_CURVE
void vertex() {
	vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	vec3 side = cross(NORMAL, eye - VERTEX);
	side = side / max(length(side), 0.0001);
	VERTEX += side * (UV.y * 2.0 - 1.0) * UV2.x;
}
#endif

void fragment() {
	float across = 1.0 - abs(UV.y * 2.0 - 1.0);
	float along = UV.x * length_m;
	float a = texture(noise_tex, vec2(along * 0.28 - TIME * 0.9, UV.y * 0.55)).r;
	float b = texture(noise_tex, vec2(along * 0.6 - TIME * 1.6, UV.y * 1.1 + 0.4)).r;
	float n = a * 0.6 + b * 0.4;
	float feather = smoothstep(0.0, 0.85, across + (n - 0.5) * tear * 1.4) * smoothstep(0.0, 0.25, across);
	float ends = smoothstep(0.0, 0.18, UV.x) * (1.0 - smoothstep(0.9, 1.0, UV.x));
	float cut = erase * 1.35 - 0.3;
	float alive = smoothstep(cut, cut + 0.3, UV.x + (n - 0.5) * 0.4);
	ALBEDO = COLOR.rgb + vec3(hot) * pow(across, 5.0);
	ALPHA = COLOR.a * feather * ends * alive * opacity * mix(1.0, smoothstep(0.2, 0.75, n), tear);
}
