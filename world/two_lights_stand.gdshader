shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// While she moves the mirror: a breath of light in the shape of the glass, where it
// could stand next.
#include "res://world/two_lights.gdshaderinc"

uniform float much = 0.0;
uniform float ice_time = 0.0;
uniform vec3 warm : source_color = vec3(1.0, 0.82, 0.56);
varying vec2 at;

void vertex() {
	at = VERTEX.xy;
}

void fragment() {
	float inside = opening(at);
	// Its line is where the frame would be, clear at the foot, and it fades upward.
	float line = exp(-inside * inside * (inside < 0.0 ? 1500.0 : 420.0));
	float low = 1.0 - smoothstep(0.0, glass.y * 1.05, at.y);
	ALBEDO = warm * line * mix(0.10, 0.46, low) * (0.85 + 0.15 * sin(ice_time * 1.7));
	ALPHA = much;
}
