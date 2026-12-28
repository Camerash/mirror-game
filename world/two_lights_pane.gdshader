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
	float haze = 0.01 + 0.10 * smoothstep(0.35, 1.0, uv.y);
	vec3 seen = morning_color * vec3(0.95, 0.90, 0.92);
	float cover = haze + sheen * 0.045 + (1.0 - smoothstep(0.0, 0.05, side)) * 0.16;
	// While the light comes, the glass is all light.
	float flash = open * (1.0 - smoothstep(0.0, 1.4, front));
	// Small, in her hand: her sister looks out of it, soft, in the morning.
	vec2 p = vec2((uv.x - 0.5) * 1.2, uv.y * 1.86 - 0.86);
	vec3 small = mix(vec3(0.84, 0.50, 0.25), vec3(0.96, 0.68, 0.38), smoothstep(-0.7, 0.9, p.y));
	small = mix(small, vec3(0.30, 0.36, 0.40), smoothstep(0.08, -0.08, length((p + vec2(0.0, 0.98)) * vec2(1.0, 0.80)) - 0.46));
	small = mix(small, vec3(0.085, 0.045, 0.035), smoothstep(0.09, -0.09, length((p - vec2(0.0, -0.06)) * vec2(1.0, 0.92)) - 0.41) * smoothstep(-0.46, -0.40, p.y));
	small = mix(small, vec3(0.94, 0.62, 0.45), smoothstep(0.09, -0.09, length((p - vec2(0.0, -0.16)) * vec2(1.0, 1.04)) - 0.27) * smoothstep(0.06, 0.0, p.y));
	vec2 hat = p - vec2(0.0, 0.10);
	small = mix(small, vec3(0.97, 0.90, 0.78), smoothstep(0.08, -0.08, length(hat * vec2(1.0, 0.92)) - 0.45) * smoothstep(-0.03, 0.03, hat.y));
	small = mix(small, vec3(1.0, 0.94, 0.84), smoothstep(0.08, -0.08, length(p - vec2(0.0, 0.64)) - 0.12));
	small = mix(small, vec3(0.10, 0.05, 0.04), 0.85 * smoothstep(0.045, 0.0, length(vec2(abs(p.x) - 0.115, (p.y + 0.17) * 0.8)) - 0.012));
	// Lit from one side, and darker toward the frame, as a picture in old glass is.
	small *= mix(0.62, 1.08, smoothstep(-0.55, 0.45, p.x)) * mix(0.70, 1.0, smoothstep(0.0, 0.16, side));
	ALBEDO = mix(seen * (1.0 + flash * 1.4), small, glint.w);
	ALPHA = clamp(mix(cover, 0.96, flash), 0.0, 1.0) * smoothstep(0.0, 0.15, open);
	ALPHA = max(ALPHA, glint.w * 0.98);
}
