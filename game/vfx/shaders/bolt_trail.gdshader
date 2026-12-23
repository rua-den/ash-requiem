shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Burning tail of the caster's bolt. One static strip shared by every bolt: the vertex shader lays it straight
// behind the bolt, so flight costs no mesh rebuilds. Mix blend keeps it violet over bright floor embers.
#define ASH_CURVE
#include "res://game/vfx/shaders/cinder_ribbon.gdshaderinc"

uniform float width = 0.22;
instance uniform vec3 axis = vec3(1.0, 0.0, 0.0);

void vertex() {
	float k = UV.x;
	vec3 centre = -axis * length_m * (1.0 - k);
	vec3 side = cross(axis, CAMERA_POSITION_WORLD - (MODEL_MATRIX[3].xyz + centre));
	side = side / max(length(side), 0.0001);
	// The bolt node is never rotated or scaled, so model-space offsets are world offsets.
	VERTEX = centre + side * (UV.y * 2.0 - 1.0) * width * pow(k, 0.7);
}
