shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The warm light round the small mirror while it calls to be raised. It has the
// shape of the glass, and the mirror button has the same light.
#include "res://world/two_lights.gdshaderinc"

uniform float much = 0.0;
uniform vec3 warm : source_color = vec3(1.0, 0.79, 0.50);
// How far it goes, in the measure of the glass.
uniform float far = 0.75;
varying vec2 at;

void vertex() {
	at = VERTEX.xy;
}

void fragment() {
	vec2 p = vec2(abs(at.x), at.y);
	float beside = length(max(vec2(p.x - glass.x, -p.y), vec2(0.0)));
	if (p.y > STRAIGHT) {
		vec2 q = vec2(p.x, p.y - STRAIGHT);
		beside = max(length(q) * (1.0 - 1.0 / max(length(q / vec2(glass.x, glass.y - STRAIGHT)), 0.001)), 0.0);
	}
	float fall = clamp(1.0 - beside / far, 0.0, 1.0);
	// Little of it lies over what is seen in the glass.
	ALBEDO = warm * fall * fall * fall * (beside > 0.0 ? 0.46 : 0.10);
	ALPHA = much;
}
