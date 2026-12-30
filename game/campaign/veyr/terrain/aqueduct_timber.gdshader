shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://game/campaign/veyr/terrain/fractured_basalt.gdshaderinc"

varying vec3 at;
varying vec3 normal_world;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_world = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 face = abs(normalize(normal_world));
	vec2 plank = face.y > 0.58 ? at.xz : vec2(face.x > face.z ? at.z : at.x, at.y);
	float split = basalt_weather(plank * vec2(1.32, 4.92));
	float grain = basalt_weather(plank * vec2(2.8, 26.0) + vec2(0.0, split * 0.93));
	float weather = basalt_weather(plank * vec2(1.50, 2.7));
	float exposed = smoothstep(0.49, 0.82, grain * 0.57 + weather * 0.43);
	float grooves = 1.0 - smoothstep(0.13, 0.45, grain);
	vec3 fibres = mix(COLOR.rgb, vec3(0.38, 0.244, 0.17), exposed * 0.54);
	ALBEDO = fibres * (0.62 + 0.19 * weather + 0.24 * grain - 0.15 * grooves);
	ROUGHNESS = mix(0.96, 0.77, exposed);
	SPECULAR = 0.19;
	NORMAL = basalt_relief(VERTEX, NORMAL, (grain - 0.5) * 0.0035 - grooves * 0.0015);
}
