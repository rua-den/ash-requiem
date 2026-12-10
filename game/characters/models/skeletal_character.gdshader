shader_type spatial;
// Textured variant of vfx/shaders/character_rim.gdshader for the rigged glTF bodies:
// the pack's palette texture, darkened by a tint, with the same ember rim and self-fill.
uniform sampler2D albedo_texture : source_color, filter_nearest_mipmap, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 0.55, 0.25, 1.0);
uniform float rim_power : hint_range(0.5, 8.0) = 2.4;
uniform float rim_strength : hint_range(0.0, 4.0) = 0.55;
uniform float fill : hint_range(0.0, 1.0) = 0.12;
uniform vec4 glow : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float roughness : hint_range(0.0, 1.0) = 0.85;

void fragment() {
	vec3 base = texture(albedo_texture, UV).rgb * tint.rgb;
	ALBEDO = base;
	ROUGHNESS = roughness;
	float f = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
	EMISSION = base * fill + rim_color.rgb * f * rim_strength + glow.rgb;
}
