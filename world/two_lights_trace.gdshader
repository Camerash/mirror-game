shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled;
// The ring where the mirror hides it: a thin gold line in the morning air, so
// that the place she wants to reach is never lost. Nothing covers it: it is the
// near half, and only kerbs and snow lie before it.
#include "res://world/two_lights.gdshaderinc"

uniform float ice_time = 0.0;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 at = at_pane(world);
	if (in_glass || front <= 0.0 || at.z <= 0.02) {
		discard;
	}
	float shimmer = 0.75 + 0.25 * sin(ice_time * 1.3 + world.x * 5.0);
	ALBEDO = vec3(1.0, 0.64, 0.18);
	ALPHA = 0.70 * shimmer * clamp(behind_edge(at, world) * 2.0, 0.0, 1.0);
}
