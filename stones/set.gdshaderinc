// The land (LAND), a fir, or their image (`mirrored`). A real one has the light of the dusk; an
// image has the morning, and it is only there where the mirror sees the real one.
#include "res://stones/look.gdshaderinc"

uniform sampler2D light : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
// The same with the sun from the other side: for an image that is turned over along x.
uniform sampler2D light_x : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float over_x = 0.0;
uniform float scale = 1.0;
uniform float water = -0.17;
uniform vec3 mist : source_color = vec3(0.2, 0.26, 0.36);
uniform vec3 dusk_way = vec3(-0.20, 0.76, -0.62);
uniform vec3 sun_way = vec3(0.92, 0.50, -0.10);
// A tap: its place and how strong it still is.
uniform vec4 tap = vec4(0.0);
// Her steps in the snow from above (`SnowPrints`), and the ground it shows.
uniform sampler2D prints : filter_linear, repeat_disable;
uniform vec4 prints_at = vec4(0.0, 0.0, 1.0, 1.0);
// How far a fir leans at its top (x, z), and how much more room its branches need.
instance uniform vec2 sway = vec2(0.0);
instance uniform float wide = 0.0;
#include "res://stones/door.gdshaderinc"
#ifdef DOOR
// Where its lines are cut, seen on its face (`door_lines.png`).
uniform sampler2D cut_lines : filter_linear_mipmap, repeat_disable;
#endif
#ifdef LAND
// The door that stands on this land: its place (x, z) and the way it looks.
uniform vec4 door_at = vec4(0.0);
// The glass is laid over what is there (`StonePlace.ice_blends`).
uniform bool blends = false;
#endif

varying vec3 world;
varying vec3 way;
varying vec3 white;
varying vec3 here;
varying vec3 real;
varying flat float gust;
#ifdef LAND
uniform float ice_time = 0.0;
#include "res://stones/lake.gdshaderinc"
varying float behind;
// The land of a stage from above: how far inside its shore (over 0.5), and how high.
uniform sampler2D land : filter_linear, repeat_disable;
uniform vec4 land_at = vec4(0.0, 0.0, 1.0, 1.0);
// What she can walk to now, one dot for each place.
uniform sampler2D reaches : hint_default_black, filter_linear, repeat_disable;
varying float fold;
varying float left;
varying float under_real;
varying float splinter;
// The lip is crisp.
const float BEND = 0.045;
const float CORNER = 0.46;

bool real_at(vec2 cell) {
	return texelFetch(cells, ivec2(cell - cells_at.xy - 0.5 + 0.5), 0).r > 0.5;
}

float inside_land(vec2 q) {
	return textureLod(land, (q - land_at.xy) / land_at.zw, 0.0).r - 0.5;
}

// A point of the image, seen from the mirror (x along the glass, y out behind it): how far
// it is inside the shore of the land it shows, and inside what the mirror sees.
float in_shore(vec2 a, mat4 back) {
	return inside_land((back * vec4(a.x, 0.0, -a.y, 1.0)).xz);
}

float in_window(vec2 a) {
	float sways = 0.075 * smoothstep(0.30, 0.70, textureLod(noises, a * vec2(0.19, 0.15) + 0.3, 5.0).x) + 0.03 * textureLod(noises, a * 0.35, 5.0).y;
	vec2 q = vec2(abs(a.x) - (1.0 - CORNER), a.y - (deep - CORNER));
	return CORNER - length(max(q, vec2(0.0))) - min(max(q.x, q.y), 0.0) - 0.030 - sways;
}

// The real land comes first: an image gives way to it as far as CRACK.
float from_real(vec2 a, mat4 back) {
	vec2 q = (back * vec4(a.x, 0.0, a.y, 1.0)).xz;
	float inside = inside_land(q);
	return inside > 0.0 ? -inside : from_land(q);
}

float in_reach(vec2 a, mat4 back) {
	float window = in_window(a);
	float off = from_real(a, back) - mix(-1.0, CRACK, smoothstep(-0.05, 0.30, a.y));
	float h = clamp(0.5 + 0.5 * (off - window) / 0.16, 0.0, 1.0);
	return mix(off, window, h) - 0.16 * h * (1.0 - h);
}

