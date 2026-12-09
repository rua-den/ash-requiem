shader_type spatial;
// Lit character material with a cold fresnel rim and a small self-fill so
// silhouettes stay readable against the dark stone at night.
uniform vec4 albedo : source_color = vec4(0.1, 0.12, 0.2, 1.0);
uniform vec4 rim_color : source_color = vec4(0.45, 0.7, 1.0, 1.0);
uniform float rim_power : hint_range(0.5, 8.0) = 2.2;
uniform float rim_strength : hint_range(0.0, 4.0) = 1.1;
uniform float fill : hint_range(0.0, 1.0) = 0.2;
uniform float roughness : hint_range(0.0, 1.0) = 0.7;

void fragment() {
	ALBEDO = albedo.rgb;
	ROUGHNESS = roughness;
	float f = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
	EMISSION = albedo.rgb * fill + rim_color.rgb * f * rim_strength;
}
