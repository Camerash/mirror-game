shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// What is in the door: mist with the light of another place in it. It is pale, as nothing
// else here is, so it is neither the dusk nor the morning of the mirror.
stencil_mode write, 1;
#include "res://stones/look.gdshaderinc"
#include "res://stones/door.gdshaderinc"

varying vec3 here;
varying vec3 world;

void vertex() {
	here = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = vec2(here.x, here.y);
	float t = door_time;
	// It is deep: veils of mist that hang one behind the other and slide with the eye.
	vec2 slides = (inverse(mat3(MODEL_MATRIX)) * (world - CAMERA_POSITION_WORLD)).xy;
	slides = slides / max(length(world - CAMERA_POSITION_WORLD), 0.1);
	float veils = 0.0;
	for (int i = 0; i < 3; i++) {
		float far = 0.35 + 0.55 * float(i);
		vec2 q = at + slides * far;
		veils += texture(noises, q * vec2(0.34, 0.11) + vec2(t * 0.0045 * (i == 1 ? -1.0 : 1.0), -t * 0.006) + float(i) * 0.37).x;
	}
	veils = smoothstep(0.34, 0.66, veils / 3.0);
	float in_ = clamp(-from_door(at) / DOOR_WIDE, 0.0, 1.0);
	// Brightest low and far in, as a way that goes on; by the stone and high up it is dim.
	float much = smoothstep(0.0, 0.9, in_) * 0.26 + 0.44 * smoothstep(1.30, 0.05, here.y) * (0.5 + 0.5 * smoothstep(0.0, 0.6, in_)) + 0.44 * (veils - 0.5);
	vec3 seen = mix(vec3(0.085, 0.140, 0.225), vec3(0.330, 0.470, 0.610), smoothstep(0.0, 0.42, much));
	seen = mix(seen, vec3(0.800, 0.905, 0.930), smoothstep(0.34, 0.92, much + 0.30 * woken));
	// In the lake only a breath of it is left: it must not look like a beam there.
	float there = CAMERA_POSITION_WORLD.y < 0.0 ? 0.42 * smoothstep(1.5, 0.0, here.y) : 1.0;
	ALBEDO = there * (seen * (0.97 + 0.03 * sin(t * 0.9)) + DOOR_PALE * 0.50 * woken * (0.35 + 0.65 * smoothstep(0.0, 0.6, in_)));
}
