shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A breath of light in the shape of the glass, where the mirror could stand next.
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
	// Its line is where the frame would be, whole up to the top, and a little light
	// stands in it, so that it is read as one shape.
	float line = exp(-inside * inside * (inside < 0.0 ? 1500.0 : 420.0));
	float low = 1.0 - smoothstep(0.0, glass.y * 1.05, at.y);
	float full = smoothstep(0.0, 0.06, inside) * (0.35 + 0.65 * exp(-inside * 7.0));
	ALBEDO = warm * (line * mix(0.40, 0.46, low) + full * 0.085) * (0.88 + 0.12 * sin(ice_time * 1.7));
	ALPHA = much;
}
