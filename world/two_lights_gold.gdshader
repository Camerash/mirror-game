shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The ring in the paving: dull gold by dusk, bright in the morning and when
// the two halves meet.
#include "res://world/two_lights.gdshaderinc"

uniform bool reflection = false;
uniform float whole = 0.0;
// How much of its own light it has by dusk: more where it is far and small.
uniform float shines = 0.0;
// A ring that no mirror changes: it has no image, and it is the same in both lights.
uniform bool lone = false;
varying vec3 world;
varying vec3 way;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 at = at_pane(world);
	int morning = reflection ? in_morning(world, CAMERA_POSITION_WORLD, FRAGCOORD.xy) : 0;
	if (reflection ? lone || morning == 0 : (!lone || in_glass) && taken(world, CAMERA_POSITION_WORLD, FRAGCOORD.xy)) {
		discard;
	}
	if (lone && CAMERA_POSITION_WORLD.y < world.y) {
		// It lies on an island that is open below: the water would see it from there.
		discard;
	}
	float worn = 0.55 + 0.75 * smoothstep(0.15, 0.85, noise31(world * vec3(17.0, 3.0, 17.0))) * (0.6 + 0.4 * noise31(world * 60.0));
	vec3 gold = vec3(0.78, 0.52, 0.20) * worn;
	// The two edges of the band catch the light.
	float lip = 1.0 - clamp(way.y, 0.0, 1.0);
	gold *= 0.85 + lip * 0.9;
	vec3 seen = gold * vec3(0.40, 0.46, 0.58);
	if (reflection) {
		seen = mix(seen, gold * vec3(1.65, 1.25, 0.90), dawn);
	} else {
		seen += gold * morning_color * spill(at, vec3(0.0, 1.0, 0.0)) * 2.6 + gold * morning_color * glow(world, vec3(0.0, 1.0, 0.0)) * 12.0;
		seen *= 1.0 - contact(world) * 0.5;
	}
	seen += gold * vec3(1.0, 0.86, 0.62) * shines * (reflection ? 0.0 : 1.0);
	if (lone && (in_morning(world, CAMERA_POSITION_WORLD, FRAGCOORD.xy) > 0 || come_at(at, world) > 0.0)) {
		// In warm light it is a deeper gold, or it would be lost on the snow.
		seen = mix(seen, vec3(1.02, 0.56, 0.10) * (0.62 + 0.40 * worn), 0.75);
	}
	seen = mix(seen, vec3(0.98, 0.60, 0.19) * (0.70 + 0.34 * worn), whole * 0.85);
	ALBEDO = film(seen);
}
