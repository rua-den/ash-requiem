shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://game/campaign/veyr/terrain/fractured_basalt.gdshaderinc"

uniform vec4 stone_color : source_color = vec4(0.38, 0.46, 0.43, 1.0);
uniform vec4 deposit_color : source_color = vec4(0.25, 0.28, 0.22, 1.0);

varying vec3 world_position;
varying vec3 world_normal;

float hash_cell(vec2 cell) {
	vec3 p = fract(cell.xyx * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float weather(vec2 metres) {
	vec2 cell = floor(metres);
	vec2 blend = smoothstep(vec2(0.0), vec2(1.0), fract(metres));
	float bottom = mix(hash_cell(cell), hash_cell(cell + vec2(1.0, 0.0)), blend.x);
	float top = mix(hash_cell(cell + vec2(0.0, 1.0)), hash_cell(cell + vec2(1.0, 1.0)), blend.x);
	return mix(bottom, top, blend.y);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 face = abs(normalize(world_normal));
	bool deck = face.y > 0.62;
	vec2 metres = deck ? world_position.xz : vec2(face.x > face.z ? world_position.z : world_position.x, world_position.y);
	vec2 block_size = deck ? vec2(1.48, 1.82) : vec2(1.54, 0.41);
	float broad = weather(metres * vec2(0.36, 0.23));
	float strata = weather(metres * vec2(1.3, 2.6));
	vec2 drift = vec2(strata - 0.5, weather(metres.yx * 2.2) - 0.5) * 0.055;
	vec2 bond = (metres + drift) / block_size;
	float row = floor(bond.y);
	bond.x += 0.5 * mod(row, 2.0) + (hash_cell(vec2(row, 17.0)) - 0.5) * 0.25;
	vec2 inset = abs(fract(bond) - 0.5) * block_size;
	vec2 edge = block_size * 0.5 - inset;
	float nick = smoothstep(0.48, 0.88, strata) * 0.024;
	// The diagonal clips small corners off the imperfect blocks.
	float distance_to_joint = min(min(edge.x, edge.y), (edge.x + edge.y - 0.075) * 0.707) - nick;
	float filter_width = max(fwidth(distance_to_joint) * 0.55, 0.006);
	float joint = smoothstep(0.008 - filter_width, 0.021 + filter_width, distance_to_joint);
	float bevel = smoothstep(0.017, 0.074, distance_to_joint);

	float luminance = dot(stone_color.rgb, vec3(0.2126, 0.7152, 0.0722));
	vec3 limestone = mix(stone_color.rgb, vec3(luminance), 0.58) * vec3(1.06, 1.07, 0.99);
	float block_value = hash_cell(floor(bond));
	float patina = smoothstep(0.33, 0.76, broad * 0.75 + strata * 0.25);
	vec3 stone = mix(limestone, deposit_color.rgb, 0.06 + patina * 0.30);
	stone *= 0.91 + block_value * 0.13 + (strata - 0.5) * 0.073;
	stone *= mix(0.65, 1.0, joint) * mix(0.91, 1.0, bevel);

	// Follow the old aqueduct deck's tapered shoulders. The wheel platform has no border.
	float half_width = mix(4.3, 3.2, 1.0 - smoothstep(-88.0, -87.0, world_position.z));
	float shoulder_distance = half_width - abs(world_position.x + 16.0);
	float aqueduct = step(-0.12, shoulder_distance) * step(world_position.z, -36.0) * step(-102.0, world_position.z);
	float wet = deck ? aqueduct * (1.0 - smoothstep(0.11, 0.88, shoulder_distance + (strata - 0.5) * 0.21)) : patina * 0.45;
	float inlay_width = max(fwidth(shoulder_distance) * 0.6, 0.009);
	float inlay = deck ? aqueduct * (1.0 - smoothstep(0.022, 0.039 + inlay_width, abs(shoulder_distance - 0.65))) : 0.0;
	vec3 aged_bronze = mix(vec3(0.067, 0.072, 0.063), vec3(0.123, 0.096, 0.056), broad);
	ALBEDO = mix(stone * mix(1.0, 0.70, wet), aged_bronze, inlay * joint * 0.66);
	ROUGHNESS = clamp(0.84 + patina * 0.08 - 0.20 * wet - 0.11 * inlay, 0.5, 0.96);
	SPECULAR = mix(0.23, 0.37, wet);

	float height = (joint * 0.002 + bevel * 0.003) + (strata - 0.5) * 0.001;
	if (deck) {
		// Cold, nearly black basalt under broken rainwater streaks.
		float folded = weather(metres * vec2(1.17, 0.83) + vec2(strata * 0.70, -broad));
		float grain = weather(metres * vec2(7.7, 5.7) + vec2(folded, 0.0));
		vec2 warped = metres + vec2(folded, strata) * 0.21 + vec2(grain, folded) * 0.12;
		vec2 plate = basalt_fracture(vec2(dot(warped, vec2(0.76, 0.34)),
			dot(warped, vec2(-0.22, 0.72))));
		vec2 fractures = basalt_chips(plate);
		float pool = smoothstep(0.52, 0.76, folded * 0.37 + broad * 0.36 + 0.23 * wet + 0.22 * plate.y);
		vec3 basalt = vec3(0.115, 0.120, 0.127) * (0.76 + 0.38 * plate.y + 0.20 * grain);
		basalt *= 1.0 - 0.53 * fractures.x + 0.36 * fractures.y;
		basalt = mix(basalt, vec3(0.019, 0.041, 0.043), pool * 0.43);
		ALBEDO = mix(basalt, aged_bronze, inlay * 0.23);
		float glint = smoothstep(0.49, 0.84, weather(metres * vec2(4.8, 1.1) + folded * 0.8));
		EMISSION = vec3(0.017, 0.022, 0.025) + vec3(0.079, 0.100, 0.114) * pool * glint * (0.37 + 0.63 * fractures.y);
		ROUGHNESS = mix(0.89, 0.51, pool);
		SPECULAR = mix(0.21, 0.42, pool);
		height = grain * 0.0017 + folded * 0.0023 - fractures.x * 0.004;
	}
	vec3 gradient_u = cross(dFdy(VERTEX), NORMAL);
	vec3 gradient_v = cross(NORMAL, dFdx(VERTEX));
	float determinant = dot(dFdx(VERTEX), gradient_u);
	NORMAL = normalize(max(abs(determinant), 0.000001) * NORMAL - sign(determinant) *
		(dFdx(height) * gradient_u + dFdy(height) * gradient_v));
}
