shader_type spatial;
render_mode unshaded, shadows_disabled;
// It changes nothing in the stencil. But things with a stencil are drawn after all others, and the
// water should come after the land: then what the land covers is never worked out.
stencil_mode write, 0;
// Dark, still water under low mist. It mirrors the stones, and the light of the glass
// lies on it: before the glass on what it sees, and behind it where images can stand.
#include "res://stones/look.gdshaderinc"

uniform sampler2D reflection : source_color, filter_linear, repeat_disable;
#include "res://stones/lake.gdshaderinc"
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
	vec3 at = at_pane(world);
	// What falls into the water before the glass makes its rings in the image, too.
	vec2 twin_ = behind_glass(world).xz;
	float shows_ = smoothstep(0.0, 0.02, at.z) * smoothstep(1.15, 0.85, abs(at.x));
	for (int i = 0; i < 8; i++) {
		vec4 ring_ = rings_made[i & 3];
		float age = t - ring_.z;
		float much_ = i < 4 ? ring_.w : ring_.w * shows_;
		if (much_ > 0.0 && age < 6.0) {
			vec2 to = (i < 4 ? p : twin_) - ring_.xy;
			float far = length(to);
			float one = sin((far - age * 0.55) * 26.0) * exp(-pow((far - age * 0.55) * 4.5, 2.0)) * exp(-age * 0.7) * much_;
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
	vec2 bent = ripples * vec2(0.22, 0.22);
	float under = stone_near(p + bent);
	float beyond = in_strip(at, 1.0, 0.03);
	if (beyond > 0.0) {
		under = max(under, stone_near(twin_ + bent) * beyond * (1.0 - sunk_near(twin_)));
	}
	under = smoothstep(0.05, 0.95, under);
	dusk *= mix(vec3(1.0), vec3(0.42, 0.44, 0.50), under);

	vec2 uv = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y);
	vec2 bend = slope * vec2(0.005, 0.012) + vec2(0.0, ripples * 0.014);
	vec4 image = vec4(0.0);
	// Each place between two looks has the same small share of them, so no grain is needed.
	for (int i = -5; i <= 5; i++) {
		float k = float(i) * 0.6;
		image += texture(reflection, uv + bend * (1.0 + k * 0.25) + vec2(float(i & 1) * 0.0020 - 0.0010, k * 0.0036)) * (0.25 - 0.045 * abs(k));
	}
	image /= 1.94;
	vec3 takes_ = mix(vec3(0.22, 0.24, 0.28), vec3(0.30, 0.235, 0.17), smoothstep(0.02, 0.25, image.r - image.b));
	vec2 cut_ = beyond_cut(at);
	image.a *= 1.0 - 0.75 * cut_.x * smoothstep(-0.10, 0.0, cut_.y) * smoothstep(0.50, 0.05, cut_.y);
	vec3 seen = mix(dusk, image.rgb * takes_ + dusk * 0.25, clamp(image.a, 0.0, 1.0) * 0.88);

	seen = lake(seen, at, world, cut_, image.a * smoothstep(0.02, 0.25, image.r - image.b), t, far_mist);

	float veil = smoothstep(0.50, 0.95, drift) * 0.16 + far * 0.10;
	seen = mix(seen, far_mist, veil * (1.0 - 0.6 * under) * 0.8);
	seen += (hash31(vec3(FRAGCOORD.xy, 1.0)) - 0.5) * 0.004;
	ALBEDO = film(seen);
}
