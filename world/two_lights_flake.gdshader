shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, blend_mix;
// A falling flake in a place with two lights: blue in the dusk, and gold from
// the moment it drifts into the morning.
#include "res://world/two_lights.gdshaderinc"

uniform float much = 0.8;

varying vec3 colour;

void vertex() {
	vec3 at_world = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
	vec3 at = at_pane(at_world);
	// The glass shines on those that fall before it, too.
	float gold = front > 0.0 && beside(at) ? smoothstep(-1.5, 0.1, at.z) * smoothstep(0.0, 0.4, front - max(at.z, 0.0) * 0.88) : 0.0;
	colour = mix(vec3(0.60, 0.69, 0.88), vec3(1.0, 0.83, 0.60), gold);
}

void fragment() {
	float far = length(UV - 0.5) * 2.0;
	ALBEDO = colour;
	ALPHA = (1.0 - smoothstep(0.25, 1.0, far)) * much * COLOR.a;
}
