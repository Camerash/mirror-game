shader_type spatial;
render_mode unshaded, shadows_disabled;
// Dark, still water under low mist. It mirrors the stones, and the light of the glass
// lies on it: before the glass on what it sees, and behind it where images can stand.
#include "res://stones/look.gdshaderinc"

uniform sampler2D reflection : source_color, filter_linear, repeat_disable;
uniform float ice_time = 0.0;
const vec4 ripple = vec4(0.7071, -0.7071, 0.7071, 0.7071);
uniform vec4 rings_made[4];
uniform vec3 deep_blue : source_color = vec3(0.078, 0.110, 0.172);
uniform vec3 far_mist : source_color = vec3(0.260, 0.330, 0.440);
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz;
	float t = ice_time;
	vec4 slow = texture(noises, p * vec2(0.060, 0.105) + vec2(t * 0.0030, t * 0.0050));
	vec4 quick = texture(noises, p.yx * vec2(0.27, 0.19) + vec2(-t * 0.010, t * 0.007));
	vec2 slope = (slow.xz - 0.5) * 0.8 + (quick.yw - 0.5) * 0.30;
	float crest = 0.0;
	for (int i = 0; i < 4; i++) {
		float age = t - rings_made[i].z;
		if (rings_made[i].w > 0.0 && age < 6.0) {
			vec2 to = p - rings_made[i].xy;
			float far = length(to);
			float one = sin((far - age * 0.55) * 26.0) * exp(-pow((far - age * 0.55) * 4.5, 2.0)) * exp(-age * 0.7) * rings_made[i].w;
			slope += to / max(far, 0.05) * one * 1.4;
			crest += one;
		}
	}
	float far = smoothstep(0.75, -0.05, SCREEN_UV.y);
	float bank = texture(noises, p * 0.034 + vec2(t * 0.0012, t * 0.0006)).x;
	float drift = texture(noises, p * vec2(0.055, 0.075) + vec2(-t * 0.0022, 0.4)).y;
	vec3 dusk = mix(deep_blue, far_mist, max(far * 0.42 + (bank - 0.45) * 0.18, -0.02));
	dusk += far_mist * (slope.x + slope.y) * 0.075;
	vec2 run = vec2(dot(p, ripple.xy), dot(p, ripple.zw));
	run.y += (texture(noises, run * vec2(0.075, 0.05) + 0.2).w - 0.5) * 1.5 + (slow.x - 0.5) * 1.2;
	float swell = texture(noises, vec2(run.x * 0.060 + t * 0.0016, run.y * 0.26 - t * 0.0060)).x;
	float small_ = texture(noises, vec2(run.x * 0.22 - t * 0.0030, run.y * 0.80 + t * 0.0100)).z;
	float fine = texture(noises, vec2(run.x * 0.55 - t * 0.0050, run.y * 2.1 + t * 0.0160)).x;
	float ripples = (swell - 0.5) * 1.0 + (small_ - 0.5) * 0.45 + (fine - 0.5) * 0.42;
	dusk *= 1.0 + ripples * 0.66 * (1.0 - 0.35 * far);
	dusk += far_mist * crest * 0.28;

	// The sky does not reach the water close under a stone.
	vec3 at = at_pane(world);
	vec2 bent = ripples * vec2(0.22, 0.22);
	float under = stone_near(p + bent);
	float beyond = in_strip(at, 1.0, 0.03);
	under = max(under, stone_near(behind_glass(world).xz + bent) * beyond);
	under = smoothstep(0.05, 0.95, under);
	dusk *= mix(vec3(1.0), vec3(0.42, 0.44, 0.50), under);

	vec2 uv = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y);
	vec2 bend = slope * vec2(0.005, 0.012) + vec2(0.0, ripples * 0.014);
	vec4 image = vec4(0.0);
	float grain = hash31(vec3(FRAGCOORD.xy, 5.0)) - 0.5;
	for (int i = -3; i <= 3; i++) {
		image += texture(reflection, uv + bend * (1.0 + float(i) * 0.25) + vec2(float(i & 1) * 0.0020 - 0.0010, (float(i) + grain) * 0.0036)) * (0.25 - 0.045 * abs(float(i)));
	}
	image /= 1.21;
	vec3 seen = mix(dusk, image.rgb * mix(vec3(0.22, 0.24, 0.28), vec3(0.30, 0.235, 0.17), smoothstep(0.02, 0.25, image.r - image.b)) + dusk * 0.25, clamp(image.a, 0.0, 1.0) * 0.88);

	// The light of the glass: strong at its foot, and gone where it stops seeing.
	// While the mirror moves it is whole up to its edges, so that the hand sees what it holds.
	// It has no corners: it is light, not a mat.
	const float ROUND = 0.62;
	vec2 over = vec2(abs(at.x) - (1.12 - ROUND), abs(at.z) - (deep + 0.10 - ROUND)) + (quick.xz - 0.5) * 0.30;
	float well = ROUND - length(max(over, vec2(0.0))) - min(max(over.x, over.y), 0.0);
	float side = smoothstep(0.0, mix(0.55, 0.38, held), well) * (at.z < 0.0 ? 1.0 : mix(0.35, 0.7, held));
	float along = abs(at.z) / deep;
	// Quiet water: the light lies on it evenly, the same from every side.
	float sheen = 0.86 + 0.46 * (slow.y - 0.5) + 0.55 * (quick.x - 0.5);
	float pool = mix(0.36, 1.0, held) * side * (0.120 * exp(-along * 2.4) + 0.016 + 0.052 * held);
	seen += morning_color * vec3(1.0, 0.84, 0.62) * sheen * pool * (1.0 - 0.72 * under) * (1.0 - 0.6 * image.a);

	float veil = smoothstep(0.50, 0.95, drift) * 0.16 + far * 0.10;
	seen = mix(seen, far_mist, veil * (1.0 - 0.6 * under) * 0.8);
	float light = wave_at(world);
	seen += morning_color * light * 0.10 * (0.4 + smoothstep(-0.05, 0.4, ripples));
	seen += (hash31(vec3(FRAGCOORD.xy, 1.0)) - 0.5) * 0.004;
	ALBEDO = film(seen);
}
