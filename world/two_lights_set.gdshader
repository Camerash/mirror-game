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
// 0 what the mirror changes, 1 ground that no mirror changes, and 2 the first again,
// in the morning that comes at the end of a place.
uniform int stays = 0;
uniform bool rock = false;
// The bridges between the islands, along x: one step from island to island, where an
// open end is cut, where the first post is, and how far its rails are from the middle.
uniform vec4 ends = vec4(0.0);
// How far the mirror is on its way between two places, and how far the bridges on
// its other side have drawn back into the land.
uniform float glides = 0.0;
uniform float leaves = 0.0;
uniform float water = -1.7;
uniform vec3 mist : source_color = vec3(0.2, 0.26, 0.36);
// The way to the brightest part of the evening sky.
uniform vec3 dusk_way = vec3(-0.55, 0.78, -0.30);
uniform vec3 sun_way = vec3(0.7, 0.4, -0.55);
// A tap: its place and how strong it still is.
uniform vec4 tap = vec4(0.0);

varying vec3 world;
varying vec3 way;
// How much of this is snow, how thin the snow is and where it takes a step
// (art_sources/bridge/snow.py), and the place as modelled.
varying vec3 white;
varying vec3 here;
// 1 on the lantern's iron.
varying float iron;
// How strongly the wind blows now.
varying flat float gust;

// Her steps in the snow from above (`SnowPrints`), and the ground it shows.
uniform sampler2D prints : filter_linear, repeat_disable;
uniform vec4 prints_at = vec4(0.0, 0.0, 1.0, 1.0);
// Where the snow takes a step, seen from above, for a place whose smooth snow has
// too few points to say it (`"snow_by_map"`).
uniform sampler2D deep_map : hint_default_black, filter_linear, repeat_disable;
uniform bool by_map = false;

// The steps at a point of the ground. The other side shows those of this side,
// as a reflection does, and those that were made over there.
vec4 steps_at(vec2 q) {
	vec4 step_ = texture(prints, vec2(q.x * 0.5, q.y));
	if (reflection) {
		step_ = max(step_, texture(prints, vec2(q.x * 0.5 + 0.5, q.y)));
	}
	return step_;
}

// How high the snow stands at a dot of that picture.
float pressed(vec2 q) {
	vec4 step_ = steps_at(q);
	return step_.g * 0.006 - step_.r * 0.020;
}

// Crystals that catch the light: each lies its own way, and turns a little.
float glints(vec3 p, vec3 n, vec3 half_way, float much) {
	float all = 0.0;
	for (int size = 0; size < 2; size++) {
		vec3 q = p * (size == 0 ? 58.0 : 31.0);
		vec3 cell = floor(q);
		float one = hash31(cell);
		if (one < 0.72) {
			continue;
		}
		vec3 lies = vec3(hash31(cell + 7.0), hash31(cell + 19.0), hash31(cell + 31.0));
		float turn = TIME * (0.25 + lies.x * 0.5) + one * 90.0;
		vec3 face = normalize(n + (lies - 0.5) * 1.5 + 0.35 * vec3(sin(turn), 0.0, cos(turn * 0.83)));
		vec3 off = fract(q) - 0.35 - 0.3 * lies;
		float dot_ = smoothstep(0.30, 0.05, length(off));
		all += dot_ * pow(clamp(dot(face, half_way), 0.0, 1.0), 64.0) * (size == 0 ? 0.8 : 1.3);
	}
	return all * much;
}

// Posts and lamps come and go whole: the point that decides for a point of a bridge.
vec3 decides(vec3 p) {
	float along = mod(-p.x, ends.x);
	float post = along < ends.x * 0.5 ? ends.z : ends.x - ends.z;
	if (p.y < 0.02 || abs(along - post) > (p.y > 0.43 ? 0.22 : 0.085)) {
		return p;
	}
	float row = round(p.z / ends.x) * ends.x;
	return vec3(p.x + along - post, 0.0, row + sign(p.z - row) * ends.w);
}

