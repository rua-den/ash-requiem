
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform bool haze = false;
uniform bool flame = false;
varying vec4 mote;

void vertex() {
	mote = INSTANCE_CUSTOM;
	float ember = step(0.5, mote.a);
	float life = fract(mote.r + TIME * mix(0.115, 0.23, ember));
	vec3 center = MODEL_MATRIX[3].xyz;
	center.y += mix(2.3 - life * 11.0, -7.0 + life * 5.4, ember);
	center.x += (life - 0.5) * 3.6 + 0.13 * sin(TIME * 2.0 + mote.g * 86.0);
	center.z += (life - 0.5) * -1.55;
	mote.r = smoothstep(0.01, 0.12, life) * (1.0 - smoothstep(0.78, 0.99, life));
	VERTEX *= vec3(0.48, 0.77 + ember * 0.64, 1.0) * (0.44 + mote.g * 0.68);
	if (haze) {
		center = MODEL_MATRIX[3].xyz + vec3(life * 3.4 - 0.7, 0.1 + life * 2.65, -1.5 * life);
		VERTEX = vec3((UV.x - 0.5) * (2.4 + life * 2.7), (UV.y - 0.5) * (1.0 + life * 1.6), 0.0);
	}
	if (flame) {
		float gust = sin(TIME * 6.0 + mote.g * 76.0);
		center = MODEL_MATRIX[3].xyz + vec3((mote.g - 0.5) * 1.30 + life * 0.14,
			0.30 + mote.b * 0.24 + life * 0.24, (mote.b - 0.5) * 0.85);
		VERTEX = vec3((UV.x - 0.5) * (0.20 + 0.53 * mote.b),
			(0.5 - UV.y) * (0.47 + 0.82 * mote.g + 0.095 * gust), 0.0);
	}
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1],
		INV_VIEW_MATRIX[2], vec4(center, 1.0));
}

void fragment() {
	vec2 point = abs(UV * 2.0 - 1.0);
	float edge = 1.0 - smoothstep(0.14, 0.99, point.x * 0.77 + point.y * 0.57);
	float ember = step(0.5, mote.a);
	vec3 cinder = mix(vec3(1.0, 0.32, 0.09), vec3(1.0, 0.66, 0.38), mote.g);
	ALBEDO = mix(vec3(0.65, 0.62, 0.61), cinder, ember);
	ALPHA = edge * mote.r * (0.22 + 0.38 * mote.b + 0.35 * ember);
	if (haze) {
		float cloud = length((UV * 2.0 - 1.0) * vec2(1.0, 1.12));
		float soft = (1.0 - smoothstep(0.13, 0.93, cloud));
		ALBEDO = mix(vec3(0.23, 0.20, 0.22), vec3(0.45, 0.31, 0.28), mote.b * 0.46);
		ALPHA = soft * soft * mote.r * 0.31;
	}
	if (flame) {
		float y = 1.0 - UV.y;
		float ripple = sin(y * 9.4 - TIME * 9.9 + mote.g * 29.0) * y * 0.15;
		float tongue = abs(UV.x - 0.50 - ripple - y * (mote.g - 0.45) * 0.38);
		float width = (0.13 + 0.27 * sin(PI * pow(y, 0.58))) * (1.0 - y * 0.75);
		float outer = 1.0 - smoothstep(width * 0.51, width * 1.35, tongue);
		float tip = 1.0 - smoothstep(0.68, 1.0, y + ripple);
		float core = (1.0 - smoothstep(0.02, width * 0.62, tongue)) *
			(1.0 - smoothstep(0.14, 0.82, y));
		ALBEDO = mix(vec3(0.92, 0.16, 0.027), vec3(1.0, 0.74, 0.27), core);
		ALPHA = outer * tip * smoothstep(0.0, 0.13, y) * (0.48 + 0.37 * mote.r);
	}
}
