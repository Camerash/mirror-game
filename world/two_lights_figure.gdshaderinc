// Her, or her sister, in the light of the place she stands in. Three shaders use
// it: `two_lights_figure` draws her whole. When her reflection comes or goes,
// `two_lights_veil` lays down only how near she is, and `two_lights_thin` then
// draws the nearest of her as thin as `shown`, so that nothing of her shows
// through herself and nothing breaks into dots.
#include "res://world/two_lights.gdshaderinc"

uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
// Her reflection, which is her sister once the sun is up in it.
uniform bool reflection = false;
// How much of the reflection is there: it comes and goes, it never cuts.
uniform float shown = 1.0;
uniform vec3 sun_way = vec3(0.7, 0.4, -0.55);
uniform vec3 sky : source_color = vec3(0.40, 0.50, 0.68);
uniform vec3 ground : source_color = vec3(0.30, 0.36, 0.48);
uniform vec3 dusk_way = vec3(-0.55, 0.78, -0.30);

varying vec3 world;
varying vec3 way;
varying vec3 along;
varying vec3 across;
// 0 cloth, 1 knitted wool, 2 hair, 3 skin, 4 eyes, 5 leather and horn.
varying float cloth;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	along = (MODEL_MATRIX * vec4(TANGENT, 0.0)).xyz;
	across = (MODEL_MATRIX * vec4(BINORMAL, 0.0)).xyz;
	cloth = COLOR.r * 8.0;
}

void fragment() {
	vec3 at = at_pane(world);
	if (reflection && in_morning(world, CAMERA_POSITION_WORLD, FRAGCOORD.xy) == 0) {
		discard;
	}
#ifdef VEIL
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
#else
	int kind = int(cloth + 0.5);
	vec2 bump = texture(relief, UV).rg * 2.0 - 1.0;
	vec3 n = normalize(normalize(way) + (normalize(along) * bump.x + normalize(across) * bump.y) * 1.15);
	vec3 eye = normalize(CAMERA_POSITION_WORLD - world);
	vec3 local = world - figure.xyz;
	// The shade in the folds is painted in already (`art_sources/her/build.py`).
	vec3 body = texture(colour, UV).rgb;
	// Less sky comes low on her.
	float open_sky = mix(0.76, 1.0, smoothstep(0.02, 0.45, local.y));
	float under = kind == 3 ? 0.92 : 1.0;
	float edge = pow(1.0 - clamp(dot(n, eye), 0.0, 1.0), 3.0);
	// She steps through the glass into the morning, and it takes her as she goes.
	float risen = reflection ? dawn : (front > 0.5 && beside(at) ? smoothstep(-0.10, 0.14, at.z) : 0.0);
	vec3 seen = vec3(0.0), sunlit = vec3(0.0);
	// What is dark has no bright edge.
	float rim = mix(0.25, 1.0, clamp(dot(body, vec3(1.1)), 0.0, 1.0));
	if (risen > 0.0) {
		float sun = clamp(dot(n, sun_way) * 0.78 + 0.22, 0.0, 1.0);
		vec3 air = mix(vec3(0.42, 0.38, 0.42), vec3(0.46, 0.52, 0.70), n.y * 0.5 + 0.5);
		// Gold on blue is grey, so her coat meets a paler sun than her skin does.
		vec3 gold = kind == 0 ? vec3(0.94, 0.79, 0.62) : vec3(1.0, 0.72, 0.42);
		vec3 own = kind == 0 ? max(mix(vec3(dot(body, vec3(0.30, 0.50, 0.20))), body, 1.35), vec3(0.0)) : body;
		sunlit = own * (air * open_sky * 0.60 + gold * sun * sun * 0.98) * under;
		// The lit snow and the bright glass shine back at her, most on her face.
		float back = clamp(dot(n, normalize(eye + vec3(0.0, 0.15, 0.0))), 0.0, 1.0);
		sunlit += body * vec3(1.0, 0.64, 0.38) * back * (kind == 3 ? 0.62 : (kind == 2 ? 0.08 : 0.20));
		if (kind == 2) {
			// Dark hair stays dark and turns brown, not green, in yellow light.
			sunlit *= vec3(0.86, 0.72, 0.70);
			sunlit += vec3(1.0, 0.62, 0.34) * pow(clamp(dot(n, normalize(sun_way + eye)), 0.0, 1.0), 18.0) * 0.13;
		}
		sunlit += vec3(1.0, 0.74, 0.46) * edge * rim * 0.20 * clamp(dot(n, sun_way) + 0.7, 0.0, 1.0);
	}
	if (risen < 1.0) {
		float key = clamp(dot(n, dusk_way) * 0.6 + 0.4, 0.0, 1.0);
		seen = body * (mix(ground, sky, n.y * 0.5 + 0.5) * open_sky + vec3(0.42, 0.52, 0.70) * key * key * 0.80) * under;
		if (kind == 2) {
			seen += vec3(0.30, 0.40, 0.58) * pow(clamp(dot(n, normalize(dusk_way + eye)), 0.0, 1.0), 10.0) * 0.16;
		}
		seen += sky * edge * 0.10;
		if (!reflection) {
			seen += body * morning_color * glow(world, n) * 2.6;
			float warm = spill(at, normalize((to_pane * vec4(n, 0.0)).xyz));
			seen += body * morning_color * warm * 1.15 + morning_color * edge * warm * 0.30;
		}
	}
	seen = mix(seen, sunlit, risen);
	ALBEDO = film(seen);
#ifdef THIN
	ALPHA = shown;
#endif
#endif
}
