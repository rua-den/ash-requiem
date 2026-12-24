shader_type spatial;
render_mode cull_disabled; // the authored surfaces are two-sided, the cape shows from the front through its back
// The R34 textured surfaces with the enemy uniforms AshEnemyBodyPresenter drives: `albedo` (tint over the texture),
// hit glow and the death dissolve of game/vfx/shaders/ash_body.gdshader. Local to Demon Kagari.

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform bool use_normal = false;
uniform sampler2D normal_texture : filter_linear_mipmap_anisotropic, hint_normal;
uniform float normal_scale = 1.0;
uniform float roughness : hint_range(0.0, 1.0) = 0.8;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D roughness_texture : filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D metallic_texture : filter_linear_mipmap_anisotropic, hint_default_white;
uniform vec4 roughness_mask = vec4(0.0, 1.0, 0.0, 0.0);
uniform vec4 metallic_mask = vec4(0.0, 0.0, 1.0, 0.0);
uniform vec3 base_emission : source_color = vec3(0.0);
uniform float base_energy = 0.0;
uniform vec3 hit_glow : source_color = vec3(0.0);
uniform float hit_energy = 0.0;
// A thin edge light that separates her from a dark floor.
uniform vec3 rim_color : source_color = vec3(0.0);
uniform float rim_energy = 0.0;
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform vec3 ash_color : source_color = vec3(0.45, 0.44, 0.43);
uniform vec3 ember_color : source_color = vec3(1.0, 0.42, 0.06);
uniform float noise_scale = 7.0;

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
	vec3 col = texture(albedo_texture, UV).rgb * albedo.rgb;
	float edge_light = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	vec3 emit = base_emission * base_energy + hit_glow * hit_energy + rim_color * rim_energy * edge_light;
	if (use_normal) {
		NORMAL_MAP = texture(normal_texture, UV).rgb;
		NORMAL_MAP_DEPTH = normal_scale;
	}
	ROUGHNESS = roughness * dot(texture(roughness_texture, UV), roughness_mask);
	METALLIC = metallic * dot(texture(metallic_texture, UV), metallic_mask);
	if (dissolve > 0.0) {
		vec3 q = wpos * noise_scale;
		float n = vnoise(q) * 0.65 + vnoise(q * 2.3) * 0.35;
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
	EMISSION = emit;
}