// Both in one, with round corners where they meet.
const float MEET = 0.32;
float in_both(vec2 a, mat4 back) {
	float shore = in_shore(a, back), window = in_reach(a, back);
	float h = clamp(0.5 + 0.5 * (window - shore) / MEET, 0.0, 1.0);
	return mix(window, shore, h) - MEET * h * (1.0 - h);
}

#endif

vec4 steps_at(vec2 q) {
	// An image is the same snow: it has the steps on the land that it shows. But what is done to
	// the image is done to it alone.
	vec4 here_ = texture(prints, vec2(q.x * 0.5, q.y));
	return mirrored ? max(here_, texture(prints, vec2(q.x * 0.5 + 0.5, q.y))) : here_;
}

float pressed(vec2 q) {
	vec4 step_ = steps_at(q);
	return step_.g * 0.006 - step_.r * 0.020;
}

float glints(vec3 p, vec3 n, vec3 half_way, float much) {
	float all = 0.0;
	for (int size = 0; size < 2; size++) {
		vec3 q = p * (size == 0 ? 52.0 : 27.0);
		vec3 cell = floor(q);
		float one = hash31(cell);
		if (one < 0.80) {
			continue;
		}
		vec3 lies = vec3(hash31(cell + 7.0), hash31(cell + 19.0), hash31(cell + 31.0));
		float turn = TIME * (0.25 + lies.x * 0.5) + one * 90.0;
		vec3 face = normalize(n + (lies - 0.5) * 1.5 + 0.35 * vec3(sin(turn), 0.0, cos(turn * 0.83)));
		all += smoothstep(0.30, 0.05, length(fract(q) - 0.35 - 0.3 * lies)) * pow(clamp(dot(face, half_way), 0.0, 1.0), 64.0) * (size == 0 ? 0.8 : 1.3);
	}
	return all * much;
}

