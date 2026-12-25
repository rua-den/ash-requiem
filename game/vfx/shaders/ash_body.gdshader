shader_type spatial;
// Enemy body part material. Mirrors the StandardMaterial3D look (albedo, roughness, metallic,
// emission) and adds the ASH dissolve used on death: noise eats the body away, the eaten edge
// glows ember-orange and the surviving surface greys out like cooled ash.
// One shader, one pipeline: the dissolve is a uniform, never a material swap.

uniform vec4 albedo : source_color = vec4(1.0);
uniform vec3 base_emission : source_color = vec3(0.0);
uniform float base_energy = 0.0;
uniform vec3 hit_glow : source_color = vec3(0.0);
uniform float hit_energy = 0.0;
uniform float still_edge = 0.0;
uniform float roughness : hint_range(0.0, 1.0) = 0.8;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform vec3 ash_color : source_color = vec3(0.45, 0.44, 0.43);
uniform vec3 ember_color : source_color = vec3(1.0, 0.42, 0.06);
uniform float noise_scale = 7.0;
uniform float seed = 0.0;

varying vec3 wpos;

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float vnoise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(hash13(i), hash13(i + vec3(1, 0, 0)), f.x), mix(hash13(i + vec3(0, 1, 0)), hash13(i + vec3(1, 1, 0)), f.x), f.y);
	float b = mix(mix(hash13(i + vec3(0, 0, 1)), hash13(i + vec3(1, 0, 1)), f.x), mix(hash13(i + vec3(0, 1, 1)), hash13(i + vec3(1, 1, 1)), f.x), f.y);
	return mix(a, b, f.z);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 col = albedo.rgb;
	vec3 emit = base_emission * base_energy + hit_glow * hit_energy;
	if (still_edge > 0.0) {
		float edge = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
		emit += vec3(1.0, 0.78, 0.40) * smoothstep(0.72, 0.97, edge) * still_edge;
	}
	if (dissolve > 0.0) {
		vec3 q = wpos * noise_scale + vec3(seed);
		float n = vnoise(q) * 0.65 + vnoise(q * 2.3) * 0.35;
		// Crumble from the top down: higher surface dissolves a little earlier.
		float h = clamp(wpos.y * 0.12, 0.0, 0.25);
		float thr = dissolve * 1.3 - 0.15 + h * dissolve;
		if (n < thr) {
			discard;
		}
		float edge = 1.0 - smoothstep(0.0, 0.12, n - thr);
		col = mix(col, ash_color, clamp(dissolve * 2.2, 0.0, 1.0));
		emit = mix(emit, vec3(0.0), clamp(dissolve * 2.0, 0.0, 1.0));
		emit += ember_color * edge * 5.0 * smoothstep(0.0, 0.1, dissolve);
	}
	ALBEDO = col;
	ROUGHNESS = roughness;
	METALLIC = metallic;
	EMISSION = emit;
}
