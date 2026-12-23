shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Tail of a flying soul. One static strip shared by every soul: the vertex shader lays it along that soul's
// flight curve (the same smoothstepped quadratic as AshSoulPickup.fly), so flights cost no mesh rebuilds.
#define ASH_CURVE
#include "res://game/vfx/shaders/cinder_ribbon.gdshaderinc"

uniform float width = 0.14;
instance uniform vec3 from_pos = vec3(0.0);
instance uniform vec3 ctrl_pos = vec3(0.0);
instance uniform vec3 to_pos = vec3(0.0);
instance uniform float head_t = 0.0;
instance uniform float span = 0.0;

void vertex() {
	float k = UV.x;
	float t = head_t - span * (1.0 - k);
	float u = t * t * (3.0 - 2.0 * t);
	vec3 centre = mix(mix(from_pos, ctrl_pos, u), mix(ctrl_pos, to_pos, u), u);
	vec3 tangent = mix(ctrl_pos - from_pos, to_pos - ctrl_pos, u);
	tangent = length(tangent) > 0.0001 ? normalize(tangent) : vec3(1.0, 0.0, 0.0);
	vec3 side = cross(tangent, CAMERA_POSITION_WORLD - centre);
	side = side / max(length(side), 0.0001);
	// The mesh instance is top level at the origin, so model space is world space.
	VERTEX = centre + side * (UV.y * 2.0 - 1.0) * width * pow(k, 0.8);
}