#ifdef LAND
// The snow that the mirror sees wakes: a low sun out of the glass, rose with a soft border.
vec3 wakes(vec3 seen, vec3 at, vec3 from, vec3 n, float snow, float sparkle) {
	float there = smoothstep(-0.12, 0.26, looks(at, 0.35) + (texture(noises, from.xz * 0.42).x - 0.5) * 0.30) * smoothstep(-0.02, 0.05, -at.z) * 0.80;
	vec3 out_ = normalize((from_pane * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
	float drift = texture(noises, vec2(at.x * 0.55, at.z * 0.085 + 0.2)).z * 0.6 + texture(noises, vec2(at.x * 1.4, at.z * 0.16)).x * 0.4;
	float low = clamp(0.46 + 1.25 * (dot(n, normalize(out_ + vec3(0.0, 0.42, 0.0))) - 0.36) + 1.15 * (drift - 0.5), 0.0, 1.35) * mix(1.15, 0.70, clamp(-at.z / 3.0, 0.0, 1.0));
	vec3 risen = dot(seen, vec3(0.30, 0.50, 0.20)) * (vec3(1.02, 0.86, 0.96) + mix(vec3(1.10, 0.56, 0.36), vec3(1.10, 0.68, 0.36), low) * low * 0.92);
	return mix(seen, risen, there * mix(0.55, 1.0, snow)) + vec3(2.8, 1.9, 1.2) * sparkle * there * 1.4;
}
#endif

void vertex() {
	white = COLOR.rgb;
	float up = clamp(VERTEX.y, 0.0, 1.2);
	VERTEX.xz += sway * up * up;
	here = VERTEX;
	gust = smoothstep(0.35, 0.75, textureLod(noises, vec2(TIME * 0.013, 0.37), 0.0).b);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
#ifdef LAND
	fold = 0.0;
	left = 1.0;
	under_real = 0.0;
	splinter = 0.0;
	behind = 1.0;
	if (mirrored) {
		// Where the mirror stops, the snow bends down to the water, and its edge is no
		// more straight than a shore is.
		mat4 back_ = from_pane;
		vec3 at = at_pane(world);
		left = in_reach(at.xz, back_);
		behind = at.z;
		if (left < in_shore(at.xz, back_) + MEET) {
			float in_ = in_both(at.xz, back_);
			float past = BEND - in_;
			// Its own shore stays as it is.
			float cuts = smoothstep(0.004, 0.045, in_shore(at.xz, back_) - in_);
			if (past > 0.0 && cuts > 0.0) {
				const float NEAR_ = 0.07;
				vec2 g = vec2(in_both(at.xz + vec2(NEAR_, 0.0), back_) - in_both(at.xz - vec2(NEAR_, 0.0), back_), in_both(at.xz + vec2(0.0, NEAR_), back_) - in_both(at.xz - vec2(0.0, NEAR_), back_)) / (2.0 * NEAR_);
				float steep = max(length(g), 0.35);
				vec2 out_ = -g / steep;
				float drop = past < BEND ? BEND - sqrt(BEND * BEND - past * past) : past;
				at.xz -= out_ * cuts * (min(max(-in_, 0.0) / steep, 0.6) + 0.030 * smoothstep(0.11, 0.15, drop));
				// A corner that is only a splinter goes, and the bit of its own bank goes with it.
				splinter = in_both(at.xz - out_ * 0.10, back_) < 0.03 ? 1.0 : 0.0;
				drop = mix(drop * cuts, 1.0, splinter);
				vec2 from_ = (back_ * vec4(at.x, 0.0, -at.z, 1.0)).xz;
				float top_ = mix(-0.05, 0.20, textureLod(land, (from_ - land_at.xy) / land_at.zw, 0.0).g) - drop;
				if (top_ < at.y) {
					at.y = top_;
					fold = drop;
					way = normalize(mix(way, (back_ * vec4(out_.x, 0.0, out_.y, 0.0)).xyz, clamp(past / BEND, 0.0, 1.0)));
				}
				world = (back_ * vec4(at, 1.0)).xyz;
			}
		}
		// Where real land leaves it little room an image goes down into the lake, level and whole, and
		// comes up again, so that it never pops and never sags.
		world.y -= 0.44 * sunk_at(here.xz);
		under_real = inside_land(world.xz);
		// Land that ends just before the glass makes no image: it would only be a splinter.
		vec3 there = at_pane(world);
		world.y -= 0.24 * (1.0 - smoothstep(-0.12, -0.05, in_shore(there.xz + vec2(0.0, 0.16), back_))) * (1.0 - smoothstep(0.06, 0.20, there.z));
		// Under real snow there is none of it.
		world.y -= 0.075 * smoothstep(-0.12, 0.0, under_real) + 0.22 * smoothstep(0.0, 0.10, under_real);
		VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	}
#endif
}

void fragment() {
	vec3 at = at_pane(world);
	// The place of this point on the real side, for the steps and the drifts.
	vec3 from = mirrored ? behind_glass(world) : world;
	float cut = 9.0;
	if (world.y < water - 0.02) {
		discard;
	}
#ifdef LAND
	if (mirrored) {
		cut = left;
		if (splinter > 0.5 || behind < 0.0002 || at.z < -0.30 || inside_land(world.xz) > 0.012) {
			discard;
		}
	}
#else
	if (mirrored) {
		cut = min(min(1.0 + wide - abs(at.x), at.z + wide), deep + wide - at.z);
		if (cut < 0.0002 || stone_at(world.xz, max(wide, 0.001))) {
			discard;
		}
	}
#endif
	vec3 seen = (mirrored ? mix(texture(light, UV).rgb, texture(light_x, UV).rgb, over_x) : texture(light, UV).rgb) * scale;
	vec3 eye = normalize(CAMERA_POSITION_WORLD - world);
	vec3 up = normalize(way);
#ifdef LAND
	if (mirrored) {
		// Under a fir or the door there is snow too, while its image is small or still under the lake.
		vec3 plain = vec3(0.86, 0.78, 0.68) * (0.94 + 0.12 * texture(noises, from.xz * 0.9).r);
		seen = mix(seen, max(seen, plain), bare[int(textureLod(pieces, (from.xz - cells_at.xy) / cells_at.zw, 0.0).r * 255.0 + 0.5) & 15] * smoothstep(0.45, 0.80, up.y));
	}
#endif
	float snow = clamp(white.x * 1.4 - 0.2, 0.0, 1.0);
	float takes = white.z;
#ifdef LAND
	// Below the bent snow there is rock.
	float bent = smoothstep(0.125, 0.095, fold + (noise31(world * 5.0) - 0.5) * 0.03);
	snow *= bent;
	takes *= 1.0 - smoothstep(0.0, 0.02, fold);
#endif
	float lit = 0.55;
	vec3 sun = normalize(mirrored ? sun_way : dusk_way);
	if (mirrored) {
		float shade = figure_shade(world + up * 0.01, sun, 3.0, 0.045);
		seen *= mix(vec3(1.0), vec3(0.34, 0.34, 0.42), shade * smoothstep(0.02, 0.25, dot(up, sun)));
		seen *= 1.0 - contact(world) * 0.90;
		// First sun: gold, and never so bright that the snow loses its shape.
		seen *= mix(vec3(0.80, 0.66, 0.50), vec3(0.94, 0.80, 0.62), snow);
		// A fir is gold from its shaded side, too.
		seen *= wide > 0.0 ? mix(vec3(2.1, 1.75, 1.30), vec3(1.0), smoothstep(0.05, 0.55, dot(seen, vec3(0.30, 0.50, 0.20)))) : vec3(1.0);
		lit = smoothstep(0.16, 0.46, dot(seen, vec3(0.30, 0.50, 0.20)));
	} else {
		seen *= vec3(1.04, 1.05, 1.07) * (1.0 - contact(world) * 0.92);
#ifdef LAND
		// The rock takes some light of the sky and of the water: it is dark, not black.
		float bed = noise31(vec3(world.x * 3.0, world.y * 44.0, world.z * 3.0)) * 0.62 + texture(noises, vec2((world.x + world.z) * 0.8, world.y * 2.6)).z * 0.38;
		vec3 stone_ = seen * 1.2 + mix(vec3(0.010, 0.014, 0.022), vec3(0.080, 0.092, 0.122), smoothstep(0.34, 0.66, bed)) * (0.55 + 0.45 * dot(up, normalize(vec3(0.5, 0.6, 0.6))));
		float tone = dot(seen, vec3(0.30, 0.50, 0.20));
		seen *= mix(1.0, 1.44, smoothstep(0.14, 0.36, tone));
		seen = mix(stone_, seen, smoothstep(0.25, 0.75, white.x) + smoothstep(-0.01, 0.0, here.y) * (1.0 - smoothstep(0.25, 0.75, white.x)));
#endif
		seen *= 1.0 - 0.42 * figure_shade(world + up * 0.01, sun, 1.2, 0.20) * clamp(up.y, 0.0, 1.0);
		vec3 body = mix(seen, vec3(dot(seen, vec3(0.30, 0.50, 0.20))), 0.75);
		// The last of the sky along the edges that turn away.
		seen += vec3(0.055, 0.085, 0.140) * pow(1.0 - clamp(dot(up, eye), 0.0, 1.0), 2.5);
		// The glass shines on what it sees.
#ifndef LAND
		float warm = spill(at, normalize((to_pane * vec4(up, 0.0)).xyz)) + in_strip(at, -1.0, 0.09) * (0.03 + 0.05 * held);
		seen += body * morning_color * vec3(1.0, 0.86, 0.68) * warm * mix(7.0, 2.6, snow);
#endif
	}
	if (snow > 0.02) {
		// The snow is never smooth: soft drifts of the wind, and its grain.
		vec2 bump = (texture(noises, from.xz * vec2(0.9, 0.42)).rg - 0.5) * 0.30 + (texture(noises, from.xz * 4.3 + here.y).ba - 0.5) * 0.30;
		bump *= mirrored ? 0.35 : 1.0;
#ifdef LAND
		// The form of the snow itself, a little stronger than its light shows it.
		vec2 on_map = (from.xz - land_at.xy) / land_at.zw;
		vec2 a_step = 0.045 / land_at.zw;
		vec2 slope = vec2(textureLod(land, on_map + vec2(a_step.x, 0.0), 2.0).g - textureLod(land, on_map - vec2(a_step.x, 0.0), 2.0).g, textureLod(land, on_map + vec2(0.0, a_step.y), 2.0).g - textureLod(land, on_map - vec2(0.0, a_step.y), 2.0).g) * 0.25 / 0.09;
		bump = bump * 0.45 - slope * (mirrored ? 0.35 : 0.7) * smoothstep(0.10, 0.22, inside_land(from.xz));
		// Old steps under new snow: a shallow hollow in each place she can stand on.
		vec2 place = floor(from.xz + 0.5);
		if (real_at(place)) {
			float luck = noise31(vec3(place * 3.7, 1.0));
			vec2 off = from.xz - place - (vec2(luck, noise31(vec3(place * 5.1, 4.0))) - 0.5) * 0.12;
			float r = length(off * vec2(1.0, 1.12)) / mix(0.22, 0.27, luck);
			bump -= normalize(off + 1e-4) * r * max(1.0 - r * r, 0.0) * mix(0.40, 0.90, luck) * (mirrored ? 0.40 : 1.0) * takes;
			seen *= 1.0 - 0.10 * pow(max(1.0 - r * r, 0.0), 2.0) * takes;
		}
#endif
		vec4 step_ = vec4(0.0);
		float shaded = 0.0;
		vec2 q = (from.xz - prints_at.xy) / prints_at.zw;
		if (takes > 0.02 && abs(q.x - 0.5) < 0.5 && abs(q.y - 0.5) < 0.5 && up.y > 0.4) {
			step_ = steps_at(q) * takes;
			vec2 dots = 1.3 / (vec2(textureSize(prints, 0)) * vec2(0.5, 1.0));
			float high = pressed(q);
			bump -= vec2(pressed(q + vec2(dots.x, 0.0)) - high, pressed(q + vec2(0.0, dots.y)) - high) / (dots * prints_at.zw) * 0.80 * takes;
			vec3 low = transpose(mat3(MODEL_MATRIX)) * sun;
			shaded = step_.r * (1.0 - 0.55 * steps_at(q + normalize(low.xz) * 0.030 / prints_at.zw).r * takes);
		}
		vec3 n = normalize(up + mat3(MODEL_MATRIX) * vec3(bump.x, 0.0, bump.y) * clamp(up.y, 0.0, 1.0));
		float was = max(dot(up, sun), 0.0), now = max(dot(n, sun), 0.0);
		seen *= clamp(vec3(mix(1.0, (0.35 + now) / (0.35 + was), 0.25 + 0.75 * lit)), 0.35, 1.7);
		// In a step it is darker and bluer; its rim is thin and lets light through.
		seen *= mix(vec3(1.0), mirrored ? vec3(0.74, 0.62, 0.54) : vec3(0.36, 0.43, 0.56), max(shaded, step_.r * 0.6) * snow);
		vec3 through = mirrored ? vec3(0.85, 0.44, 0.20) : vec3(0.06, 0.10, 0.17);
		seen += through * snow * (white.y * (0.10 + 0.34 * clamp(0.55 - 0.55 * dot(n, sun), 0.0, 1.0)) * (1.0 - 0.7 * step_.r) + step_.g * 0.04);
		seen += (mirrored ? vec3(2.6, 2.0, 1.35) * lit : vec3(0.75, 0.92, 1.25)) * glints(here, n, normalize(sun + eye), snow * (1.0 - step_.r));
#ifdef LAND
		if (!mirrored) {
			seen = wakes(seen, at, from, n, snow, glints(here, n, normalize(sun + eye), snow));
		}
#endif
		// Loose snow runs over it with the wind, in gusts.
		vec2 wind = vec2(from.x * 0.92 + from.z * 0.38, from.z * 0.92 - from.x * 0.38);
		wind.y += (texture(noises, vec2(wind.x * 0.30 - TIME * 0.05, wind.y * 0.22)).r - 0.5) * 0.34;
		float runs = texture(noises, vec2(wind.x * 0.34 - TIME * 0.075, wind.y * 0.95)).r * texture(noises, vec2(wind.x * 0.75 - TIME * 0.17, wind.y * 2.3 + 0.4)).g;
		seen += (mirrored ? vec3(0.95, 0.68, 0.40) : vec3(0.42, 0.52, 0.70)) * smoothstep(0.12, 0.80, runs) * takes * (0.06 + 0.18 * gust);
	}
#ifdef LAND
	// The ice stands on it: a soft shadow at its foot.
	seen *= 1.0 - 0.42 * exp(-max(abs(at.z) - 0.10, 0.0) * 13.0) * (1.0 - smoothstep(0.92, 1.12, abs(at.x)));
#endif
	seen += morning_color * 0.35 * tap.w * exp(-pow((distance(world, tap.xyz) - (1.0 - tap.w) * 0.32) * 26.0, 2.0));
	// Its foot is wet and goes down into dark water.
	float wet = 1.0 - smoothstep(water + 0.005, water + 0.085, world.y + (noise31(world * 6.0) - 0.5) * 0.05);
	seen = mix(seen, mirrored ? vec3(0.060, 0.032, 0.014) : vec3(0.007, 0.012, 0.021), wet * 0.85);
#ifdef LAND
	if (mirrored) {
		vec3 rock = mix(vec3(0.105, 0.046, 0.016), vec3(0.330, 0.165, 0.062), smoothstep(0.2, 0.8, noise31(vec3(world.x * 2.0, world.y * 26.0, world.z * 2.0)))) * (0.55 + 0.75 * max(dot(up, sun), 0.0));
		rock *= smoothstep(water - 0.02, water + 0.10, world.y) * 0.75 + 0.25;
		vec3 top_ = seen;
		seen = mix(rock, seen * mix(1.0, 0.80, smoothstep(0.0, 0.09, fold)), bent);
		if (dot(up, eye) < -0.30 && dot(cross(dFdx(world), dFdy(world)), up) * dot(cross(dFdx(world), dFdy(world)), eye) < 0.0) {
			seen = vec3(0.10, 0.045, 0.016);
		}
		// At the corner where the cut meets its own shore the rock goes over into the cut.
		float face = max(1.0 - bent, smoothstep(0.27, 0.12, min(in_window(at.xz), cut + 0.13) + (noise31(world * 9.0) - 0.5) * 0.05) * (1.0 - snow));
		float high = clamp((world.y - water) / 0.24, 0.0, 1.0);
		float in_land = in_shore(at.xz, from_pane);
		float at_cut = smoothstep(-0.10, 0.12, in_land - cut);
		// The side that the mirror made: it looks along the glass, or to the real land that it gives way to.
		float window = in_reach(at.xz, from_pane);
		float made = smoothstep(0.105, 0.080, window) * smoothstep(0.0, 0.05, at.z);
		made = max(made, smoothstep(0.02, 0.20, splinter));
		float snowy = clamp(white.x * 1.4 - 0.2, 0.0, 1.0);
		// How far this point is below the top of the snow: from the map, as the mesh is too coarse for a clean line.
		float below = mix(-0.05, 0.20, textureLod(land, (from.xz - land_at.xy) / land_at.zw, 0.0).g) - world.y - 0.44 * sunk_at(from.xz);
		float fine = max(fwidth(below), 0.004);
		float in_top = smoothstep(0.35, 0.65, snowy) * at_cut;
		// What dresses the cut belongs to the mirror: it stays while the land runs through.
		float hand = smoothstep(0.30, 0.62, texture(noises, vec2(at.z * 0.22 + at.x * 0.5, 0.13)).x);
		// A drawing that goes on: a clear lip, and a side that is lost by its tone alone.
		vec3 side_ = mix(vec3(0.265, 0.155, 0.185), vec3(0.700, 0.365, 0.130), smoothstep(0.10, 0.95, high));
		top_ = mix(top_, vec3(1.02, 0.80, 0.50), smoothstep(0.17, 0.0, window) * in_top * 0.40);
		top_ = mix(top_, vec3(1.12, 0.915, 0.615), smoothstep(0.050, 0.028, window) * in_top * (0.50 + 0.28 * hand));
		seen = mix(seen, mix(side_, top_, smoothstep(0.046 + fine, 0.046 - fine, below) * smoothstep(0.35, 0.65, snowy)), made);
		seen = mix(seen, top_, (1.0 - made) * in_top * smoothstep(0.060, 0.045, fold));
	}
	float hers_ = texture(reaches, (world.xz - cells_at.xy) / cells_at.zw).r;
	float lights = wave_at(world) * smoothstep(0.3, 0.7, hers_);
#else
	if (mirrored) {
		// Where the mirror stops seeing a stone its image is cut, and the cut is light.
		vec3 surface = normalize(cross(dFdx(world), dFdy(world)));
		surface *= sign(dot(surface, eye));
		if (dot(surface, up) < -0.15) {
			seen = vec3(1.00, 0.66, 0.34) * (0.72 + 0.28 * smoothstep(water, 0.05, world.y));
		}
		seen += morning_color * (0.55 * exp(-cut * 34.0) + 0.10 * exp(-cut * 9.0)) * step(0.0, 0.2 - wide) * mix(0.12, 1.0, held);
	}
	float lights = 0.0;
#endif
	if (!mirrored) {
		// Where the ice goes through a real thing, its light runs along it, as at the foot of a wave.
		float meets = exp(-abs(abs(at.z) - 0.115) * 46.0) + 0.35 * exp(-max(abs(at.z) - 0.115, 0.0) * 9.0);
		seen += vec3(1.00, 0.72, 0.50) * meets * (1.0 - smoothstep(0.93, 1.03, abs(at.x))) * smoothstep(water + 0.02, water + 0.14, world.y) * mix(0.16, 0.85, max(held, apart));
	}
#ifdef DOOR
	// The light in it lies on the sides of the way through, and runs out through its lines
	// as a wave on the lake does: hardly at all, until somebody stands before it.
	float off_ = from_door(vec2(here.z, here.y)), side_ = abs(here.x);
	// It stands out from the dark lake: old stone takes more of the sky than the land does.
	float grey_ = dot(seen, vec3(0.30, 0.50, 0.20));
	seen = mix(mix(seen, grey_ * vec3(0.86, 0.99, 1.22), 0.55) * 1.45 + vec3(0.006, 0.010, 0.018), seen * mix(1.0, 1.36, smoothstep(0.14, 0.36, grey_)), snow);
	float in_way = smoothstep(0.030, -0.005, off_) * (1.0 - 0.55 * smoothstep(0.0, 0.17, side_));
	seen += DOOR_PALE * in_way * (0.15 + 0.20 * woken) * smoothstep(1.5, 0.2, here.y);
	float line_ = texture(cut_lines, vec2(here.z / 1.28 + 0.5, 1.0 - here.y / 2.56)).r * smoothstep(0.115, 0.145, side_);
	float laps = pow(0.5 + 0.5 * sin(off_ * 11.0 - door_time * 0.85), 3.0);
	float reach_ = smoothstep(0.0, 0.25, woken * 1.05 - off_);
	seen *= 1.0 - 0.30 * line_;
	// It finds its way through them unevenly, as through old cracks.
	float finds = smoothstep(0.40, 0.66, texture(noises, vec2(here.z * 0.55 + off_ * 1.7, here.y * 0.40) + door_time * 0.006).x);
	seen += DOOR_PALE * line_ * (exp(-off_ * 4.2) * (0.05 + 0.20 * laps) + reach_ * exp(-max(off_, 0.0) * 2.6) * (0.14 + 0.62 * finds * finds));
	seen += DOOR_PALE * 0.10 * exp(-max(off_, 0.0) * 9.0) * (0.5 + woken) * smoothstep(0.115, 0.145, side_);
#endif
	seen = mix(seen, mix(seen * vec3(1.9, 1.55, 1.15) + vec3(0.110, 0.070, 0.028), seen * vec3(1.25, 1.38, 1.42) + DOOR_PALE * 0.05, wave_pale), lights);
#ifdef LAND
	if (!mirrored && door_at.zw != vec2(0.0)) {
		// The light in the door falls out on the snow.
		vec2 off_ = world.xz - door_at.xy;
		float ahead = dot(off_, door_at.zw), aside = dot(off_, vec2(-door_at.w, door_at.z));
		float falls = smoothstep(0.34 + 0.30 * abs(ahead), 0.10, abs(aside)) * exp(-abs(ahead) * mix(2.1, 1.5, woken)) * mix(0.45, 1.0, smoothstep(-0.1, 0.1, ahead));
		seen += seen * DOOR_PALE * falls * (0.85 + 0.9 * woken) * clamp(0.3 + up.y, 0.0, 1.0);
	}
#endif
	ALBEDO = film(seen);
#ifdef LAND
	if (!mirrored && blends && at.z > 0.0) {
		// Seen through the glass, the snow at her feet is as warm as she is there.
		float off_ = distance(world.xz, figure.xz);
		vec3 from_eye = at_pane(CAMERA_POSITION_WORLD);
		if (off_ < 0.75 && from_eye.z < 0.0) {
			vec3 sight_ = mix(from_eye, at, from_eye.z / (from_eye.z - at.z));
			float framed = smoothstep(0.985, 0.90, abs(sight_.x)) * smoothstep(2.80, 2.70, sight_.y);
			ALBEDO = mix(ALBEDO, ALBEDO * vec3(1.55, 1.22, 1.08) + vec3(0.10, 0.06, 0.05), framed * smoothstep(0.75, 0.68, off_) * smoothstep(-0.22, -0.14, world.y));
		}
	}
#endif
}
