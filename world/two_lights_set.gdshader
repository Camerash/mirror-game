shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// A modelled place, its light baked in: dusk on her side, morning on the
// other. The same mesh draws the reflection (`reflection` true), moved by the
// mirror, and shows only where the mirror's light has come.
#include "res://world/two_lights.gdshaderinc"

uniform sampler2D light : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float scale = 1.0;
// The other light, for a reflection where the sun has not risen yet.
uniform sampler2D dusk_light : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float dusk_scale = 1.0;
uniform bool reflection = false;
uniform float water = -1.7;
uniform vec3 mist : source_color = vec3(0.2, 0.26, 0.36);
// The way to the brightest part of the evening sky.
uniform vec3 dusk_way = vec3(-0.55, 0.78, -0.30);
uniform vec3 sun_way = vec3(0.7, 0.4, -0.55);
// A tap: its place and how strong it still is.
uniform vec4 tap = vec4(0.0);

varying vec3 world;
varying vec3 way;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 at = at_pane(world);
	int morning = 0;
	if (reflection) {
		morning = in_morning(world, CAMERA_POSITION_WORLD, FRAGCOORD.xy);
		if (morning == 0 || !in_glass && world.y < water - 0.02) {
			discard;
		}
	} else if (world.y < water - 0.02 || taken(world, CAMERA_POSITION_WORLD, FRAGCOORD.xy)) {
		discard;
	}
	vec3 seen = texture(light, UV).rgb * scale;
	vec3 eye = normalize(CAMERA_POSITION_WORLD - world);
	vec3 up = normalize(way);
	if (reflection) {
		// Her sister stands in the sun.
		float shade = figure_shade(world + up * 0.01, sun_way, 3.0, 0.045);
		float faces_sun = smoothstep(0.02, 0.25, dot(up, sun_way));
		seen *= mix(vec3(1.0), vec3(0.30, 0.34, 0.46), shade * faces_sun);
		seen *= 1.0 - contact(world) * 0.90;
		// First sun: gold, and never so bright that the snow loses its shape.
		seen *= vec3(0.86, 0.75, 0.63);
		if (dawn < 1.0) {
			vec3 before = texture(dusk_light, UV).rgb * dusk_scale * vec3(1.14, 1.12, 1.10) * (1.0 - contact(world) * 0.92);
			seen = mix(before, seen, dawn);
		}
	} else {
		seen *= vec3(1.14, 1.12, 1.10) * (1.0 - contact(world) * 0.92);
		seen *= 1.0 - 0.42 * figure_shade(world + up * 0.01, normalize(dusk_way), 1.2, 0.20) * clamp(up.y, 0.0, 1.0);
		// The baked dusk stands for how bright the thing itself is; warm light
		// has its own colour on it.
		vec3 body = mix(seen, vec3(dot(seen, vec3(0.30, 0.50, 0.20))), 0.75);
		// The last of the sky along the edges that turn away.
		seen += vec3(0.055, 0.085, 0.140) * pow(1.0 - clamp(dot(up, eye), 0.0, 1.0), 2.5);
		seen += body * morning_color * glow(world, up) * 26.0;
		vec3 way_at = normalize((to_pane * vec4(up, 0.0)).xyz);
		float warm = spill(at, way_at);
		if (warm > 0.002) {
			vec3 source = (inverse(to_pane) * vec4(0.0, glass.y * 0.55, 0.0, 1.0)).xyz - world;
			float away = length(source);
			warm *= 1.0 - 0.88 * figure_shade(world + up * 0.01, source / away, away, 0.22);
			seen += body * morning_color * warm * 3.4;
		}
	}
	seen += morning_color * 0.35 * tap.w * exp(-pow((distance(world, tap.xyz) - (1.0 - tap.w) * 0.32) * 26.0, 2.0));
	// Where the mirror cuts through stone, the inside of the far wall is seen: it
	// is drawn as the plain face of the cut.
	vec3 surface = normalize(cross(dFdx(world), dFdy(world)));
	surface *= sign(dot(surface, eye));
	if (dot(surface, up) < -0.15) {
		seen = (reflection ? vec3(0.300, 0.205, 0.135) : vec3(0.070, 0.082, 0.110)) * (0.80 + 0.40 * noise31(vec3(SCREEN_UV * 60.0, 1.0)));
	}
	// The foot of the place goes into the mist on the water.
	float low = in_glass && reflection ? 0.0 : 1.0 - smoothstep(water, water + 0.75, world.y + (noise31(world * 2.5 + vec3(TIME * 0.05, 0.0, 0.0)) - 0.5) * 0.35);
	vec3 air = reflection ? mix(mist, morning_color * vec3(0.62, 0.50, 0.46), 0.75) : mist;
	seen = mix(seen, air, low * (morning == 2 ? 0.25 : 0.62));
	if (morning == 2) {
		// The memory is thin: the dusk behind it shows through, less near the
		// glass, where its light still warms the stone.
		float out_of = length(vec3(max(abs(at.x) - glass.x, 0.0), at.y * 0.3, at.z));
		float near = exp(-out_of * 0.30);
		vec3 warm_haze = vec3(0.150, 0.150, 0.190) * mix(1.0, 0.36, near) + morning_color * 0.040 * near;
		vec3 thin = warm_haze + seen * vec3(0.98, 0.90, 0.88) * mix(0.24, 0.88, near);
		// The water keeps less of it, and stays dark.
		if (CAMERA_POSITION_WORLD.y < water) {
			thin = seen * vec3(0.62, 0.56, 0.56) + vec3(0.020, 0.028, 0.045);
		}
		seen = mix(thin, seen, made_real(at));
		// Where the morning is still coming, it is all light.
		seen += morning_color * 1.3 * exp(-behind_edge(at, world) * 6.0);
	}
	ALBEDO = film(seen);
}
