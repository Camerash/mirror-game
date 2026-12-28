shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// The glass: the other side shows through it, so it only adds a little of
// its own: morning haze, a slant of light, and old spots near the edge.
#include "res://world/two_lights.gdshaderinc"

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = vec2(UV.x, 1.0 - UV.y);
	float side = min(min(uv.x, 1.0 - uv.x) * 1.3, min(uv.y * 1.8, (1.0 - uv.y) * 1.8));
	float slant = uv.x * 0.55 + uv.y;
	float sheen = smoothstep(0.86, 0.90, slant) * (1.0 - smoothstep(1.02, 1.06, slant)) + 0.6 * smoothstep(1.10, 1.13, slant) * (1.0 - smoothstep(1.16, 1.19, slant));
	float haze = 0.01 + 0.05 * smoothstep(0.35, 1.0, uv.y);
	vec3 seen = morning_color * vec3(0.95, 0.90, 0.92);
	float cover = haze + sheen * 0.045 + (1.0 - smoothstep(0.0, 0.05, side)) * 0.16;
	// It brightens while it grows, as a glass does that turns to the light.
	float gather = open * (1.0 - open) * 4.0 * dawn;
	ALBEDO = seen * (1.0 + gather * 0.4);
	ALPHA = clamp(cover + gather * 0.04, 0.0, 1.0);
}
