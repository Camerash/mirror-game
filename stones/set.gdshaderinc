// A stone, a fir or their image (`mirrored`). A real one has the light of the dusk; an image
// has the morning, and it is only there where the mirror sees its stone.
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
// 1 on what she can walk to.
instance uniform float hers = 0.0;

varying vec3 world;
varying vec3 way;
varying vec3 white;
varying vec3 here;
varying vec3 real;
varying flat float gust;

vec4 steps_at(vec2 q) {
	// She has no image, and no more have her steps: on an image are only those made there.
	return texture(prints, vec2(q.x * 0.5 + (mirrored ? 0.5 : 0.0), q.y));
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

void vertex() {
	white = COLOR.rgb;
	float up = clamp(VERTEX.y, 0.0, 1.2);
	VERTEX.xz += sway * up * up;
	here = VERTEX;
	gust = smoothstep(0.35, 0.75, textureLod(noises, vec2(TIME * 0.013, 0.37), 0.0).b);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 at = at_pane(world);
	// The place of this point on the real side, for the steps and the drifts.
	vec3 from = mirrored ? behind_glass(world) : world;
	float cut = 9.0;
	if (world.y < water - 0.02) {
		discard;
	}
	if (mirrored) {
		cut = min(min(1.0 + wide - abs(at.x), at.z + wide), deep + wide - at.z);
		if (cut < 0.0 || stone_at(world.xz, wide)) {
			discard;
		}
	}
	vec3 seen = (mirrored ? mix(texture(light, UV).rgb, texture(light_x, UV).rgb, over_x) : texture(light, UV).rgb) * scale;
	vec3 eye = normalize(CAMERA_POSITION_WORLD - world);
	vec3 up = normalize(way);
	float snow = clamp(white.x * 1.4 - 0.2, 0.0, 1.0);
	float takes = white.z;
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
		seen *= 1.0 - 0.42 * figure_shade(world + up * 0.01, sun, 1.2, 0.20) * clamp(up.y, 0.0, 1.0);
		vec3 body = mix(seen, vec3(dot(seen, vec3(0.30, 0.50, 0.20))), 0.75);
		// The last of the sky along the edges that turn away.
		seen += vec3(0.055, 0.085, 0.140) * pow(1.0 - clamp(dot(up, eye), 0.0, 1.0), 2.5);
		// The glass shines on what it sees.
		float warm = spill(at, normalize((to_pane * vec4(up, 0.0)).xyz)) + in_strip(at, -1.0, 0.09) * (0.03 + 0.05 * held);
		seen += body * morning_color * vec3(1.0, 0.86, 0.68) * warm * mix(7.0, 2.6, snow);
	}
	if (snow > 0.02) {
		// The snow is never smooth: soft drifts of the wind, and its grain.
		vec2 bump = (texture(noises, from.xz * vec2(0.9, 0.42)).rg - 0.5) * 0.30 + (texture(noises, from.xz * 4.3 + here.y).ba - 0.5) * 0.30;
		bump *= mirrored ? 0.35 : 1.0;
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
		// Loose snow runs over it with the wind, in gusts.
		vec2 wind = vec2(from.x * 0.92 + from.z * 0.38, from.z * 0.92 - from.x * 0.38);
		wind.y += (texture(noises, vec2(wind.x * 0.30 - TIME * 0.05, wind.y * 0.22)).r - 0.5) * 0.34;
		float runs = texture(noises, vec2(wind.x * 0.34 - TIME * 0.075, wind.y * 0.95)).r * texture(noises, vec2(wind.x * 0.75 - TIME * 0.17, wind.y * 2.3 + 0.4)).g;
		seen += (mirrored ? vec3(0.95, 0.68, 0.40) : vec3(0.42, 0.52, 0.70)) * smoothstep(0.12, 0.80, runs) * takes * (0.06 + 0.18 * gust);
	}
	seen += morning_color * 0.35 * tap.w * exp(-pow((distance(world, tap.xyz) - (1.0 - tap.w) * 0.32) * 26.0, 2.0));
	// Its foot is wet and goes down into dark water.
	float wet = 1.0 - smoothstep(water + 0.005, water + 0.085, world.y + (noise31(world * 6.0) - 0.5) * 0.05);
	seen = mix(seen, mirrored ? vec3(0.060, 0.032, 0.014) : vec3(0.007, 0.012, 0.021), wet * 0.85);
	if (mirrored) {
		// Where the mirror stops seeing a stone its image is cut, and the cut is light.
		vec3 surface = normalize(cross(dFdx(world), dFdy(world)));
		surface *= sign(dot(surface, eye));
		if (dot(surface, up) < -0.15) {
			seen = vec3(1.00, 0.66, 0.34) * (0.72 + 0.28 * smoothstep(water, 0.05, world.y));
		}
		seen += morning_color * (0.55 * exp(-cut * 34.0) + 0.10 * exp(-cut * 9.0)) * step(0.0, 0.2 - wide);
	}
	float lights = wave_at(world) * hers;
	seen = mix(seen, seen * vec3(1.9, 1.55, 1.15) + vec3(0.110, 0.070, 0.028), lights);
	ALBEDO = film(seen);
}
