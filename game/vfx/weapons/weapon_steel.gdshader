shader_type spatial;
// Dark lit steel for the CC0 weapon models: a fresnel rim in the weapon's element colour and a heat
// gradient that glows toward the blade tip (along the mesh's own Y axis, heat_from -> heat_to).
// `energy` scales rim + heat so rigs can flare on hit / issen (see AshWeaponModel.set_energy).
uniform vec4 albedo : source_color = vec4(0.12, 0.13, 0.16, 1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 0.5, 0.15, 1.0);
uniform vec4 heat_color : source_color = vec4(1.0, 0.35, 0.06, 1.0);
uniform float rim_power : hint_range(0.5, 8.0) = 2.4;
uniform float rim_strength : hint_range(0.0, 4.0) = 0.9;
uniform float heat_amount : hint_range(0.0, 4.0) = 0.0;
uniform float heat_from = 0.0;
uniform float heat_to = 1.0;
uniform float energy : hint_range(0.0, 8.0) = 1.0;
uniform float roughness : hint_range(0.0, 1.0) = 0.45;
uniform float metallic : hint_range(0.0, 1.0) = 0.55;
uniform float edge_dark : hint_range(0.0, 1.0) = 0.0;
uniform float fill : hint_range(0.0, 1.0) = 0.22;

varying float v_axis;

void vertex() {
	v_axis = VERTEX.y;
}

void fragment() {
	float f = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
	// edge_dark: face-on surfaces keep the bright steel, grazing edges fall to near-black so the ember rim reads.
	vec3 base = albedo.rgb * (1.0 - edge_dark * smoothstep(0.1, 0.8, f));
	ALBEDO = base;
	ROUGHNESS = roughness;
	METALLIC = metallic;
	float h = smoothstep(heat_from, heat_to, v_axis) * heat_amount;
	EMISSION = base * fill + (rim_color.rgb * f * rim_strength + heat_color.rgb * h) * energy;
}
