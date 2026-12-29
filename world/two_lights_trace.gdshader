shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// The ring where the mirror hides it: a thin gold line in the morning air, so
// that the place she wants to reach is never lost.
#include "res://world/two_lights.gdshaderinc"

uniform float ice_time = 0.0;
// Whether ground lies under it now.
uniform float lies = 1.0;
// Kerbs and snow do not cover it, but posts and she do.
const float NEARER = 0.45;
varying vec3 world;
varying float side;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	side = 1.0 - clamp(NORMAL.y, 0.0, 1.0);
	vec3 seen = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(seen, 1.0);
	vec4 near = PROJECTION_MATRIX * vec4(seen * (1.0 - NEARER / length(seen)), 1.0);
	POSITION.z = near.z / near.w * POSITION.w;
}

void fragment() {
	vec3 at = at_pane(world);
	if (in_glass || front <= 0.0 || at.z <= 0.02) {
		discard;
	}
	float shimmer = 0.75 + 0.25 * sin(ice_time * 1.3 + world.x * 5.0);
	// On the morning's snow it is a deep gold with a dark edge, or it is not seen.
	ALBEDO = mix(vec3(1.0, 0.64, 0.18), mix(vec3(0.86, 0.47, 0.07), vec3(0.36, 0.17, 0.05), smoothstep(0.15, 0.7, side)), lies);
	ALPHA = mix(0.42, 0.95, lies) * (1.0 - 0.75 * unsettled) * shimmer * clamp(behind_edge(at, world) * 2.0, 0.0, 1.0);
}
