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
	return glint.w * clamp(dot(normal, to / max(far, 0.001)) * 0.7 + 0.3, 0.0, 1.0) * 0.045 / (0.030 + far * far) * exp(-far * far * 1.7);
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

// The morning comes out of the glass with a soft, uneven edge.
float edge_of(vec3 world) {
	float moving = 1.0 - step(pane_reach.z, front);
	return front - noise31(world * 6.0) * 0.16 * smoothstep(0.0, 0.2, front) * moving;
}

bool beside(vec3 at) {
	return abs(at.x) <= pane_reach.x && abs(at.y) <= pane_reach.y;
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
	return (0.72 * exp(-d * d / 0.00009) + 0.28 * exp(-d / 0.030)) * exp(-abs(to.y) * 9.0);
}

// The light that the open mirror gives to her side: strongest at its foot.
float spill(vec3 at, vec3 normal_at_pane) {
	if (at.z > 0.0) {
		return 0.0;
	}
	vec3 middle = vec3(clamp(at.x, -glass.x, glass.x) * 0.7, clamp(at.y + 0.35, 0.15, glass.y * 0.8), 0.0);
	vec3 way = middle - at;
	float far = length(way);
	way /= max(far, 0.001);
	float facing = clamp(dot(normal_at_pane, way) * 0.75 + 0.25, 0.0, 1.0);
	return open * facing * clamp(way.z * 1.25, 0.0, 1.0) / (0.30 + far * far * 1.5);
}
