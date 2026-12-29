shader_type spatial;
render_mode diffuse_burley;

#include "res://game/campaign/veyr/terrain/fractured_basalt.gdshaderinc"

uniform float hammer_center_x = 0.0;
varying vec2 metres;

void vertex() {
	metres = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = basalt_strata(metres);
	float tumble = basalt_weather(p * vec2(0.44, 0.68));
	float cinder = basalt_weather(p * vec2(2.55, 3.88));
	float grain = basalt_weather(p * vec2(15.3, 18.7));
	float edge = UV.y - abs(UV.x);
	float shoulder = 1.0 - smoothstep(0.21, 1.79, edge + (cinder - 0.5) * 0.48);
	vec2 plate = basalt_fracture((p + vec2(cinder, tumble) * 0.39) * vec2(0.63, 0.79));
	vec2 fissure = basalt_chips(plate);
	vec3 chips = basalt_gravel(p * vec2(5.1, 6.9));

	// Burnished slag and iron-rich fines collect in streaks around the apron.
	float plume = basalt_weather(vec2(p.x * 2.8, p.y * 0.64) + vec2(tumble * 0.73, 0.0));
	float soot = smoothstep(0.35, 0.71, plume * 0.47 + tumble * 0.27 + plate.y * 0.11 + shoulder * 0.36);
	float glaze = smoothstep(0.32, 0.72, cinder * 0.47 + plume * 0.34 + grain * 0.19);
	vec3 earth = mix(vec3(0.305, 0.259, 0.234), vec3(0.434, 0.353, 0.307), glaze);
	vec3 clinker = mix(vec3(0.148, 0.139, 0.151), vec3(0.315, 0.261, 0.237), plate.y);
	vec3 color = mix(earth, clinker, 0.21 + 0.64 * soot);
	float open_seam = fissure.x * (0.14 + 0.86 * smoothstep(0.31, 0.76, cinder * 0.57 + plume * 0.43));
	color *= 0.87 + 0.12 * cinder + 0.13 * grain - 0.41 * open_seam + fissure.y * 0.19;
	color = mix(color, mix(clinker * 0.54, earth * 1.28, chips.y), chips.x * (0.21 + 0.43 * soot));

	// The cast was dragged out in an arc, leaving multiple broken scoring marks.
	float arc_distance = abs(length((metres - vec2(2.9, -11.5)) * vec2(0.93, 0.67)) - 6.5);
	float drag = 1.0 - smoothstep(0.064, 0.23, abs(arc_distance - 0.26));
	float gouge = 1.0 - smoothstep(0.029, 0.12, abs(arc_distance - 0.49));
	float worn = smoothstep(0.19, 0.67, tumble + 0.18 * cinder);
	color *= 1.0 - worn * (drag * 0.17 + gouge * 0.10);

	// A broken crust holds a trace of heat along the chasm side. The
	// protective layer over the trip hammer stays dark beneath its warning.
	float hot_span = smoothstep(-29.0, -23.0, metres.y) * (1.0 - smoothstep(-9.4, -6.6, metres.y));
	float heat_room = smoothstep(-0.43, 0.63, UV.x);
	float rivulet = 1.0 - smoothstep(0.034, 0.14, abs(edge - 0.31 - (cinder - 0.5) * 0.48));
	float leaked = (1.0 - smoothstep(0.034, 0.13, abs(edge - 0.67 - (plume - 0.5) * 0.75))) * grain;
	float heat = hot_span * heat_room * shoulder * smoothstep(0.41, 0.63, tumble * 0.56 + cinder * 0.44);
	float ember = heat * max(rivulet * 0.69 + leaked * 0.32, open_seam * 0.53);
	float hammer = (1.0 - smoothstep(1.68, 2.0, abs(metres.x - hammer_center_x))) *
		smoothstep(-19.7, -18.8, metres.y) * (1.0 - smoothstep(-13.3, -12.3, metres.y));
	// Scattered matte coke rests against the sides and under the workshops.
	vec3 fragments = basalt_gravel(p * vec2(2.1, 2.9) + 21.7);
	float pockets = smoothstep(0.46, 0.75, tumble * 0.52 + plume * 0.31 + cinder * 0.17);
	float coal = fragments.x * pockets * shoulder * smoothstep(0.19, 0.67, fragments.z) * (1.0 - hammer);
	vec3 charcoal = mix(vec3(0.063, 0.053, 0.055), vec3(0.170, 0.133, 0.111), fragments.y);
	ALBEDO = mix(mix(color, clinker, hammer * 0.27) + vec3(0.115, 0.043, 0.014) * heat, charcoal, coal * 0.91);
	EMISSION = vec3(0.020, 0.012, 0.010) * (0.83 - 0.51 * soot) + vec3(0.69, 0.205, 0.045) * ember;
	ROUGHNESS = mix(0.91, 0.71, glaze * soot);
	SPECULAR = 0.23;
	float height = grain * 0.0014 + chips.x * 0.0017 + fissure.y * 0.0013
		+ coal * 0.008 - open_seam * 0.009 - drag * 0.002;
	NORMAL = basalt_relief(VERTEX, NORMAL, height);
}
