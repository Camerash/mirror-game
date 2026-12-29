// What the shaders of a place with two lights share (docs/art/two-lights.md):
// where the mirror stands, what its light reaches, and the shadow of a figure.
// `to_pane` takes a world point to the mirror: x across, y up, z out along the
// way it faces, toward the other side.
uniform mat4 to_pane = mat4(1.0);
// Half the width and height of what the mirror changes, and how far it reaches.
uniform vec3 pane_reach = vec3(1.5, 1.5, 3.0);
// How far the morning has come out of the glass, and how open the mirror is.
uniform float front = 0.0;
uniform float open = 0.0;
// The half width and the height of the glass, above the mirror's foot.
uniform vec2 glass = vec2(0.6, 1.8);
// The glass as it is drawn, in the same measure: its middle and its foot, its
// half width and its height. The morning comes out from the edge that is there.
uniform vec4 mouth = vec4(0.0, 0.0, 0.6, 1.8);
uniform vec3 morning_color : source_color = vec3(1.0, 0.80, 0.58);
// The figure that throws a shadow here: her feet and her height.
uniform vec4 figure = vec4(0.0, -100.0, 0.0, 0.8);

// Four noises that repeat (art_sources/bridge/noise.py).
uniform sampler2D noises : filter_linear_mipmap, repeat_enable;

// Light above white rolls off instead of clipping.
vec3 film(vec3 c) {
	vec3 over = max(c - 0.62, vec3(0.0));
	return min(c, vec3(0.62)) + 0.40 * (1.0 - exp(-over / 0.40));
}

// The small glass in her hand, where the morning already shows: its place and
// how bright it is.
uniform vec4 glint = vec4(0.0, -100.0, 0.0, 0.0);

float glow(vec3 world, vec3 normal) {
	vec3 to = glint.xyz - world;
	float far = length(to);
	return glint.w * clamp(dot(normal, to / max(far, 0.001)) * 0.7 + 0.3, 0.0, 1.0) * 0.045 / (0.030 + far * far) * exp(-far * far * 1.15);
}

// The glass as it is drawn now, in her hand, growing or standing: a world point
// in the glass's own measure, z positive behind it as the eye sees it.
uniform mat4 to_glass = mat4(1.0);
// True until the glass stands: the reflection then shows through it alone, and
// what is behind the glass is not seen.
uniform bool in_glass = false;
// How far the sun has risen in the reflection.
uniform float dawn = 1.0;
const float STRAIGHT = 1.42;

// How far inside the opening a point of the glass is; negative outside.
float opening(vec2 p) {
	if (p.y < STRAIGHT) {
		return min(glass.x - abs(p.x), p.y);
	}
	float top = glass.y - STRAIGHT;
	return (1.0 - length(vec2(p.x / glass.x, (p.y - STRAIGHT) / top))) * top;
}

