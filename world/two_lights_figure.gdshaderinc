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
// How much of the morning is on her where a place says so itself (`stones/`); below
// zero the mirror's light says it.
uniform float lit = -1.0;
// Where a door takes her: what is past this plane (its way out, and how far) is gone.
uniform vec3 leaves = vec3(0.0, 0.0, -1000.0);

varying vec3 world;
varying vec3 way;
varying vec3 along;
varying vec3 across;
// 0 cloth, 1 knitted wool, 2 hair, 3 skin, 4 eyes, 5 leather and horn.
varying float cloth;

// Her eyelids: how far they are shut, and how far her gaze has moved her eyes,
// out to her left and up, in the measure of an eye.
instance uniform vec4 lids = vec4(0.0);
varying float left;

// Her skin where no shade of the open eye lies on it, above and below.
const vec3 LID = vec3(0.855, 0.631, 0.527);
const vec3 LID_LOW = vec3(0.855, 0.578, 0.485);
const vec3 LASH = vec3(0.034, 0.019, 0.017);
const vec3 PUPIL = vec3(0.016, 0.012, 0.012);
// An eye is this large, in millimetres.
const vec2 EYE_MM = vec2(6.87, 10.52);

// UV2 is the place of a point of her face from the middle of its eye, 1 at the
// rim. Her lids come down over it, meet in a soft bow, and the shade that the
// open eye lays on her skin goes. True where the eye is covered.
bool shut_eye(int kind, vec2 e, inout vec3 body) {
	if (lids.x <= 0.0 || abs(e.x) > 3.0 || abs(e.y) > 3.0) {
		return false;
	}
	if (kind == 3) {
		e -= vec2(lids.y * (left > 0.5 ? 1.0 : -1.0), lids.z);
	}
	float s = lids.x;
	// Round while it is open; its corners grow pointed as it shuts.
	float round_ = max(1.0 - e.x * e.x, 0.0);
	float rim = mix(sqrt(round_), round_, smoothstep(0.35, 0.85, s)) * 1.06;
	float bow = -0.44 + 0.19 * e.x * e.x;
	float upper = mix(rim, bow, s);
	float lower = mix(-rim, bow, smoothstep(0.25, 1.0, s));
	if (kind == 4) {
		// The lid lays a little shade on the eye.
		body *= 1.0 - 0.6 * s * smoothstep(0.7, 0.0, upper - e.y);
		// Its cut edge lies inside the edge that is drawn on her skin, which is smooth.
		return e.y > upper - 0.08 || e.y < lower + 0.10 * smoothstep(0.0, 0.25, s) || s > 0.90;
	}
	if (kind != 3) {
		return false;
	}
	float far = length(e);
	vec3 skin = mix(LID_LOW, LID, smoothstep(-1.2, 0.9, e.y));
	body = mix(body, skin, max(smoothstep(1.22, 1.08, far), smoothstep(1.95, 1.15, far) * smoothstep(0.0, 0.7, s)));
	// Between the lids the eye goes on, so that no skin shows beside it.
	float dot_ = 0.75 * fwidth(e.y) + 0.02;
	body = mix(body, PUPIL, smoothstep(-dot_, dot_, upper - e.y) * smoothstep(-dot_, dot_, e.y - lower) * smoothstep(1.0 + dot_, 1.0 - dot_, abs(e.x)) * (1.0 - smoothstep(0.90, 1.0, s)));
	// Her lashes: one stroke along the edge of the lid, thin at its ends.
	float slope = 0.38 * e.x * EYE_MM.y / EYE_MM.x;
	float off = abs(e.y - upper) * EYE_MM.y / sqrt(1.0 + slope * slope * s);
	float x = clamp(abs(e.x) / 1.28, 0.0, 1.0);
	float half_wide = 1.20 * pow(1.0 - x * x * x, 0.8) * smoothstep(0.0, 0.5, s);
	float soft = 0.30 + 0.5 * fwidth(e.y) * EYE_MM.y;
	float there = (1.0 - smoothstep(half_wide - soft, half_wide + soft, off)) * step(0.001, half_wide) * (abs(e.x) < 1.0 ? 1.0 : smoothstep(0.50, 0.85, s));
	body = mix(body, LASH, there * smoothstep(0.0, 0.3, half_wide) * 0.95);
	return false;
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	along = (MODEL_MATRIX * vec4(TANGENT, 0.0)).xyz;
	across = (MODEL_MATRIX * vec4(BINORMAL, 0.0)).xyz;
	cloth = COLOR.r * 8.0;
	left = COLOR.g;
}

void fragment() {
	vec3 at = at_pane(world);
	if (dot(world.xz, leaves.xy) < leaves.z) {
		discard;
	}
	if (reflection && in_morning(world, CAMERA_POSITION_WORLD, FRAGCOORD.xy) == 0) {
		discard;
	}
	int kind = int(cloth + 0.5);
#ifdef VEIL
	vec3 body = vec3(0.0);
#else
	// The shade in the folds is painted in already (`art_sources/her/build.py`).
	vec3 body = texture(colour, UV).rgb;
#endif
	if (shut_eye(kind, UV2, body)) {
		discard;
	}
#ifdef VEIL
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
#else
	vec2 bump = texture(relief, UV).rg * 2.0 - 1.0;
	vec3 n = normalize(normalize(way) + (normalize(along) * bump.x + normalize(across) * bump.y) * 1.15);
	vec3 eye = normalize(CAMERA_POSITION_WORLD - world);
	vec3 local = world - figure.xyz;
	// Less sky comes low on her.
	float open_sky = mix(0.76, 1.0, smoothstep(0.02, 0.45, local.y));
	float under = kind == 3 ? 0.92 : 1.0;
	float edge = pow(1.0 - clamp(dot(n, eye), 0.0, 1.0), 3.0);
	// She steps through the glass into the morning, and it takes her as she goes.
	float risen = reflection ? dawn : (front > 0.5 && beside(at) ? smoothstep(-0.10, 0.14, at.z) : 0.0);
	if (curtain && !reflection) {
		// She is in the light of the ground that she stands on.
		vec3 feet = vec3(figure.x, 0.0, figure.z);
		vec3 feet_at = at_pane(feet);
		risen = max(risen * smoothstep(-0.2, 0.6, behind_edge(feet_at, feet)), smoothstep(-0.2, 0.6, come_at(feet_at, feet)));
	}
	if (lit >= 0.0) {
		risen = lit;
	}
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
	// At the door its light closes over what of her is in it; the rest of her stays as it is.
	seen = mix(seen, vec3(1.18, 1.34, 1.38), smoothstep(0.17, 0.02, dot(world.xz, leaves.xy) - leaves.z));
	ALBEDO = film(seen);
#ifdef BEHIND
	// Not her soles in the snow, nor her image in the water, nor what is under it.
	if (world.y < -0.16 || CAMERA_POSITION_WORLD.y < 0.0) {
		discard;
	}
	ALPHA = 0.74 * smoothstep(0.02, 0.10, world.y - figure.y);
#endif
#ifdef THIN
	ALPHA = shown;
#endif
#endif
}
