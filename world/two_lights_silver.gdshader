shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// Old silver: what it reflects is drawn by rule, and the hollows are dark.
#include "res://world/two_lights.gdshaderinc"

uniform vec3 sun_way = vec3(0.7, 0.4, -0.55);
varying vec3 world;
varying vec3 way;
varying vec3 plain;
uniform float in_water = 1.0;
uniform float shine = 1.0;
// How many dots of the screen the frame is wide.
varying float wide;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	plain = normalize(MODEL_MATRIX[2].xyz) * (NORMAL.z < 0.0 ? -1.0 : 1.0);
	wide = 0.10 * length(MODEL_MATRIX[0].xyz) * VIEWPORT_SIZE.y * 0.5 * abs(PROJECTION_MATRIX[1][1]) / max(-(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z, 0.1);
}

void fragment() {
	// In her hand the frame is a few dots wide: its beads and grooves would only
	// flicker there.
	float fine = smoothstep(5.0, 16.0, wide);
	vec3 n = normalize(mix(plain, normalize(way), mix(0.28, 1.0, fine)));
	n = normalize(n + (vec3(noise31(world * 60.0), noise31(world * 60.0 + 7.0), noise31(world * 60.0 + 19.0)) - 0.5) * 0.03);
	vec3 eye = normalize(CAMERA_POSITION_WORLD - world);
	vec3 r = reflect(-eye, n);
	float hollow = mix(0.95, smoothstep(0.25, 0.95, COLOR.r), fine);
	// A dusk sky with one bright band, over dark water.
	vec3 around = mix(vec3(0.030, 0.040, 0.062), vec3(0.20, 0.26, 0.36), smoothstep(-0.75, 0.25, r.y));
	around += vec3(0.44, 0.52, 0.66) * smoothstep(-0.10, 0.55, r.y) * (1.0 - smoothstep(0.62, 0.98, r.y));
	around += vec3(0.55, 0.64, 0.78) * pow(clamp(dot(r, normalize(vec3(-0.55, 0.78, 0.30))), 0.0, 1.0), 18.0) * 1.1;
	// Two long lights that run down the moulding.
	around += vec3(0.60, 0.70, 0.86) * pow(clamp(dot(n, normalize(eye + normalize(vec3(-0.80, 0.25, 0.55)))), 0.0, 1.0), 26.0) * 0.85;
	around += vec3(0.34, 0.42, 0.56) * pow(clamp(dot(n, normalize(eye + normalize(vec3(0.30, 0.10, 0.95)))), 0.0, 1.0), 60.0) * 0.70;
	// The side toward the morning.
	vec3 at_way = (to_pane * vec4(n, 0.0)).xyz;
	vec3 at = at_pane(world);
	float inner = 1.0 - smoothstep(0.0, 0.05, abs(at.x) - glass.x) * (1.0 - smoothstep(glass.y - 0.9, glass.y - 0.2, at.y));
	float warm = open * (clamp(at_way.z, 0.0, 1.0) * 0.9 + clamp(dot(r, sun_way), 0.0, 1.0) * 0.55 + inner * 0.10);
	// The flat blocks of the foot would shine more than the round bar between them.
	float foot = (1.0 - smoothstep(0.12, 0.17, at.y)) * fine;
	around = mix(around, vec3(0.20, 0.235, 0.295), foot * 0.30);
	around += morning_color * warm * mix(1.25, 0.8, foot);
	vec3 tarnish = mix(vec3(0.16, 0.15, 0.15), vec3(0.92, 0.93, 0.95), hollow);
	tarnish *= 0.93 + 0.10 * noise31(world * 11.0);
	// The water keeps less of it where the whole image is in the picture.
	ALBEDO = film(around * tarnish * (shine < 1.0 ? shine : mix(1.55, 1.0, fine)) * (CAMERA_POSITION_WORLD.y < -0.5 ? in_water : 1.0));
}
