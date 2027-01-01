// One sheet of pond ice. Before it, it is clear, with the morning in it; its back is
// white with frost and lets only a glow through. PASS_ says which of its layers this is.
#include "res://stones/look.gdshaderinc"

uniform sampler2D frost : filter_linear_mipmap_anisotropic, repeat_disable;
// READS: it looks at the finished picture behind it (the stage's own view). The lake's view of it
// does not need that, and a view where nothing does is drawn in one part.
#ifdef READS
uniform sampler2D through : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depths : hint_depth_texture, repeat_disable, filter_nearest;
#endif
uniform float clear = 0.0;
// Where on the ice she, the ring and a tree are seen (x, y), and 1 while they are behind it:
// there it is clearer.
uniform vec3 her_on = vec3(0.0);
uniform vec3 ring_on = vec3(0.0);
uniform vec3 tree_on = vec3(0.0);
uniform vec4 passes = vec4(0.0);
uniform float haze = 1.0;
uniform float ice_time = 0.0;
varying vec3 world;
varying vec3 way;
varying vec3 own;
varying vec3 on;
varying float rim;
#ifndef INNER
#include "res://stones/lake.gdshaderinc"
const float WATER_ = -0.24;
// What the glass shows: the same water in the morning, and no land in it but that which comes out
// of it. That stands behind the glass itself, so its end is where the mirror's end is.
vec3 picture(vec3 from, vec3 on_, float t) {
	vec3 to = normalize(on_ - from);
	vec3 spot = from + to * ((-0.17 - from.y) / to.y);
	vec3 at = at_pane(spot);
	vec2 p = behind_glass(spot).xz;
	float shore = image_from(from_land(p), from_land(spot.xz), at);
	Water here_ = water_at(spot, at, true);
	// Far out on the open lake are none.
	here_.left *= smoothstep(2.6, 1.5, here_.shore);
	vec4 one = lines_at(spot, here_, t, 1.0);
	float near = exp(-max(shore, 0.0) * 0.8);
	float gleam = pow(smoothstep(0.40, 0.80, textureLod(noises, p * 0.15 + vec2(t * 0.022, t * 0.014), 0.0).x), 1.6);
	float clouds = textureLod(noises, p * vec2(0.07, 0.12) + vec2(t * 0.0016, 0.31), 0.0).x * 0.7 + textureLod(noises, p * vec2(0.15, 0.25) + 0.2, 0.0).z * 0.3;
	float warm = clamp(0.50 + 0.40 * near + (clouds - 0.5) * 1.35, 0.0, 1.1);
	vec3 seen = mix(vec3(0.300, 0.220, 0.370), vec3(0.930, 0.540, 0.415), smoothstep(0.20, 0.80, warm));
	seen = mix(seen, vec3(1.060, 0.760, 0.540), smoothstep(0.78, 1.10, warm)) * (0.86 + 0.15 * one.z);
	seen += vec3(1.0, 0.82, 0.60) * one.x * (0.34 + 0.70 * gleam) * mix(0.45, 0.9, one.w);
	// The farther in, the more light is in the air, up to a low sun.
	float mist = smoothstep(0.4, 4.2, at.z);
	vec2 low = vec2(at.x * 0.55 + 0.25, (on_.y - 1.85) * 0.9);
	vec3 air = mix(vec3(0.700, 0.420, 0.420), vec3(1.260, 0.960, 0.640), exp(-dot(low, low) * 1.0));
	seen = mix(seen, air, mist * 0.66);
	return seen;
}
#endif

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	on = VERTEX;
	own = NORMAL;
	rim = COLOR.r * 0.5;
}

