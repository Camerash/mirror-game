shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// Mist that holds the ring where the mirror leaves no ground under it.
#include "res://world/two_lights.gdshaderinc"

uniform float much = 0.0;
uniform float ice_time = 0.0;
varying vec3 world;
varying vec2 at;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	at = UV * 2.0 - 1.0;
}

void fragment() {
	// Wisps turn round it, as snow does that nothing holds.
	float far = length(at);
	float round_ = atan(at.y, at.x) / 6.2831853;
	float wisps = texture(noises, vec2(round_ + far * 0.35 - ice_time * 0.07, far * 0.45 - ice_time * 0.10)).r;
	float drift = texture(noises, world.xz * 0.9 + ice_time * vec2(0.05, -0.03)).g;
	float edge = 1.0 - smoothstep(0.26, 0.98, far + (wisps - 0.5) * 0.62);
	ALBEDO = film(morning_color * vec3(0.72, 0.64, 0.62) * (0.90 + 0.20 * drift));
	ALPHA = much * edge * 0.62;
}