void vertex() {
	white = COLOR.rgb;
	iron = 1.0 - COLOR.a;
	here = VERTEX;
	gust = smoothstep(0.35, 0.75, textureLod(noises, vec2(TIME * 0.013, 0.37), 0.0).b);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 at = at_pane(world);
	int morning = 0;
	// How far the sun is up here, and how far it is to the open end of a bridge and to
	// the edge of the morning.
	float risen = dawn;
	float away = 9.0;
	float moves = 0.0;
	bool whole = false;
	bool spans = stays == 0 && ends.x > 0.0;
	float behind = reflection ? behind_edge(at, world) : 9.0;
	if (reflection) {
		morning = in_morning(world, CAMERA_POSITION_WORLD, FRAGCOORD.xy);
		if (spans) {
			vec3 one = decides(here);
			whole = one != here;
			vec3 there = (MODEL_MATRIX * vec4(one, 1.0)).xyz;
			float off = off_land(there.xz);
			if (whole ? smoothstep(-0.12, 0.0, off) <= grain_at(FRAGCOORD.xy) : off < -0.10) {
				// The ground that stays has the place.
				discard;
			}
			if (!in_glass && front > 0.0 && front < pane_reach.z * 1.2) {
				// It comes and goes with a clean end, as the light runs along it.
				behind = front - from_glass(at_pane(there), there, 0.0);
				if (morning != 1) {
					morning = behind > 0.0 && at.z > 0.0 && at.z <= pane_reach.z && beside(at) ? 2 : 0;
				}
			}
			// An image that glides has no wall where its bridge would meet the land. It
			// is open there, less far down where the stone is thick, and its end is light.
			float along = mod(-one.x, ends.x);
			away = min(along, ends.x - along) - ends.y - max(-0.10 - here.y, 0.0) * 0.95;
			away += (1.0 - glides) * (1.0 - smoothstep(0.75, 0.95, off));
			if (away < 0.0) {
				discard;
			}
			away = mix(9.0, away, smoothstep(0.0, 0.3, glides));
		}
		if (stays > 0) {
			// Only the light changes on what stays, so it goes softly over it.
			float inside = come_at(at, world);
			bool comes = inside * EDGE > grain_at(FRAGCOORD.xy);
			if (morning == 0) {
				moves = smoothstep(0.0, 1.5, inside);
				risen *= moves;
			} else if (morning == 2) {
				moves = smoothstep(0.0, 1.2, behind);
				// It has no hard edge where the mirror divides the land.
				risen *= moves * smoothstep(0.0, 0.8, at.z);
			}
			morning = stays == 1 ? (morning > 0 || comes ? max(morning, 1) : 0) : (morning == 0 && comes ? 1 : 0);
		}
		if (morning == 0 || !in_glass && world.y < water - 0.02) {
			discard;
		}
	} else if (world.y < water - 0.02) {
		discard;
	} else if (spans && !in_glass && front > 0.0 && at.z > 0.0 && at.z <= pane_reach.z && beside(at)) {
		// A bridge on the other side of the mirror draws back into the land, from its
		// middle to both ends, slowly enough to be seen.
		vec3 one = decides(here);
		float along = mod(-one.x, ends.x);
		away = abs(along - ends.x * 0.5) - leaves;
		whole = one != here;
		// The last bit goes at once, not as a splinter at the shore.
		if (away < 0.0 || leaves > ends.x * 0.5 - ends.y - 0.05 || come_at(at, world) * EDGE > grain_at(FRAGCOORD.xy) || through_glass(world, CAMERA_POSITION_WORLD) > 0.0) {
			discard;
		}
		away = leaves > 0.0 ? away : 9.0;
	} else if (taken(world, CAMERA_POSITION_WORLD, FRAGCOORD.xy)) {
		discard;
	}
	vec3 seen = texture(light, UV).rgb * scale;
	// Where a little snow lies on the stone it looked like dirt: it is thicker.
	float covers = smoothstep(0.04, 0.68, white.x);
	seen *= mix(1.0, min(mix(0.16, 0.80, covers) / mix(0.16, 0.80, white.x), 1.7), smoothstep(0.5, 0.8, way.y));
	vec3 eye = normalize(CAMERA_POSITION_WORLD - world);
	vec3 up = normalize(way);
	if (reflection) {
		// Her sister stands in the sun.
		float shade = figure_shade(world + up * 0.01, sun_way, 3.0, 0.045);
		float faces_sun = smoothstep(0.02, 0.25, dot(up, sun_way));
		seen *= mix(vec3(1.0), vec3(0.30, 0.34, 0.46), shade * faces_sun);
		seen *= 1.0 - contact(world) * 0.90;
		// First sun: gold, and never so bright that the snow loses its shape.
		seen *= mix(vec3(0.74, 0.65, 0.56), vec3(0.98, 0.95, 0.92), clamp(white.x * 1.4 - 0.2, 0.0, 1.0));
		// Iron is dark, with one warm side.
		seen = mix(seen, seen * 0.34 + morning_color * vec3(1.0, 0.86, 0.70) * smoothstep(0.35, 0.95, dot(up, normalize(sun_way * vec3(1.0, 0.3, 1.0)))) * 0.42, iron);
		if (risen < 1.0) {
			vec3 before = texture(dusk_light, UV).rgb * dusk_scale * vec3(1.14, 1.12, 1.10) * (1.0 - contact(world) * 0.92);
			seen = mix(before, seen, risen);
		}
	} else {
		seen *= vec3(1.04, 1.05, 1.07) * (1.0 - contact(world) * 0.92);
		seen *= 1.0 - 0.42 * figure_shade(world + up * 0.01, normalize(dusk_way), 1.2, 0.20) * clamp(up.y, 0.0, 1.0);
		// The baked dusk stands for how bright the thing itself is; warm light
		// has its own colour on it.
		vec3 body = mix(seen, vec3(dot(seen, vec3(0.30, 0.50, 0.20))), 0.75);
		// The last of the sky along the edges that turn away.
		seen += vec3(0.055, 0.085, 0.140) * pow(1.0 - clamp(dot(up, eye), 0.0, 1.0), 2.5);
		seen += body * morning_color * vec3(1.0, 0.72, 0.42) * glow(world, up) * 66.0;
		vec3 way_at = normalize((to_pane * vec4(up, 0.0)).xyz);
		float warm = spill(at, way_at);
		if (warm > 0.002) {
			vec3 source = (inverse(to_pane) * vec4(0.0, glass.y * 0.55, 0.0, 1.0)).xyz - world;
			float away = length(source);
			warm *= 1.0 - 0.88 * figure_shade(world + up * 0.01, source / away, away, 0.22);
			// Dark stone takes the light that would burn out the snow.
			seen += body * morning_color * vec3(1.0, 0.86, 0.68) * warm * mix(11.5, 5.0, clamp(white.x * 1.4 - 0.2, 0.0, 1.0));
		}
	}
	float snow = clamp(white.x * 1.4 - 0.2, 0.0, 1.0);
	if (rock) {
		// Grown rock: dark cracks, beds and grain, finer than its picture has them.
		float bare = (1.0 - smoothstep(0.10, 0.55, white.x)) * (1.0 - smoothstep(-0.05, 0.02, world.y));
		vec3 beds = here * vec3(3.1, 7.5, 3.1) + noise31(here * 3.0) * 1.6;
		float crack = min(abs(noise31(beds) - 0.5), abs(noise31(here * vec3(6.5, 3.2, 6.5) + 7.0) - 0.5) * 1.5);
		float worn_ = 0.80 + 0.45 * noise31(here * vec3(34.0, 52.0, 34.0));
		seen *= mix(1.0, worn_ * mix(0.42, 1.0, smoothstep(0.0, 0.055, crack)), bare);
		// It is grey, also in the sun.
		seen = mix(seen, dot(seen, vec3(0.30, 0.50, 0.20)) * (reflection ? vec3(1.10, 0.99, 0.86) : vec3(0.90, 1.0, 1.18)), bare * (reflection ? 0.75 : 0.55));
	}
	float takes = white.z;
	if (by_map) {
		takes = texture(deep_map, (here.xz - prints_at.xy) / prints_at.zw).r * (1.0 - smoothstep(0.10, 0.13, abs(here.y))) * snow;
	}
	if (snow > 0.02) {
		vec3 sun = reflection ? normalize(sun_way) : normalize(dusk_way);
		vec4 step_ = vec4(0.0);
		float shaded = 0.0;
		// The snow is never smooth: soft drifts of the wind, and its grain.
		vec2 bump = (texture(noises, here.xz * vec2(0.9, 0.42)).rg - 0.5) * 0.30 + (texture(noises, here.xz * 4.3 + here.y).ba - 0.5) * 0.34;
		vec2 q = (here.xz - prints_at.xy) / prints_at.zw;
		if (abs(q.x - 0.5) < 0.5 && abs(q.y - 0.5) < 0.5 && up.y > 0.4) {
			// Only deep snow takes a step, not the bit that lies between stones.
			float deep = takes;
			step_ = steps_at(q) * deep;
			vec2 dots = 1.3 / (vec2(textureSize(prints, 0)) * vec2(0.5, 1.0));
			float high = pressed(q);
			bump -= vec2(pressed(q + vec2(dots.x, 0.0)) - high, pressed(q + vec2(0.0, dots.y)) - high) / (dots * prints_at.zw) * 0.80 * deep;
			// The sun is low, so the wall on its side keeps the step in the shade.
			vec3 low = transpose(mat3(MODEL_MATRIX)) * sun;
			shaded = step_.r * (1.0 - 0.55 * steps_at(q + normalize(low.xz) * 0.030 / prints_at.zw).r * deep);
		}
		vec3 n = normalize(up + mat3(MODEL_MATRIX) * vec3(bump.x, 0.0, bump.y) * clamp(up.y, 0.0, 1.0));
		float bright = dot(seen, vec3(0.30, 0.50, 0.20));
		// What the sun does not reach is lit by the sky, and the sky is blue.
		float lit = reflection ? smoothstep(0.16, 0.46, bright) : 0.55;
		float was = max(dot(up, sun), 0.0), now = max(dot(n, sun), 0.0);
		vec3 change = vec3(mix(1.0, (0.35 + now) / (0.35 + was), 0.25 + 0.75 * lit));
		seen *= clamp(change, 0.35, 1.7);
		if (reflection) {
			seen = mix(seen, bright * vec3(0.70, 0.92, 1.50), snow * (1.0 - lit) * 0.88 * risen);
		}
		// In a step it is darker and bluer; its rim is thin and lets light through.
		vec3 sunk = reflection ? vec3(0.34, 0.38, 0.58) : vec3(0.40, 0.48, 0.62);
		// Where the place is small in the picture they are darker, to be seen at all.
		seen *= mix(vec3(1.0), by_map ? sunk * sunk * 1.15 : sunk, (by_map ? max(shaded, step_.r * 0.85) : shaded) * snow);
		vec3 through = reflection ? vec3(0.85, 0.44, 0.24) * risen : vec3(0.06, 0.10, 0.17);
		float behind = clamp(0.55 - 0.55 * dot(n, sun), 0.0, 1.0);
		seen += through * snow * (white.y * (0.10 + 0.34 * behind) * (by_map ? 1.0 - 0.85 * step_.r : 1.0) + step_.g * 0.04);
		float sparkle = glints(here, n, normalize(sun + eye), snow * (1.0 - step_.r));
		seen += (reflection ? vec3(2.6, 2.0, 1.35) * lit * risen : vec3(0.75, 0.92, 1.25)) * sparkle;
		// Loose snow runs over it with the wind, in gusts.
		vec2 wind = vec2(here.x * 0.92 + here.z * 0.38, here.z * 0.92 - here.x * 0.38);
		// Its wisps bend, as the wind does.
		wind.y += (texture(noises, vec2(wind.x * 0.30 - TIME * 0.05, wind.y * 0.22)).r - 0.5) * 0.34;
		float runs = texture(noises, vec2(wind.x * 0.34 - TIME * 0.075, wind.y * 0.95)).r * texture(noises, vec2(wind.x * 0.75 - TIME * 0.17, wind.y * 2.3 + 0.4)).g;
		seen += (reflection ? vec3(0.95, 0.72, 0.50) * risen : vec3(0.42, 0.52, 0.70)) * smoothstep(0.12, 0.80, runs) * takes * (0.06 + 0.18 * gust) * (reflection ? 0.25 + 0.75 * lit : 1.0);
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
	float low = in_glass && reflection ? 0.0 : 1.0 - smoothstep(water, water + (by_map ? 0.42 : 0.75), world.y + (noise31(world * 2.5 + vec3(TIME * 0.05, 0.0, 0.0)) - 0.5) * 0.35);
	float warmth = stays > 0 ? risen : 1.0;
	vec3 air = reflection ? mix(mist, morning_color * vec3(0.62, 0.50, 0.46), 0.75 * warmth) : mist;
	seen = mix(seen, air, low * (morning == 2 ? 0.25 : 0.62) * (by_map ? 0.5 : 1.0) * (rock ? 1.0 - 0.8 * warmth * float(reflection) : 1.0));
	if (by_map) {
		// Rock and stone are darker than the snow on them, also far away.
		seen *= mix(vec3(0.70, 0.72, 0.76), vec3(1.0), clamp(white.x * 1.6, 0.0, 1.0));
	}
	// Where its foot is in the picture it is wet and goes down into dark water.
	float wet = by_map ? 1.0 - smoothstep(water + 0.02, water + 0.34, world.y + (noise31(world * 6.0) - 0.5) * 0.16) : 0.0;
	seen = mix(seen, mix(vec3(0.007, 0.012, 0.021), vec3(0.024, 0.020, 0.024), reflection ? warmth : 0.0), wet * 0.90);
	if (rock) {
		// A thin, broken edge of ice where it stands in the water.
		float ice = 1.0 - smoothstep(0.012, 0.034, abs(world.y - water - 0.012 - 0.03 * noise31(world * 5.0)));
		seen = mix(seen, mix(vec3(0.15, 0.21, 0.31), vec3(0.50, 0.38, 0.28), reflection ? warmth : 0.0), ice * smoothstep(0.25, 0.60, noise31(world * 3.1 + 4.0)) * 0.8);
	}
	if (morning == 2) {
		// The memory is thin: the dusk behind it shows through, less near the
		// glass, where its light still warms the stone.
		float out_of = length(vec3(max(abs(at.x) - glass.x, 0.0), at.y * 0.3, at.z));
		float near = exp(-out_of * 0.30);
		vec3 warm_haze = vec3(0.150, 0.150, 0.190) * mix(1.0, 0.36, near) + morning_color * 0.040 * near;
		vec3 thin = warm_haze * (1.0 - 0.6 * iron) + seen * vec3(0.96, 0.94, 0.97) * mix(0.24, 0.88, near);
		if (CAMERA_POSITION_WORLD.y < water) {
			// The water keeps less of it, and stays dark.
			seen = seen * vec3(0.62, 0.56, 0.56) * (1.0 - smoothstep(0.2, 1.3, at.z)) + vec3(0.020, 0.028, 0.045);
		} else {
			seen = mix(thin, seen, stays == 1 ? 1.0 : max(made_real(at), sure_at(world)));
			// Where the morning is still coming, it is all light.
			seen += morning_color * (stays == 1 ? 0.0 : 1.3) * exp(-behind * 6.0) * (whole ? 0.25 : 1.0);
		}
	}
	// The light is brightest where it comes to.
	seen += seen * morning_color * 3.6 * moves * (1.0 - moves);
	seen += morning_color * (0.75 * exp(-max(away, 0.0) * 26.0) + 0.22 * exp(-max(away, 0.0) * 6.0)) * (whole ? 0.25 : 1.0);
	float lights = stays == 0 ? echo_at(world, reflection) : 0.0;
	// It keeps the shape of the stone and the snow.
	lights *= CAMERA_POSITION_WORLD.y < water ? 0.25 : 1.0;
	seen = mix(seen, seen * vec3(2.6, 1.80, 1.00) + vec3(0.085, 0.050, 0.016), lights * 0.85);
	ALBEDO = film(seen);
}
