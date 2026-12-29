shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// The bit of snow and mist that keeps her while the place under her changes.
#include "res://world/two_lights.gdshaderinc"

uniform float much = 0.0;
// How much of it is snow, and not only mist.
uniform float firm_part = 1.0;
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
	float snow = 1.0 - smoothstep(0.18, 0.52, far + (drift - 0.5) * 0.24);
	vec3 seen = mix(morning_color * vec3(0.72, 0.64, 0.62), vec3(0.97, 0.84, 0.71), snow) * (0.90 + 0.20 * drift);
	seen *= 1.0 - contact(world) * 0.85;
	ALBEDO = film(seen);
	ALPHA = much * mix(edge * 0.62, 0.96, snow * firm_part);
}