void fragment() {
	float open_ = her_on.z * (1.0 - smoothstep(0.42, 1.0, length((on.xy - her_on.xy) / vec2(0.72, 1.10))));
	bool front_ = at_pane(CAMERA_POSITION_WORLD).z < 0.0;
#ifndef GOLD
	if (front_) {
		// The picture is whole round her; only she herself stands in it.
		open_ = 0.0;
	}
#endif
	if (!front_) {
	open_ = max(open_, 0.85 * ring_on.z * (1.0 - smoothstep(0.55, 1.0, length((on.xy - ring_on.xy) / vec2(0.62, 0.42)))));
	open_ = max(open_, 0.88 * tree_on.z * (1.0 - smoothstep(0.50, 1.0, length((on.xy - tree_on.xy) / vec2(0.62, 0.90)))));
	}
	vec3 eye = normalize(CAMERA_POSITION_WORLD - world);
	vec3 n = normalize(way);
	float high = on.y / 2.80;
	// Its faces are flat but for the slow waves of the melting.
	float face = smoothstep(0.62, 0.96, abs(normalize(own).z));
	vec2 uv = vec2(on.x / 1.97 + 0.5, 1.0 - clamp((on.y + 0.27) / 3.09, 0.0, 1.0));
	vec2 rime = texture(frost, front_ ? uv : vec2(1.0 - uv.x, uv.y)).rg;
	float crack = texture(frost, uv).b;
	float waves = texture(noises, on.xy * vec2(0.42, 0.20)).x;
	float streak = texture(noises, vec2(on.x * 0.55 + on.z * 0.9, on.y * 0.27)).z;
	vec2 to = (on.xy - vec2(0.04, 1.62)) / vec2(0.92, 1.15);
	float sun = exp(-dot(to, to) * 0.62) * (0.90 + 0.5 * (waves - 0.5));
	vec3 half_way = normalize(normalize(vec3(-0.35, 0.80, 0.30)) + eye);
	float shine = pow(max(dot(n, half_way), 0.0), 34.0);
	float turned = pow(1.0 - clamp(abs(dot(n, eye)), 0.0, 1.0), 2.0);
#ifdef INNER
	// The far edges, seen through the ice.
	vec3 seen = mix(vec3(0.16, 0.22, 0.34), vec3(0.62, 0.74, 0.92), streak * 0.8);
	seen = mix(vec3(0.060, 0.090, 0.160), seen, smoothstep(0.35, 0.75, streak) * 0.8 + 0.2 * smoothstep(0.075, 0.108, abs(on.z)));
	seen = mix(seen, vec3(0.95, 0.66, 0.40), front_ ? 0.16 : 0.06);
	ALBEDO = film(seen);
	ALPHA = (1.0 - face) * (front_ ? 0.50 : 0.10);
#else
	// The cut sides: thick, and full of light.
	float bank = smoothstep(0.072, 0.108, abs(on.z));
	float inside = 0.8 * smoothstep(0.42, 0.86, streak);
	vec3 side = mix(vec3(0.070, 0.105, 0.185), vec3(0.66, 0.79, 1.00), clamp(bank * (0.35 + 0.75 * smoothstep(0.35, 0.70, streak)) + turned * 0.12 + 0.55 * inside, 0.0, 1.0));
	side += vec3(0.75, 0.90, 1.10) * shine * 0.9;
	side += morning_color * vec3(1.0, 0.78, 0.52) * (0.02 + 0.10 * sun + 0.16 * exp(-on.y * 1.6)) * (0.25 + bank + inside);
	float side_alpha = mix(0.55, 0.92, max(max(bank, turned), inside)) * (1.0 - 0.45 * open_);
	vec3 seen;
	float much;
	if (front_) {
		seen = mix(vec3(0.200, 0.215, 0.300), vec3(0.900, 0.520, 0.255), smoothstep(0.10, 1.15, sun));
		seen *= 1.0 + 0.25 * held;
		// Its front is polished: nothing of it stands before the picture but its rim.
		much = 0.0;
		// Looking in at a slant, one sees the far sides from inside.
		vec3 into = (inverse(MODEL_MATRIX) * vec4(-eye, 0.0)).xyz;
		float past = abs(on.x + into.x / max(abs(into.z), 0.05) * 0.23) - 0.945;
		float wall = smoothstep(0.0, 0.02, past);
		vec3 lines = mix(vec3(0.075, 0.110, 0.190), vec3(0.74, 0.86, 1.05), 0.85 * inside + 0.75 * exp(-pow((past - 0.02) * 60.0, 2.0)));
		lines += morning_color * vec3(1.0, 0.72, 0.42) * 0.34 * sun * streak;
		seen = mix(seen, lines, wall * 0.85);
		much = mix(much, 0.55 + 0.35 * inside, wall);
		// Light gathers along the edge inside.
		float edge = max(exp(-pow((rim - 0.036) * 62.0, 2.0)) * (0.60 + 0.6 * streak), 0.55 * exp(-pow((rim - 0.098) * 90.0, 2.0)) * inside);
		float dim = exp(-pow((rim - 0.075) * 26.0, 2.0));
		seen = mix(seen, vec3(0.085, 0.120, 0.200), dim * 0.55);
		much = max(much, dim * 0.34);
		seen = mix(seen, vec3(0.80, 0.89, 1.05), edge * 0.75);
		much = max(much, edge * 0.62);
		// Frost lies along the rim, thinner the farther in.
		float frosty = smoothstep(0.10, 0.95, rime.r) * 0.70 * exp(-rim * 9.0);
		// Small bubbles of air, frozen in as they rose.
		for (int i = 0; i < 2; i++) {
			vec2 grid = on.xy * (i == 0 ? vec2(6.0, 5.0) : vec2(12.0, 10.0)) + float(i) * 7.3;
			vec2 home = floor(grid);
			vec4 luck = fract(sin(vec4(dot(home, vec2(12.99, 78.23)), dot(home, vec2(39.35, 11.14)), dot(home, vec2(73.16, 52.24)), dot(home, vec2(9.15, 27.61)))) * 43758.5);
			vec2 off = (grid - home - 0.25 - 0.5 * luck.xy) / vec2(1.0, 0.83);
			float size = mix(0.05, 0.16, luck.z * luck.z);
			float gone = length(off) / size;
			float there = 0.55 * step(luck.w, 0.10) * smoothstep(1.15, 0.90, gone) * smoothstep(0.10, 0.24, rim);
			vec3 air = mix(vec3(0.55, 0.62, 0.78), vec3(1.10, 0.86, 0.62), clamp(sun, 0.0, 1.0));
			float light_ = smoothstep(0.55, 1.0, gone) * 0.55 + smoothstep(0.55, 0.15, length(off / size + vec2(0.35, -0.40))) * 1.2;
			seen = mix(seen, air * (0.45 + 1.1 * light_), there * 0.85);
			much = max(much, there * (0.25 + 0.70 * clamp(light_, 0.0, 1.0)));
		}
		vec3 white = mix(vec3(0.46, 0.57, 0.78), vec3(1.10, 0.84, 0.60), clamp(sun * 0.9 + 0.12, 0.0, 1.0));
		seen = mix(seen, white, frosty);
		much = max(much, frosty * 0.95);
		seen = mix(seen, mix(vec3(0.78, 0.88, 1.06), vec3(1.20, 0.95, 0.70), clamp(sun, 0.0, 1.0)), crack * 0.85);
		much = max(much, crack * 0.40);
		// The light of the evening lies on it in two slanting bands. They slide over it as it moves.
		float slides = on.x * 0.80 - on.y * 0.52 + 2.2 * dot(eye, normalize((from_pane * vec4(1.0, 0.0, 0.0, 0.0)).xyz)) + 0.16 * dot(MODEL_MATRIX[3].xyz, vec3(1.0, 0.0, 1.0));
		float band = fract(slides * 0.27 + 0.1);
		float sheen = smoothstep(0.08, 0.22, band) * smoothstep(0.36, 0.33, band) + 0.6 * smoothstep(0.42, 0.44, band) * smoothstep(0.50, 0.47, band);
		sheen *= 0.24 * smoothstep(0.03, 0.14, rim) * (0.5 + 0.5 * high);
		seen = mix(seen, vec3(0.95, 0.97, 1.05), sheen / max(sheen + much, 0.001));
		much = clamp(much + sheen, 0.0, 1.0);
		seen += vec3(0.8, 0.95, 1.1) * shine * 0.35;
	} else {
		float grown = rime.g;
		seen = mix(vec3(0.110, 0.165, 0.285), vec3(0.430, 0.550, 0.770), smoothstep(0.15, 0.95, grown) * 0.85 + 0.12 * high);
		seen *= 0.86 + 0.30 * (waves - 0.5);
		seen += morning_color * vec3(1.0, 0.70, 0.45) * 0.085 * sun;
		seen = mix(seen, vec3(0.55, 0.66, 0.84), exp(-rim * 13.0) * 0.45);
		seen += vec3(0.7, 0.85, 1.05) * shine * 0.20;
		much = 0.965 - 0.10 * exp(-rim * 9.0);
		much *= 1.0 - 0.72 * clear * (1.0 - smoothstep(0.55, 1.0, length((on.xy - her_on.xy) / vec2(0.52, 0.92))));
	}
	seen = mix(side, seen, face);
	much = mix(side_alpha, much, face);
	float run = exp(-pow((length(on.xy - passes.xy) - passes.z) * 9.0, 2.0)) * passes.w;
	seen += morning_color * vec3(1.0, 0.86, 0.66) * run * 0.8;
	// Its foot is wet.
	seen *= mix(0.45, 1.0, smoothstep(-0.24, -0.02, world.y));
	seen = film(seen);
	much = clamp(max(much, run * 0.75), 0.0, 1.0);
	ALBEDO = seen;
	ALPHA = much;
#ifdef READS
	if (CAMERA_POSITION_WORLD.y > 0.0) {
		// What is behind the ice is softer and more bent the farther behind it is.
		vec4 there_ = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, textureLod(depths, SCREEN_UV, 0.0).r, 1.0);
		float gap = clamp(VERTEX.z - there_.z / there_.w, 0.0, 6.0);
		float soft = mix(smoothstep(0.35, 2.2, gap) * (1.0 - open_) * (front_ ? 0.10 : 1.0), 1.0 - 0.8 * open_, 1.0 - face);
		vec2 lens = vec2(sin(on.y * 4.1 + on.x * 1.7), sin(on.x * 3.3 - on.y * 2.3 + 1.0)) * 0.0022 * soft;
		// Not where she is: at the edge she would be there twice.
		lens.x += (1.0 - face) * 0.02 * sign(own.x) * (1.0 - smoothstep(0.0, 0.5, open_));
		float wide = 0.0014 * soft;
		float lod = max(log2(VIEWPORT_SIZE.y * wide * 0.42), 0.0);
		vec3 back = vec3(0.0);
		float all = 0.0;
		for (int i = 0; i < 16; i++) {
			float turn = float(i) * 2.399;
			float far_ = sqrt((float(i) + 0.5) / 16.0);
			vec2 off = vec2(cos(turn), sin(turn)) * far_ * wide * 1.5 * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0);
			float w = exp(-far_ * far_ * 1.6);
			back += textureLod(through, SCREEN_UV + lens + off, lod).rgb * w;
			all += w;
		}
		vec3 behind_ = back / all * mix(vec3(1.0), vec3(1.10, 1.0, 0.90), soft * face);
		if (front_) {
			// What has come out of it stands in it as it is, and so does she, with the snow at her
			// feet. Nothing else that is real is seen in it.
#ifndef GOLD
			vec3 stands = (INV_VIEW_MATRIX * vec4(there_.xyz / there_.w, 1.0)).xyz;
			float feet = smoothstep(0.62, 0.30, distance(stands.xz, figure.xz) + 0.10 * (waves - 0.5)) * smoothstep(0.06, 0.02, from_land(stands.xz)) * smoothstep(WATER_ + 0.02, WATER_ + 0.10, stands.y) * smoothstep(0.55, 0.30, stands.y);
			vec3 warmer = behind_ * vec3(1.55, 1.22, 1.08) + vec3(0.10, 0.06, 0.05);
			behind_ = mix(behind_, mix(film(picture(CAMERA_POSITION_WORLD, world, ice_time)), warmer, feet), face);
#endif
		}
		ALBEDO = mix(behind_, seen, much);
		ALPHA = 1.0;
	}
#else
#ifndef GOLD
	if (front_ && CAMERA_POSITION_WORLD.y > 0.0) {
		// The same without a look at the finished picture: that makes a phone draw everything in two
		// parts. All is laid over what is there, and the land itself warms the snow at her feet
		// (`set.gdshaderinc`). Only what is seen through the cut sides is not bent and not soft.
		vec3 to_ = world - CAMERA_POSITION_WORLD;
		vec2 stands = world.xz + to_.xz / to_.y * (figure.y - world.y);
		float feet = smoothstep(0.62, 0.30, distance(stands, figure.xz) + 0.10 * (waves - 0.5)) * smoothstep(-0.02, -0.10, from_land(stands));
		float shows = face * (1.0 - feet);
		ALPHA = 1.0 - (1.0 - much) * (1.0 - shows);
		ALBEDO = (seen * much + film(picture(CAMERA_POSITION_WORLD, world, ice_time)) * (1.0 - much) * shows) / max(ALPHA, 0.0001);
	}
#endif
#endif
#endif
}
