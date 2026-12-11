shader_type spatial;
// Quaternius body under the armor kit: desaturated skin where the kit leaves it bare (head, hands), and the areas
// the kit covers (vertex COLOR.r, baked from bone weights) turn into worn under-armor: a quilted tunic above the hips,
// darker trousers below, woven noise, creases, and soot toward the ground. COLOR.gba is not a colour here: the
// kit stores the bind-pose position in CUSTOM0 (xyz, metres), so the pattern is stable while the body animates.
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 tint : source_color = vec4(0.82, 0.8, 0.8, 1.0);
uniform vec4 under_color : source_color = vec4(0.07, 0.06, 0.065, 1.0); // padded tunic under the plate
uniform vec4 under_alt : source_color = vec4(0.06, 0.055, 0.055, 1.0); // trousers
uniform vec4 rim_color : source_color = vec4(1.0, 0.5, 0.2, 1.0);
uniform float desaturate : hint_range(0.0, 1.0) = 0.4;
uniform float rim_power : hint_range(0.5, 8.0) = 2.6;
uniform float rim_strength : hint_range(0.0, 4.0) = 0.3;
uniform float fill_strength : hint_range(0.0, 1.0) = 0.13;
uniform float hip_height : hint_range(0.6, 1.3) = 0.95;

varying float cover;
varying vec3 rest;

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
	cover = COLOR.r;
	rest = CUSTOM0.xyz;
}

void fragment() {
	vec3 skin = texture(albedo_texture, UV).rgb * tint.rgb;
	float lum = dot(skin, vec3(0.299, 0.587, 0.114));
	skin = mix(skin, vec3(lum), desaturate);
	// Under-armor cloth.
	float legs = 1.0 - smoothstep(hip_height - 0.04, hip_height + 0.04, rest.y);
	vec3 under = mix(under_color.rgb, under_alt.rgb, legs);
	float weave = vnoise(rest * 70.0) * 0.5 + vnoise(rest * 26.0) * 0.5;
	float creases = vnoise(rest * vec3(10.0, 22.0, 10.0));
	float quilt = 0.5 + 0.5 * sin(rest.y * 85.0) * (1.0 - legs);
	under *= 0.65 + 0.5 * weave;
	under *= 0.8 + 0.4 * creases;
	under *= 1.0 - 0.18 * quilt * smoothstep(0.35, 0.8, creases);
	float ground = 1.0 - smoothstep(0.0, 0.55, rest.y);
	under = mix(under, under * vec3(0.55, 0.45, 0.4), ground * (0.4 + 0.5 * vnoise(rest * 20.0)));
	vec3 col = mix(skin, under, smoothstep(0.25, 0.6, cover));
	col = pow(col, vec3(0.82));
	ALBEDO = col;
	ROUGHNESS = 0.88;
	float f = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
	vec3 world_n = normalize((INV_VIEW_MATRIX * vec4(normalize(NORMAL), 0.0)).xyz);
	float sky = clamp(world_n.y * 0.5 + 0.5, 0.0, 1.0);
	EMISSION = col * (0.1 + fill_strength * sky) + rim_color.rgb * f * rim_strength;
}
