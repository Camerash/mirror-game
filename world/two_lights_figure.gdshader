shader_type spatial;
render_mode unshaded, shadows_disabled;
// Her, or her sister, in the light of the place she stands in.
#include "res://world/two_lights.gdshaderinc"

uniform vec3 colour : source_color = vec3(0.5);
// 0 plain cloth, 1 knitted wool, 2 hair, 3 skin.
uniform int kind = 0;
// Her reflection, which is her sister once the sun is up in it.
uniform bool reflection = false;
// How much of the reflection is there: it comes and goes, it never cuts.
uniform float shown = 1.0;
uniform vec3 sun_way = vec3(0.7, 0.4, -0.55);
uniform vec3 sky : source_color = vec3(0.40, 0.50, 0.68);
uniform vec3 ground : source_color = vec3(0.30, 0.36, 0.48);
// Turns a reflection back, so that her clothes have the same weave in it.
uniform mat3 turned = mat3(1.0);
uniform vec3 dusk_way = vec3(-0.55, 0.78, -0.30);

varying vec3 world;
varying vec3 way;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 at = at_pane(world);
	if (reflection && (shown <= grain_at(FRAGCOORD.xy) || in_morning(world, CAMERA_POSITION_WORLD, FRAGCOORD.xy) == 0)) {
		discard;
	}
	vec3 n = normalize(way);
	vec3 eye = normalize(CAMERA_POSITION_WORLD - world);
	vec3 local = turned * (world - figure.xyz);
	vec3 body = colour;
	if (kind == 1) {
		// Ribs that run up to the pompom.
		float around = atan(local.x, local.z);
		float rib = abs(sin(around * 19.0));
		float row = abs(sin(local.y * 330.0 + rib * 1.4));
		body *= 0.80 + 0.17 * smoothstep(0.1, 0.8, rib) + 0.05 * row;
	} else if (kind == 0) {
		body *= 0.94 + 0.12 * noise31(local * vec3(150.0, 90.0, 150.0));
	}
	// The cloth low on her is a little darker: less sky comes there.
	float open_sky = mix(0.68, 1.0, smoothstep(0.02, 0.45, local.y));
	float under = kind == 3 ? 0.88 : 1.0;
	float edge = pow(1.0 - clamp(dot(n, eye), 0.0, 1.0), 3.0);
	// She steps through the glass into the morning, and it takes her as she goes.
	float risen = reflection ? dawn : (front > 0.5 && beside(at) ? smoothstep(-0.10, 0.14, at.z) : 0.0);
	vec3 seen = vec3(0.0), sunlit = vec3(0.0);
	if (risen > 0.0) {
		float sun = clamp(dot(n, sun_way) * 0.78 + 0.22, 0.0, 1.0);
		vec3 air = mix(vec3(0.42, 0.38, 0.42), vec3(0.46, 0.52, 0.70), n.y * 0.5 + 0.5);
		sunlit = body * (air * open_sky * 0.60 + vec3(1.0, 0.72, 0.42) * sun * sun * 0.98) * under;
		// The lit snow and the bright glass shine back at her, most on her face.
		float back = clamp(dot(n, normalize(eye + vec3(0.0, 0.15, 0.0))), 0.0, 1.0);
		sunlit += body * vec3(1.0, 0.64, 0.38) * back * (kind == 3 ? 0.62 : 0.20);
		if (kind == 2) {
			sunlit += vec3(1.0, 0.62, 0.34) * pow(clamp(dot(n, normalize(sun_way + eye)), 0.0, 1.0), 14.0) * 0.30;
		}
		sunlit += vec3(1.0, 0.74, 0.46) * edge * 0.20 * clamp(dot(n, sun_way) + 0.7, 0.0, 1.0);
	}
	if (risen < 1.0) {
		float key = clamp(dot(n, dusk_way) * 0.6 + 0.4, 0.0, 1.0);
		seen = body * (mix(ground, sky, n.y * 0.5 + 0.5) * open_sky + vec3(0.42, 0.52, 0.70) * key * key * 0.80) * under;
		if (kind == 2) {
			seen += vec3(0.30, 0.40, 0.58) * pow(clamp(dot(n, normalize(dusk_way + eye)), 0.0, 1.0), 10.0) * 0.16;
		}
		seen += sky * edge * 0.10;
		if (!reflection) {
			seen += body * morning_color * glow(world, n) * 1.5;
			float warm = spill(at, normalize((to_pane * vec4(n, 0.0)).xyz));
			seen += body * morning_color * warm * 0.62 + morning_color * edge * warm * 0.16;
		}
	}
	seen = mix(seen, sunlit, risen);
	ALBEDO = film(seen);
}
