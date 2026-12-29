shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_front, shadows_disabled, fog_disabled;
// The morning in the air over the other side: a slanted column of light that
// stands on what the mirror changes. A few steps through a box.
#include "res://world/two_lights.gdshaderinc"

uniform sampler2D depth_seen : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 sun_way = vec3(0.7, 0.4, -0.55);
uniform float strength = 1.0;
uniform float water = -1.7;
uniform float ice_time = 0.0;
// The way the light falls through the air. It is steeper than the sun that
// lights the snow, so that it reads as a shaft in the picture.
uniform vec3 shaft_way = vec3(0.45, 0.62, -0.64);
const int STEPS = 10;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 ray = normalize(world - eye);
	vec4 there = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_seen, SCREEN_UV).r, 1.0);
	float stop = length(there.xyz / there.w);
	// Where a point is, seen from the mirror, once it has followed the light
	// down to the deck. Along the ray this is a straight line, so the part of
	// the ray that is in the shaft is known at once.
	vec3 a = at_pane(eye - shaft_way * (eye.y / shaft_way.y));
	vec3 b = (to_pane * vec4(ray - shaft_way * (ray.y / shaft_way.y), 0.0)).xyz;
	float wide = pane_reach.x * 0.80, deep = min(front, pane_reach.z * 0.62);
	vec2 across = (vec2(-wide, wide) - a.x) / (abs(b.x) < 0.0001 ? 0.0001 : b.x);
	vec2 along = (vec2(0.0, deep) - a.z) / (abs(b.z) < 0.0001 ? 0.0001 : b.z);
	float from = max(max(min(across.x, across.y), min(along.x, along.y)), 0.0);
	float to = min(min(max(across.x, across.y), max(along.x, along.y)), stop);
	to = min(to, (water - eye.y) / ray.y);
	float sum = 0.0;
	if (to > from) {
		float size = (to - from) / float(STEPS);
		float s = from + size * (0.5 + (hash31(vec3(FRAGCOORD.xy, 3.0)) - 0.5) * 0.35);
		// The air before her is clear, or her dark hair would turn brown in it. What
		// is behind her keeps its light, so that no dark hole is left around her.
		vec3 ahead = normalize((to_pane * vec4(ray, 0.0)).xyz);
		vec3 to_her = her_now + vec3(0.0, 0.42, 0.0) - at_pane(eye);
		float to_there = dot(to_her, ahead);
		float miss = length((to_her - ahead * to_there) * vec3(1.0, 0.6, 1.0));
		// Far beyond the glass she stands in the haze herself.
		float clear = mix(mix(0.18, 0.72, smoothstep(0.8, 2.4, her_now.z)), 1.0, smoothstep(0.10, 0.62, miss));
		for (int i = 0; i < STEPS; i++) {
			vec3 at = a + b * s;
			float high = eye.y + ray.y * s;
			float u = at.x / wide, v = at.z / max(deep, 0.01);
			// One side of the shaft has an edge that can be seen; it is soft everywhere else.
			float body = smoothstep(-1.0, -0.84, u) * (1.0 - smoothstep(-0.10, 1.0, u)) * smoothstep(0.08, 0.24, v) * (1.0 - smoothstep(0.45, 1.0, v));
			float streaks = 0.55 + 0.9 * texture(noises, vec2(at.x * 0.11 + 0.3, at.z * 0.030 + ice_time * 0.002)).z;
			sum += body * streaks * (high > 0.0 ? exp(-high * 0.20) : exp(high * 2.6)) * size * (s < to_there + 0.25 ? clear : 1.0);
			s += size;
		}
	}
	ALBEDO = morning_color * sum * 0.30 * strength * open * smoothstep(0.1, 1.6, front);
	ALPHA = 1.0;
}
