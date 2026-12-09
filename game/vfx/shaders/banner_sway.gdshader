shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
// Hanging cloth banner: sways from the top edge, tattered lower hem.
uniform vec4 cloth : source_color = vec4(0.5, 0.06, 0.07, 1.0);
uniform vec4 trim : source_color = vec4(0.85, 0.7, 0.35, 1.0);
uniform float height = 3.0;
uniform float sway = 0.22;
uniform float speed = 1.3;
uniform float phase = 0.0;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void vertex() {
	float k = clamp((height * 0.5 - VERTEX.y) / height, 0.0, 1.0);
	float t = TIME * speed + phase;
	VERTEX.z += (sin(t + k * 3.0) * 0.7 + sin(t * 2.3 + k * 6.0) * 0.3) * sway * k;
	VERTEX.x += sin(t * 0.8 + 1.7) * sway * 0.3 * k * k;
}

void fragment() {
	float weave = 0.85 + 0.15 * sin(UV.x * 90.0) * sin(UV.y * 160.0);
	vec3 col = cloth.rgb * weave;
	float edge = min(UV.x, 1.0 - UV.x);
	col = mix(col, trim.rgb * 0.5, 1.0 - smoothstep(0.02, 0.05, edge));
	float rag = hash(vec2(floor(UV.x * 14.0), 3.0));
	float cut = 0.88 + rag * 0.12;
	if (UV.y > cut) {
		discard;
	}
	ALBEDO = col;
	ROUGHNESS = 0.95;
	EMISSION = cloth.rgb * 0.12;
}
