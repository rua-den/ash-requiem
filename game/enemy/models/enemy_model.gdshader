shader_type spatial;
render_mode cull_disabled;
// Textured enemy body material for the rigged enemy models. Same uniform contract as
// vfx/shaders/ash_body.gdshader (albedo, hit_glow, hit_energy, base_emission, dissolve, ...) so the
// enemy scripts' hit flash, telegraph tint, status tint and ash death drive it unchanged. `albedo`
// multiplies the albedo texture, a rim and a little self fill keep the figures readable against the
// dark arena. The baked rigs (tests/tools/authoring/enemy_model_bake.gd) merge untextured armor and
// weapons into the same surface: vertex COLOR.a below 1 marks them, COLOR.rgb is their linear colour,
// COLOR.a / 0.25 scales the rim, UV.x is self light and UV2 their metallic and roughness.
// cull_disabled: capes and tabards are single sheets.
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 albedo : source_color = vec4(1.0);
// The resting `albedo` of this surface: untextured vertices shift by how far a tint has moved it.
uniform vec4 rest_albedo : source_color = vec4(1.0);
uniform vec3 base_emission : source_color = vec3(0.0);
uniform float base_energy = 0.0;
uniform vec3 hit_glow : source_color = vec3(0.0);
uniform float hit_energy = 0.0;
uniform float still_edge = 0.0;
uniform float roughness : hint_range(0.0, 1.0) = 0.85;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform vec3 rim_color : source_color = vec3(1.0, 0.45, 0.2);
uniform float rim_power : hint_range(0.5, 8.0) = 2.6;
uniform float rim_strength : hint_range(0.0, 4.0) = 0.5;
// Greys the outfit texture before `albedo` multiplies it (the assassin's charcoal from a brown-and-green outfit).
uniform float desaturate : hint_range(0.0, 1.0) = 0.0;
uniform float fill : hint_range(0.0, 1.0) = 0.16;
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
	vec3 tex = texture(albedo_texture, UV).rgb;
	tex = mix(tex, vec3(dot(tex, vec3(0.299, 0.587, 0.114))), desaturate);
	vec3 col = tex * albedo.rgb;
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
	float surface_metallic = metallic;
	float surface_roughness = roughness;
	float self_lit = 0.0;
	if (COLOR.a < 0.5) {
		col = max(COLOR.rgb + (albedo.rgb - rest_albedo.rgb) * 0.6, vec3(0.0));
		tex = vec3(0.55);
		rim *= COLOR.a * 4.0;
		self_lit = UV.x;
		surface_metallic = UV2.x;
		surface_roughness = UV2.y;
	}
	// Weak glows (status, posture break) follow the palette texture so the bones keep their detail;
	// strong flashes (hit, telegraph cue) go flat on purpose.
	vec3 glow_shape = mix(vec3(1.0), clamp(tex * 1.8, 0.0, 1.0), 1.0 - clamp(hit_energy * 0.5, 0.0, 1.0));
	vec3 emit = base_emission * base_energy + hit_glow * hit_energy * glow_shape + col * (fill + self_lit) + rim_color * rim * rim_strength;
	if (still_edge > 0.0) {
		float edge = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
		emit += vec3(1.0, 0.78, 0.40) * smoothstep(0.72, 0.97, edge) * still_edge;
	}
	if (dissolve > 0.0) {
		vec3 q = wpos * noise_scale + vec3(seed);
		float n = vnoise(q) * 0.65 + vnoise(q * 2.3) * 0.35;
		float h = clamp(wpos.y * 0.12, 0.0, 0.25);
		float thr = dissolve * 1.3 - 0.15 + h * dissolve;
		if (n < thr) {
			discard;
		}
		float edge = 1.0 - smoothstep(0.0, 0.12, n - thr);
		float k = clamp(dissolve * 2.2, 0.0, 1.0);
		col = mix(col, ash_color, k);
		emit = mix(emit, vec3(0.0), clamp(dissolve * 2.0, 0.0, 1.0));
		emit += ember_color * edge * 5.0 * smoothstep(0.0, 0.1, dissolve);
	}
	ALBEDO = col;
	ROUGHNESS = surface_roughness;
	METALLIC = surface_metallic;
	EMISSION = emit;
}
