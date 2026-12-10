shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
// Hanging war banner: charred dark cloth, ember sigil, swallowtail tattered hem, sways from the top edge.
uniform vec4 cloth : source_color = vec4(0.075, 0.06, 0.07, 1.0);
uniform vec4 trim : source_color = vec4(0.3, 0.18, 0.12, 1.0);
uniform float height = 3.0;
uniform float sway = 0.22;
uniform float speed = 1.3;
uniform float phase = 0.0;
uniform vec4 ember : source_color = vec4(1.0, 0.36, 0.1, 1.0);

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
	float cut = 0.78 + abs(UV.x - 0.5) * 0.4 + rag * 0.08;
	if (UV.y > cut) {
		discard;
	}
	// ember sigil: a broken ring pierced by a downward blade
	vec2 q = (UV - vec2(0.5, 0.36)) * vec2(1.1, 3.0);
	float ring = 1.0 - smoothstep(0.02, 0.05, abs(length(q) - 0.3));
	ring *= step(0.0, hash(floor(vec2(atan(q.y, q.x) * 3.0, 1.0))) - 0.15);
	float blade = (1.0 - smoothstep(0.012, 0.03, abs(q.x))) * step(-0.52, q.y) * step(q.y, 0.45);
	float guard = (1.0 - smoothstep(0.012, 0.03, abs(q.y + 0.12))) * step(abs(q.x), 0.2);
	float sigil = clamp(ring + blade + guard, 0.0, 1.0);
	float pulse = 0.8 + 0.2 * sin(TIME * 2.0 + phase);
	col = mix(col, ember.rgb * 0.5, sigil);
	ALBEDO = col;
	ROUGHNESS = 0.95;
	EMISSION = cloth.rgb * 0.1 + ember.rgb * sigil * 1.3 * pulse;
}
