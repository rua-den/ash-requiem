shader_type spatial;
render_mode cull_disabled;
// Gothic armor pass for the procedural Quaternius armor kit: desaturated metal or cloth,
// grime in the cavities, bright edge wear on bevels (vertex COLOR.r = bevel mask), ember rim light.
uniform vec4 base_color : source_color = vec4(0.22, 0.23, 0.26, 1.0);
uniform vec4 trim_color : source_color = vec4(0.42, 0.31, 0.17, 1.0);
uniform vec4 wear_color : source_color = vec4(0.62, 0.6, 0.57, 1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 0.5, 0.2, 1.0);
uniform float metallic_amount : hint_range(0.0, 1.0) = 0.6;
uniform float roughness_amount : hint_range(0.0, 1.0) = 0.6;
uniform float desaturate : hint_range(0.0, 1.0) = 0.35;
uniform float grime_amount : hint_range(0.0, 1.0) = 0.55;
uniform float wear_amount : hint_range(0.0, 1.0) = 0.8;
uniform float rim_power : hint_range(0.5, 8.0) = 2.6;
uniform float rim_strength : hint_range(0.0, 4.0) = 0.28;

varying vec3 opos;
varying float edge_mask;

float hash31(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.71, 0.113, 0.419));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(hash31(i), hash31(i + vec3(1, 0, 0)), f.x), mix(hash31(i + vec3(0, 1, 0)), hash31(i + vec3(1, 1, 0)), f.x), f.y);
	float b = mix(mix(hash31(i + vec3(0, 0, 1)), hash31(i + vec3(1, 0, 1)), f.x), mix(hash31(i + vec3(0, 1, 1)), hash31(i + vec3(1, 1, 1)), f.x), f.y);
	return mix(a, b, f.z);
}

void vertex() {
	opos = VERTEX;
	edge_mask = COLOR.r;
}

void fragment() {
	float n = vnoise(opos * 18.0) * 0.55 + vnoise(opos * 61.0) * 0.3 + vnoise(opos * 6.0) * 0.15;
	vec3 col = mix(base_color.rgb, trim_color.rgb, edge_mask * 0.5);
	float grime = smoothstep(0.38, 0.72, n) * grime_amount;
	col = mix(col, col * 0.3, grime);
	float wear = smoothstep(0.5, 0.78, edge_mask * 0.85 + (n - 0.5) * 0.8) * wear_amount;
	col = mix(col, wear_color.rgb, wear);
	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(col, vec3(lum), desaturate);
	ALBEDO = col;
	METALLIC = metallic_amount * (1.0 - grime * 0.6);
	ROUGHNESS = clamp(roughness_amount + grime * 0.3 - wear * 0.2, 0.05, 1.0);
	float f = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
	EMISSION = col * 0.1 + rim_color.rgb * f * rim_strength;
}
