shader_type spatial;
// Quaternius body under the armor kit: desaturated skin, and the areas the kit covers
// (vertex COLOR.r, baked from bone weights) fade to dark under-armor cloth so no skin pokes through.
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 tint : source_color = vec4(0.82, 0.8, 0.8, 1.0);
uniform vec4 under_color : source_color = vec4(0.07, 0.06, 0.065, 1.0); // padded cloth under the plate / trousers
uniform vec4 rim_color : source_color = vec4(1.0, 0.5, 0.2, 1.0);
uniform float desaturate : hint_range(0.0, 1.0) = 0.4;
uniform float rim_power : hint_range(0.5, 8.0) = 2.6;
uniform float rim_strength : hint_range(0.0, 4.0) = 0.3;
uniform float fill_strength : hint_range(0.0, 1.0) = 0.13;

varying float cover;

void vertex() {
	cover = COLOR.r;
}

void fragment() {
	vec3 skin = texture(albedo_texture, UV).rgb * tint.rgb;
	float lum = dot(skin, vec3(0.299, 0.587, 0.114));
	skin = mix(skin, vec3(lum), desaturate);
	vec3 col = mix(skin, under_color.rgb, smoothstep(0.25, 0.6, cover));
	col = pow(col, vec3(0.85));
	ALBEDO = col;
	ROUGHNESS = 0.85;
	float f = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
	vec3 world_n = normalize((INV_VIEW_MATRIX * vec4(normalize(NORMAL), 0.0)).xyz);
	float sky = clamp(world_n.y * 0.5 + 0.5, 0.0, 1.0);
	EMISSION = col * (0.1 + fill_strength * sky) + rim_color.rgb * f * rim_strength;
}
