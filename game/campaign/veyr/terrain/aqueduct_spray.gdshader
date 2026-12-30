shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, world_vertex_coords;

#include "res://game/campaign/veyr/terrain/fractured_basalt.gdshaderinc"

varying float life;

void vertex() {
	vec2 corner = (UV - 0.5) * UV2;
	float seed = COLOR.r;
	float drop = COLOR.g;
	life = fract(TIME * mix(0.43, 1.06, drop) + seed);
	float arc = 4.0 * life * (1.0 - life);
	float spread = mix(0.13, 1.78, drop);
	VERTEX += vec3(sin(seed * 19.0) * life * spread,
		mix(life * 0.48, arc * (0.27 + seed * 0.80), drop),
		cos(seed * 51.0) * life * spread);
	VERTEX += INV_VIEW_MATRIX[0].xyz * corner.x + INV_VIEW_MATRIX[1].xyz * corner.y;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float soft_edge = 1.0 - smoothstep(0.09, 0.98, length(p));
	float granular = basalt_weather(vec2(UV.x * 7.7 + COLOR.r * 29.0, UV.y * 5.3 - TIME * 0.44));
	float mist = soft_edge * smoothstep(0.17, 0.78, granular) * 0.51;
	float speck = soft_edge * smoothstep(0.07, 0.87, 1.0 - abs(p.x)) * 0.82;
	ALBEDO = mix(vec3(0.75, 0.84, 0.86), vec3(0.88, 0.95, 0.94), COLOR.g);
	ALPHA = mix(mist, speck, COLOR.g) * sin(life * 3.14159) * COLOR.b;
}
