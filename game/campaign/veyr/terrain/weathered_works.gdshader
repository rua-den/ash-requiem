shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://game/campaign/veyr/terrain/fractured_basalt.gdshaderinc"

uniform float oxide = 0.0;
uniform float damp = 0.0;
varying vec3 at;
varying vec3 normal_world;

float weather(vec2 p) {
	vec2 cell = floor(p);
	vec2 t = smoothstep(0.0, 1.0, fract(p));
	float near = mix(basalt_seed(cell).z, basalt_seed(cell + vec2(1.0, 0.0)).z, t.x);
	float far = mix(basalt_seed(cell + vec2(0.0, 1.0)).z, basalt_seed(cell + vec2(1.0)).z, t.x);
	return mix(near, far, t.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_world = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 face = abs(normal_world);
	vec2 metres = face.y > 0.61 ? at.xz : vec2(face.x > face.z ? at.z : at.x, at.y);
	float scour = weather(metres * vec2(2.1, 0.55));
	float pits = weather(metres * 16.0 + scour);
	float pores = weather(metres * 6.7);
	float grime = smoothstep(0.27, 0.78, scour * 0.72 + pores * 0.28);
	float chip = smoothstep(0.50, 0.83, abs(fract(metres.y * 3.4 + metres.x * 0.34 + pores * 0.089) - 0.5) * 2.0);
	vec3 pigment = pow(COLOR.rgb, vec3(1.28));
	vec3 tarnish = mix(vec3(0.045, 0.038, 0.037), vec3(0.136, 0.058, 0.033), grime);
	float rust = oxide * smoothstep(0.36, 0.61, pores * 0.41 + scour * 0.59);
	pigment = mix(pigment, tarnish, rust);
	float drip = smoothstep(0.4, 0.79, scour * 0.54 + pores * 0.23 + damp * 0.38);
	ALBEDO = pigment * (0.70 + 0.28 * pores + 0.11 * pits + 0.11 * chip - 0.32 * drip);
	ROUGHNESS = 0.88 - damp * 0.17 * drip;
	SPECULAR = 0.22 + oxide * 0.09 + damp * 0.15 * drip;

	float height = pits * 0.0014 + pores * 0.0031;
	vec3 u = cross(dFdy(VERTEX), NORMAL);
	vec3 v = cross(NORMAL, dFdx(VERTEX));
	float det = dot(dFdx(VERTEX), u);
	NORMAL = normalize(max(abs(det), 0.000001) * NORMAL - sign(det) *
		(dFdx(height) * u + dFdy(height) * v));
}
