shader_type spatial;
render_mode unshaded, shadows_disabled;
// Dark, still water under low mist. It mirrors the place, and where the
// mirror's morning lies over it, it holds that light.
#include "res://world/two_lights.gdshaderinc"

uniform sampler2D reflection : source_color, filter_linear, repeat_disable;
uniform float ice_time = 0.0;
// The way the ripples run, and the way they follow each other.
const vec4 ripple = vec4(0.7071, -0.7071, 0.7071, 0.7071);
uniform vec4 rings_made[4];
uniform vec3 deep : source_color = vec3(0.105, 0.145, 0.215);
uniform vec3 far_mist : source_color = vec3(0.260, 0.330, 0.440);
uniform vec3 sun_way = vec3(0.7, 0.4, -0.55);

// The ground that the place covers, from above: its middle and its half size (x, z).
// It keeps the sky from the water, so the water under it is dark.
uniform vec4 stands[8];
uniform int parts = 0;
varying vec3 world;
// The same point as the mirror sees it.
varying vec3 other;

// Its image: whole under it, and an edge that the ripples break.
float darkness(vec2 at, float ripples) {
	float out_of = 99.0;
	for (int i = 0; i < parts; i++) {
		out_of = min(out_of, length(max(abs(at - stands[i].xy) - stands[i].zw, vec2(0.0))));
	}
	out_of += ripples * 0.85;
	return 0.72 * (1.0 - smoothstep(0.42, 0.62, out_of)) + 0.28 * exp(-max(out_of, 0.0) * max(out_of, 0.0) * 0.55);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 at = to_pane * vec4(world, 1.0);
	other = (inverse(to_pane) * vec4(at.xy, -at.z, 1.0)).xyz;
}

void fragment() {
	if (in_glass && through_glass(world, CAMERA_POSITION_WORLD) > 0.0) {
		discard;
	}
	vec2 p = world.xz;
	float t = ice_time;
	// Long, slow ripples: a slope, not a texture.
	vec4 slow = texture(noises, p * vec2(0.060, 0.105) + vec2(t * 0.0030, t * 0.0050));
	vec4 quick = texture(noises, p.yx * vec2(0.27, 0.19) + vec2(-t * 0.010, t * 0.007));
	vec2 slope = (slow.xz - 0.5) * 0.8 + (quick.yw - 0.5) * 0.30;
	for (int i = 0; i < 4; i++) {
		float age = t - rings_made[i].z;
		if (rings_made[i].w > 0.0 && age < 6.0) {
			vec2 to = p - rings_made[i].xy;
			float far = length(to);
			slope += to / max(far, 0.05) * sin((far - age * 0.55) * 26.0) * exp(-pow((far - age * 0.55) * 4.5, 2.0)) * exp(-age * 0.7) * rings_made[i].w * 1.4;
		}
	}
	// The top of the frame is far water; the mist lies thicker there.
	float far = smoothstep(0.75, -0.05, SCREEN_UV.y);
	float bank = texture(noises, p * 0.034 + vec2(t * 0.0012, t * 0.0006)).x;
	float drift = texture(noises, p * vec2(0.055, 0.075) + vec2(-t * 0.0022, 0.4)).y;
	vec3 dusk = mix(deep, far_mist, far * 0.62 + (bank - 0.45) * 0.42);
	dusk += far_mist * (slope.x + slope.y) * 0.075;
	// A few long, slow ripples lie across the picture.
	vec2 run = vec2(dot(p, ripple.xy), dot(p, ripple.zw));
	// They are long, but no ruler drew them.
	run.y += (texture(noises, run * vec2(0.075, 0.05) + 0.2).w - 0.5) * 1.5 + (slow.x - 0.5) * 1.2;
	float swell = texture(noises, vec2(run.x * 0.060 + t * 0.0016, run.y * 0.26 - t * 0.0060)).x;
	float small_ = texture(noises, vec2(run.x * 0.22 - t * 0.0030, run.y * 0.80 + t * 0.0100)).z;
	float ripples = (swell - 0.5) * 1.0 + (small_ - 0.5) * 0.45;
	dusk *= 1.0 + ripples * 0.42 * (1.0 - 0.45 * far);

	vec3 at = at_pane(world);
	float under = darkness(p, ripples);
	if (turns) {
		// The end has no image: there it is the shade of the place itself.
		float before = past(plane_was, world) > 0.0 ? darkness(mirrored(plane_was, world).xz, ripples) : under;
		float after = past(plane_comes, world) > 0.0 && light_from.w <= 0.0 ? darkness(mirrored(plane_comes, world).xz, ripples) : under;
		under = mix(before, after, smoothstep(0.0, 1.2, come_at(at, world)));
	} else if (at.z > 0.0) {
		// What stands there without the mirror is not there now, nor its shade.
		under = mix(under, darkness(other.xz, ripples), smoothstep(0.0, 1.2, front - at.z));
	}
	dusk *= mix(vec3(1.0), vec3(0.40, 0.42, 0.48), under);

	vec2 uv = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y);
	vec2 bend = slope * vec2(0.010, 0.026) + vec2(0.0, ripples * 0.030);
	vec4 image = vec4(0.0);
	// The image spreads up and down, as it does on water that moves a little.
	float grain = hash31(vec3(FRAGCOORD.xy, 5.0)) - 0.5;
	for (int i = -3; i <= 3; i++) {
		image += texture(reflection, uv + bend * (1.0 + float(i) * 0.25) + vec2(float(i & 1) * 0.0020 - 0.0010, (float(i) + grain * 0.5) * 0.0050)) * (0.25 - 0.045 * abs(float(i)));
	}
	image /= 1.21;
	float cover = clamp(image.a, 0.0, 1.0);
	// What stands over the water is dark in it.
	vec3 seen = mix(dusk, image.rgb * vec3(0.20, 0.23, 0.28) + dusk * 0.20, cover * 0.88);

	// The morning over the water: a pool with no hard edge.
	float along = smoothstep(-0.25, 0.9, at.z) * (1.0 - smoothstep(max(front - 1.3, 0.0), front + 0.5, at.z));
	float across = 1.0 - smoothstep(pane_reach.x * 0.45, pane_reach.x + 0.9, abs(at.x));
	float pool = open * smoothstep(0.2, 1.5, front) * along * across;
	// Whole in the glass, faint around it.
	pool *= through_glass(world, CAMERA_POSITION_WORLD) > 0.0 ? 1.0 : 0.45;
	if (light_from.w > 0.0) {
		pool = max(pool, 0.6 * smoothstep(0.0, 1.5, come_at(at, world)));
	}
	// Low sun on dark water: a sheen in the ripples and on the mist, not paint.
	// The light lies on the ripples; between them the water stays dark and blue.
	float sheen = 0.05 + 0.75 * smoothstep(0.02, 0.42, ripples) + 0.10 * smoothstep(0.42, 0.75, bank);
	seen += morning_color * vec3(1.0, 0.92, 0.84) * sheen * pool * 0.15 * (1.0 - 0.75 * under);

	// Mist over everything, in banks.
	float veil = smoothstep(0.50, 0.95, drift) * 0.42 + far * 0.16;
	seen = mix(seen, mix(far_mist, morning_color * vec3(0.60, 0.52, 0.54), pool * 0.6), veil * (1.0 - 0.6 * under));
	seen += (hash31(vec3(FRAGCOORD.xy, 1.0)) - 0.5) * 0.004;
	ALBEDO = film(seen);
}
