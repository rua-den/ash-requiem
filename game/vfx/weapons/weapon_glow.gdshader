shader_type spatial;
render_mode unshaded, cull_back;
// Emissive weapon body: base colour with a hot fresnel rim, a top-light bias so volumes read from
// the high iso camera, an optional hot core along the mesh's local X (blade axis) and a slow pulse.
uniform vec4 base_color : source_color = vec4(1.0, 0.85, 0.5, 1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 0.95, 0.8, 1.0);
uniform vec4 hot_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float energy : hint_range(0.0, 8.0) = 1.4;
uniform float rim_power : hint_range(0.5, 8.0) = 2.0;
uniform float rim_strength : hint_range(0.0, 4.0) = 0.9;
uniform float pulse_speed = 3.0;
uniform float pulse_amount : hint_range(0.0, 1.0) = 0.12;
uniform float phase = 0.0;
uniform float hot_mix : hint_range(0.0, 1.0) = 0.0; // 0 = none; blends hot_color toward the mesh centre line
uniform float flicker : hint_range(0.0, 1.0) = 0.0;

varying float v_edge;

void vertex() {
	// v_edge: 0 on the centre line, 1 at the outer edge in local Y/Z.
	v_edge = clamp(length(vec2(VERTEX.y, VERTEX.z)) * 12.0, 0.0, 1.0);
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float fr = pow(1.0 - clamp(dot(n, normalize(VIEW)), 0.0, 1.0), rim_power);
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	float lit = mix(0.7, 1.15, wn.y * 0.5 + 0.5);
	float p = 1.0 + pulse_amount * sin(TIME * pulse_speed + phase);
	float fl = 1.0 + flicker * sin(TIME * 23.0 + phase * 3.1) * sin(TIME * 13.7 + phase);
	vec3 c = mix(base_color.rgb, rim_color.rgb, clamp(fr * rim_strength, 0.0, 1.0));
	c = mix(c, hot_color.rgb, hot_mix * (1.0 - v_edge));
	ALBEDO = c * lit * energy * p * fl;
}