// The same for the place where the eye's ray to `world` goes through the glass.
float through_glass(vec3 world, vec3 eye) {
	vec3 a = (to_glass * vec4(eye, 1.0)).xyz;
	vec3 b = (to_glass * vec4(world, 1.0)).xyz;
	if (a.z >= 0.0 || b.z <= 0.0) {
		return -1.0;
	}
	return opening(mix(a.xy, b.xy, a.z / (a.z - b.z)));
}

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float noise31(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash31(i), hash31(i + vec3(1, 0, 0)), f.x), mix(hash31(i + vec3(0, 1, 0)), hash31(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash31(i + vec3(0, 0, 1)), hash31(i + vec3(1, 0, 1)), f.x), mix(hash31(i + vec3(0, 1, 1)), hash31(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

vec3 at_pane(vec3 world) {
	return (to_pane * vec4(world, 1.0)).xyz;
}

bool beside(vec3 at) {
	return abs(at.x) <= pane_reach.x && abs(at.y) <= pane_reach.y;
}

// The end of a place: the light runs out from here, and not from the glass.
uniform vec4 light_from = vec4(0.0);

// In a place that changes while she looks on, no piece may hang in the air: what
// comes and what goes is whole from the water up to the snow, as if a curtain went.
uniform bool curtain = false;

// How far a point is from the glass, as the light goes. What stands on the ground
// grows up from it. The edge is like blown snow: large waves, and flakes at their
// rim, once it has run `far`.
float from_glass(vec3 at, vec3 world, float far) {
	vec3 out_of = vec3(max(abs(at.x - mouth.x) - mouth.z, 0.0), max(at.y - mouth.y - mouth.w, 0.0) + max(mouth.y - at.y, 0.0), at.z);
	if (light_from.w > 0.0) {
		out_of = world - light_from.xyz;
	}
	float high = curtain ? 0.0 : max(at.y, 0.0) * 0.36 + max(-at.y, 0.0) * 0.5;
	return length(out_of.xz) * 0.88 + high + (noise31(world * 5.0) * 0.20 + noise31(world * 17.0) * 0.08) * smoothstep(0.0, 0.3, far);
}

// The morning comes out of the glass on all sides, as light does: how far
// behind its edge a point is. `at` is the point seen from the mirror.
float behind_edge(vec3 at, vec3 world) {
	if (front >= pane_reach.z * 1.2) {
		return 9.0;
	}
	return front - from_glass(at, world, front);
}

// A fine, even grain on the screen, for things that come and go.
float grain_at(vec2 p) {
	return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
}

// How fast the morning's edge becomes whole, for one unit of distance.
const float EDGE = 7.0;

// Where she is, seen from the mirror.
uniform vec3 her_now = vec3(0.0, 0.0, -0.22);

// How real the other side is outside the glass. A glass has a size, so only in
// it is the morning whole. Around it the same place is a memory in the mist,
// and it is real where she walks.
// Where she walks all over it, it is never less real than `firm`.
uniform float firm = 0.0;
float made_real(vec3 at) {
	vec3 to = at - her_now;
	return max(firm, 1.0 - smoothstep(0.55, 1.35, length(to * vec3(1.0, to.y < 0.0 ? 2.2 : 0.5, 1.0))));
}

// The ground that she can walk to now, from above: its middles and half sizes
// (x, z). It is real; what she cannot reach stays a memory. `sure` is how much.
uniform vec4 sures[6];
uniform int sure_parts = 0;
uniform float sure = 0.0;
float sure_at(vec3 world) {
	float out_of = 99.0;
	for (int i = 0; i < sure_parts; i++) {
		vec2 off = abs(world.xz - sures[i].xy) - sures[i].zw;
		out_of = min(out_of, max(off.x, off.y));
	}
	return sure * (1.0 - smoothstep(-0.02, 0.10, out_of));
}

// A mirror that slides from one landing to the next. Nothing that it makes moves
// with it: what it made where it stood last stays there until the next has come out
// of the glass, as the first came. Only in the glass itself the reflection is the
// true one, and moves. `turns` is true for the time between two landings.
uniform bool turns = false;
// What a thing is then: 0 this side, 1 the image that was, 2 the one that comes, 3
// the true one in the glass.
uniform int is_now = 0;
// The two places of the mirror, as planes: the way out of the far side, and how far.
uniform vec4 plane_was = vec4(0.0, 0.0, 1.0, 0.0);
uniform vec4 plane_comes = vec4(0.0, 0.0, 1.0, 0.0);
// How far the new one has come out of the glass.
uniform float come = 0.0;
// The ground under her: its middle from above and its half size (x, z). It never
// moves, and `under_her_stays` while the new place has no ground there.
uniform vec4 under_her = vec4(0.0, 0.0, -1.0, -1.0);
uniform float under_her_stays = 0.0;

float past(vec4 plane, vec3 world) {
	return dot(plane.xyz, world) - plane.w;
}

// How far inside the new place a point is.
float come_at(vec3 at, vec3 world) {
	return come <= 0.0 ? -9.0 : come - from_glass(at, world, come);
}

// Which of the four is at a point now.
int seen_now(vec3 at, vec3 world, vec3 eye, vec2 pixel) {
	bool ends = light_from.w > 0.0;
	if (!ends && behind_edge(at, world) * EDGE <= grain_at(pixel)) {
		return 0;
	}
	vec2 off = under_her.zw - abs(world.xz - under_her.xy);
	float inside = min(off.x, off.y);
	if (at.z > 0.0 && inside < 0.0 && !ends && through_glass(world, eye) > 0.0) {
		return 3;
	}
	bool has_come = (inside < 0.0 || under_her_stays * 1.3 - noise31(world * 6.0) * 0.3 <= grain_at(pixel)) && come_at(at, world) * EDGE > grain_at(pixel);
	if (has_come) {
		return past(plane_comes, world) > 0.0 ? 2 : 0;
	}
	return past(plane_was, world) > 0.0 ? 1 : 0;
}

// The same point on the other side of the mirror that stands.
vec3 mirrored(vec4 plane, vec3 world) {
	return world - 2.0 * plane.xyz * past(plane, world);
}

// Once a place has settled, a wave of light runs out from the foot of the glass (x,
// z) on both sides at once: over what the mirror shows, and over its image. `z` is
// how far it is, and `w` how bright.
uniform vec4 echo = vec4(0.0);
float echo_at(vec3 world, bool image) {
	if (echo.w <= 0.0) {
		return 0.0;
	}
	float off = distance(world.xz, echo.xy) - echo.z;
	return echo.w * exp(-off * off * (off > 0.0 ? 60.0 : 7.0)) * sure_at(image ? world : mirrored(plane_comes, world));
}

// The memory thins out toward the end of the mirror's reach.
float thins(vec3 at) {
	vec3 left = pane_reach - vec3(abs(at.xy), at.z);
	return smoothstep(0.0, 0.30, min(min(left.x, left.y), left.z));
}

// Whether a point belongs to the morning: 1 through the glass, 2 outside it.
int in_morning(vec3 world, vec3 eye, vec2 pixel) {
	bool window = through_glass(world, eye) > 0.0;
	if (in_glass) {
		return window ? 1 : 0;
	}
	vec3 at = at_pane(world);
	if (turns) {
		return seen_now(at, world, eye, pixel) != is_now ? 0 : (is_now == 3 ? 1 : 2);
	}
	if (front <= 0.0 || at.z <= 0.0 || at.z > pane_reach.z || !beside(at)) {
		return 0;
	}
	if (window) {
		return 1;
	}
	// Its edge is soft, and so is the end of the mirror's reach.
	return min(thins(at), behind_edge(at, world) * EDGE) > grain_at(pixel) ? 2 : 0;
}

// The same for a thing on her side: it gives way where the morning comes.
bool taken(vec3 world, vec3 eye, vec2 pixel) {
	if (in_glass) {
		return through_glass(world, eye) > 0.0;
	}
	vec3 at = at_pane(world);
	if (turns) {
		return seen_now(at, world, eye, pixel) != 0;
	}
	return front > 0.0 && at.z > 0.0 && at.z <= pane_reach.z && beside(at)
		&& (through_glass(world, eye) > 0.0 || behind_edge(at, world) * EDGE > grain_at(pixel));
}

// How much a ray from `from` toward `way` is stopped by the figure. `soft` is
// how fast the shadow widens. Her coat and her head are two round shapes.
float figure_shade(vec3 from, vec3 way, float limit, float soft) {
	float shade = 0.0;
	for (int part = 0; part < 3; part++) {
		vec3 middle = figure.xyz + vec3(0.0, figure.w * (part == 0 ? 0.80 : (part == 1 ? 0.45 : 0.16)), 0.0);
		float size = figure.w * (part == 0 ? 0.165 : (part == 1 ? 0.150 : 0.085));
		vec3 to = middle - from;
		float along = clamp(dot(to, way), 0.0, limit);
		// She is taller than she is wide.
		vec3 miss = to - way * along;
		miss.y *= part == 1 ? 0.72 : 0.95;
		float blur = 0.02 + along * soft;
		shade = max(shade, (1.0 - smoothstep(size - blur, size + blur, length(miss))) * smoothstep(0.0, 0.05, along));
	}
	return shade;
}

// The soft dark under her.
float contact(vec3 world) {
	vec3 to = world - figure.xyz;
	float d = dot(to.xz, to.xz);
	return min(0.70 * exp(-d * d / 0.00022) + 0.42 * exp(-d / 0.034), 1.0) * exp(-abs(to.y) * 9.0);
}

// The light that the open mirror gives to her side: what a lit window of its
// size gives to a surface. It is strongest at the foot of the glass, falls off
// with the distance, and spreads to the sides.
float spill(vec3 at, vec3 normal_at_pane) {
	if (at.z > 0.0) {
		return 0.0;
	}
	float z = max(-at.z, 0.015);
	float over = glass.y - at.y, under = min(at.y, 0.0);
	vec2 side = vec2(glass.x - at.x, glass.x + at.x);
	float wide = 0.5 * (side.x / length(vec2(side.x, z)) + side.y / length(vec2(side.y, z)));
	float up = 0.5 * (z / length(vec2(under, z)) - z / length(vec2(over, z)));
	float toward = 0.5 * (over / length(vec2(over, z)) + at.y / length(vec2(at.y, z)));
	vec2 light = vec2(max(up, 0.0), max(toward, 0.0));
	return open * max(wide, 0.0) * (max(dot(normal_at_pane.yz, light), 0.0) + 0.10 * length(light));
}
