shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// What the glass shows where no thing is reflected: the sky and the water of
// the other side, along the reflected way of the eye. It lies behind all that is
// reflected. When the mirror stands it lies on the water, and clears.
#include "res://world/two_lights.gdshaderinc"

uniform float water = -1.7;
uniform vec3 facing = vec3(0.0, 0.0, 1.0);
uniform float cover = 1.0;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 ray = normalize(world - CAMERA_POSITION_WORLD);
	vec3 r = reflect(ray, normalize(facing));
	float up = clamp(r.y, -1.0, 1.0);
	vec3 dusk_sky = mix(vec3(0.260, 0.330, 0.440), vec3(0.150, 0.200, 0.300), smoothstep(0.0, 0.8, up));
	vec3 sun_sky = mix(vec3(0.94, 0.60, 0.36), vec3(0.40, 0.40, 0.50), smoothstep(0.0, 0.85, up));
	// Dark water, with the warm mist on it far away.
	float far = exp(min(up, 0.0) * 5.0);
	vec3 dusk_water = mix(vec3(0.105, 0.145, 0.215), vec3(0.200, 0.255, 0.345), far);
	vec3 sun_water = mix(vec3(0.225, 0.200, 0.205), vec3(0.80, 0.54, 0.36), far);
	float above = smoothstep(-0.03, 0.03, up);
	vec3 seen = mix(mix(dusk_water, sun_water, dawn), mix(dusk_sky, sun_sky, dawn), above);
	ALBEDO = film(seen);
	ALPHA = cover;
	if (in_glass) {
		DEPTH = 0.0000001;
	} else {
		vec4 on = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world + ray * ((water + 0.02 - world.y) / ray.y), 1.0);
		DEPTH = on.z / on.w;
	}
}
