shader_type spatial;
render_mode unshaded, shadows_disabled;
stencil_mode write, 1;
// The ring in the paving. The real one has a cold light of its own, and it is the only
// thing that has. Its image is only metal in the sun.
#include "res://stones/look.gdshaderinc"

uniform bool image = false;
// 1 when she stands in it.
uniform float reached = 0.0;
uniform float breath = 0.0;
varying vec3 world;
varying vec3 way;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (image) {
		vec3 at = at_pane(world);
		if (min(min(1.0 - abs(at.x), at.z), deep - at.z) < 0.0 || stone_at(world.xz, 0.0)) {
			discard;
		}
		vec3 seen = vec3(0.60, 0.34, 0.12) * (0.55 + 0.75 * clamp(way.y, 0.0, 1.0)) * (0.8 + 0.4 * noise31(world * 17.0));
		ALBEDO = film(seen);
	} else {
		vec3 cold = vec3(0.70, 0.86, 1.12) * (0.95 + 0.22 * breath);
		vec3 warm = vec3(1.45, 1.05, 0.60);
		ALBEDO = mix(cold, warm, reached) * (0.72 + 0.42 * clamp(way.y, 0.0, 1.0));
	}
}
