// The lines of the lake. They lie round the land and lap slowly outward. They do not come from the
// ice: where it looks, its morning only lies on them, and turns the dark water to rose and peach.
//
// The water behind the glass is the water before it, turned over, as the land there is: round an
// image the lines, their width and the light on them are those round the land that it shows, and
// move as they do. Everything here is asked at the point before the glass (`q`). Only real land
// that stands behind the glass, and the sides of the mirror, change something.

// How far the water is from the land, in places (`art_sources/stones/land.py far`).
uniform sampler2D far_land : filter_linear, repeat_disable, hint_default_white;
uniform vec4 far_at = vec4(0.0, 0.0, 1.0, 1.0);
// Where the mirror was a moment ago, for what the water has not followed yet.
uniform mat4 to_pane_late = mat4(1.0);
uniform mat4 from_pane_late = mat4(1.0);
// How long ago the mirror came to rest, in seconds.
uniform float rested = 99.0;
// So far from the middle of the glass the mirror changes nothing, and so far from the land the lake
// has no lines. Nearly all the picture is such water, so it must not pay for the rest.
const float WIDE = 2.05;
const float OPEN_LAKE = 6.0;

float soft_min(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}

// How far it is to what is inside both, round at its corners as the gold land is there
// (`in_both` in set.gdshaderinc), so that the lines go round it and make no point.
float both(float a, float b) {
	const float ROUND = 0.28;
	vec2 q = vec2(a, b) + ROUND;
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - ROUND;
}

// How far it is to where the mirror sees or shows on one side of it (`ahead` goes away from it).
float to_window(float across, float ahead) {
	const float CORNER_ = 0.46;
	vec2 q = vec2(abs(across) - (1.0 - CORNER_), ahead - (deep - CORNER_));
	return both(length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - CORNER_ + 0.06, -ahead - 0.20);
}

float from_land(vec2 p) {
	vec2 uv = (p - far_at.xy) / far_at.zw;
	vec2 out_ = max(abs(uv - 0.5) - 0.5, vec2(0.0)) * far_at.zw;
	return textureLod(far_land, uv, 0.0).r + length(out_);
}

// How far it is to what an image shows here (`land_`: how far the land before the glass is from `q`).
float shown_from(float land_, vec3 at) {
	return both(land_, to_window(at.x, abs(at.z)));
}

// How far it is to the image itself: real land takes something away from it.
float image_from(float land_, float real_, vec3 at) {
	return both(shown_from(land_, at), mix(-1.0, CRACK, smoothstep(-0.05, 0.30, at.z)) - real_);
}

// What lies under the lake makes no shore there.
float sunk_near(vec2 q) {
	vec2 a = floor(q) + 0.001, part = smoothstep(0.0, 1.0, fract(q));
	return mix(mix(sunk_at(a), sunk_at(a + vec2(1.0, 0.0)), part.x), mix(sunk_at(a + vec2(0.0, 1.0)), sunk_at(a + vec2(1.0)), part.x), part.y);
}

// A point that the water has not yet carried along with the mirror.
vec2 late(vec3 at) {
	return (from_pane_late * vec4(at, 1.0)).xz;
}

// The point that has the lines of this one, how far the shore is that they run round, how much of
// this water is that of the image, and how much of the lines is left here.
struct Water {
	vec2 q;
	float shore;
	float image;
	float left;
	float sunk;
	// How far the real land is from this point, and from the one that it shows.
	float real_;
	float land_;
};

// `alone`: as the glass shows it, with no land that stands behind it.
Water water_at(vec3 spot, vec3 at, bool alone) {
	float real_ = alone ? 99.0 : from_land(spot.xz);
	// By the ice the water comes a little after it.
	float by_ice = 0.35 * exp(-dot(at.xz, at.xz) * 0.25);
	if (at.z <= 0.0 && !alone) {
		return Water(mix(spot.xz, late(at), by_ice), real_, 0.0, 1.0, 0.0, real_, real_);
	}
	vec2 q = behind_glass(spot).xz;
	float land_ = from_land(q);
	// The farther a line is from its shore the later it comes after it, and then it is calm again.
	vec3 was = (to_pane_late * vec4(spot, 1.0)).xyz;
	vec2 q_was = (from_pane_late * vec4(was.xy, -was.z, 1.0)).xz;
	float after = 0.55 * smoothstep(0.02, 1.3, land_) * smoothstep(0.0, 0.5, at.z);
	// It is the water of the image as long as what is nearest is shown. Past the sides of the mirror
	// the lines run on a little along the land that it does not see, and are lost.
	float past = shown_from(land_, at) - max(land_, 0.0);
	float image_ = alone ? 1.0 : smoothstep(0.75, 0.25, past) * smoothstep(0.0, 0.45, at.z * 1.3 - abs(at.x) + 1.05);
	if (image_ <= 0.0 && abs(at.x) > WIDE && wave.w <= 0.0) {
		// Most of the lake behind the glass shows nothing: it is only the water before it.
		return Water(mix(mix(q, q_was, after), late(vec3(at.xy, -at.z)), by_ice), real_, 0.0, 1.0, 0.0, real_, land_);
	}
	float sunk = sunk_near(q);
	float laps = from_land(mix(q, q_was, after)) + 0.9 * sunk;
	float with_real = alone ? laps : soft_min(real_, max(laps, land_ < 0.0 ? 0.05 * smoothstep(0.02, 0.10, past) : -1.0), 0.30 * smoothstep(0.0, 0.5, at.z));
	// Between the two waters a line of one is none of the other: it is gone before it would turn.
	float between = smoothstep(0.012, 0.080, min(image_, 1.0 - image_) * abs(with_real - real_));
	// Where only the mirror ends is no shore, and no line along it.
	float over_unseen = smoothstep(-0.10, -0.02, past) * (1.0 - smoothstep(0.09, 0.20, land_)) * smoothstep(0.0, 0.20, image_);
	// Each line is lost at another length, so their ends are no row.
	float ends = mix(0.20, 0.58, smoothstep(0.30, 0.70, textureLod(noises, q * 0.42 + 0.3, 0.0).y));
	Water here_;
	here_.q = mix(mix(q, q_was, after), late(vec3(at.xy, -at.z)), by_ice);
	here_.shore = mix(real_, with_real, image_);
	here_.image = image_;
	here_.left = (1.0 - between) * (1.0 - over_unseen) * mix(1.0, pow(smoothstep(ends * 1.25, 0.0, past), 2.4), image_);
	here_.sunk = sunk;
	here_.real_ = real_;
	here_.land_ = land_;
	return here_;
}

// Far from the land the lines loosen into wide turns, as ink on water does after a breath.
vec3 turns_at(vec2 p, float t) {
	vec2 a = p + 0.85 * vec2(sin(p.y * 0.83 + t * 0.11 + 0.7), sin(p.x * 0.71 - t * 0.09 + 2.1));
	vec2 b = a + 0.38 * vec2(sin(a.y * 1.90 - t * 0.16), sin(a.x * 1.63 + t * 0.14 + 1.3));
	return vec3(0.62 * sin(dot(b, vec2(0.62, 1.05)) + t * 0.07) + 0.38 * sin(dot(b, vec2(-1.55, 0.78)) + 1.7), textureLod(noises, p * 0.075 + b * 0.022 + vec2(t * 0.0030, t * 0.0042), 1.0).z, 0.0);
}

// Waves come in sets: one brightens at the shore, runs out through the lines and is lost, here sooner
// and there later. When the mirror comes to rest one goes out from the land and its image at once.
float sets_at(float far, float brush, float day, float t) {
	float runs = log(1.0 + far * 2.6);
	float one = 0.5 + 0.5 * sin(runs * 2.6 - t * 0.55 + brush * 9.0);
	float off = far - rested * 1.15;
	return mix(0.62, 1.30, one * one) + day * 1.1 * exp(-off * off * (off > 0.0 ? 30.0 : 5.0)) * exp(-rested * 1.3) * smoothstep(0.0, 0.10, rested);
}

// The line, the swell under it, the side of it (-1 to 1), and how much of it there is here.
vec4 lines_at(vec3 spot, Water here_, float t, float day) {
	vec3 own_ = here_.image > 0.0 ? turns_at(here_.q, t) : vec3(0.0);
	if (here_.image < 1.0) {
		own_ = mix(turns_at(here_.image > 0.0 ? spot.xz : here_.q, t), own_, here_.image);
	}
	float turns = own_.x, shore = here_.shore;
	float far = max(shore, 0.0);
	float loose = smoothstep(0.05, 1.3, far);
	float f = 4.6 * log(1.0 + far * 2.6) * (1.0 - 0.30 * loose) + turns * (0.09 + 1.15 * loose) - t * 0.13;
	// How fast it changes over the water, so that a line is as thick as it should be, and never a patch.
	vec2 x = dFdx(spot.xz), y = dFdy(spot.xz), d = vec2(dFdx(f), dFdy(f));
	float area = x.x * y.y - x.y * y.x;
	float steep = length(vec2(d.x * y.y - d.y * x.y, d.y * x.x - d.x * y.x)) / max(abs(area), 1e-9);
	float off = abs(fract(f) - 0.5), held_steep = clamp(steep, 0.35, 40.0);
	float dot_ = clamp(length(d) / held_steep, 0.0005, 0.08);
	// One brush: broad here, a hair there, and gone for a while.
	float brush = own_.y;
	float thick = mix(0.005, 0.021, smoothstep(0.36, 0.72, brush)) * mix(0.8, 1.15, day);
	// Lines that stand too close for the picture become one tone.
	float clear_ = smoothstep(0.55, 0.22, length(d)) * here_.left;
	float line = smoothstep(thick + dot_, max(thick - dot_, 0.0), off / held_steep) * smoothstep(0.34 - 0.16 * day, 0.54 - 0.16 * day, brush) * smoothstep(0.45, 1.1, steep) * clear_;
	line *= sets_at(far, brush, day, t);
	return vec4(line, smoothstep(0.50, 0.0, off) * clear_, sin(6.2832 * fract(f)) * clear_, exp(-far * 0.95) * smoothstep(-0.02, 0.06, shore));
}

// How much it is only the mirror that ends here, and how far past its line this is.
vec2 beyond_cut(vec3 at) {
	float past = abs(at.x) - 0.94;
	if (at.z <= 0.0 || past > 0.96) {
		return vec2(0.0, past);
	}
	vec2 in_ = (from_pane * vec4(clamp(at.x, -0.80, 0.80), at.y, -at.z, 1.0)).xz;
	return vec2(smoothstep(0.85, 0.30, from_land(in_)) * smoothstep(0.0, 0.10, at.z), past);
}

vec2 runs_at(vec2 p, float slow) {
	vec2 run = vec2(dot(p, vec2(0.7071, -0.7071)), dot(p, vec2(0.7071)));
	run.y += (textureLod(noises, run * vec2(0.075, 0.05) + 0.2, 0.0).w - 0.5) * 1.5 + (slow - 0.5) * 1.2;
	return run;
}

// `cut_`: from `beyond_cut`. `gold`: how much of an image shows in the water here.
vec3 lake(vec3 seen, vec3 at, vec3 spot, vec2 cut_, float gold, float t, vec3 pale) {
	Water here_ = water_at(spot, at, false);
	if (here_.shore > OPEN_LAKE && abs(at.x) > WIDE && wave.w <= 0.0) {
		// So far out the lines have faded to less than the eye can tell, and the morning is not here.
		return seen;
	}
	bool behind_ = at.z > 0.0;
	// The morning is as the lines are: the same round what is seen and round what is shown.
	vec3 q3 = behind_ ? behind_glass(spot) : spot;
	float land_ = here_.land_;
	float shown = shown_from(land_, at) + 0.6 * here_.sunk;
	float shore = behind_ ? soft_min(here_.real_, image_from(land_, here_.real_, at) + 1.2 * here_.sunk, 0.30 * smoothstep(0.0, 0.5, at.z)) : here_.real_;
	// It lies there like warm water round a spring, and thins out between them. It wanders, so it
	// never has the straight sides of a beam.
	float drifts = 0.0, day = 0.0;
	if (abs(at.x) < WIDE) {
	vec2 q = q3.xz + 0.30 * vec2(sin(q3.z * 1.7 + t * 0.10), sin(q3.x * 1.5 - t * 0.08 + 1.0));
	drifts = (textureLod(noises, q * 0.11 + vec2(t * 0.005, -t * 0.003), 0.0).x - 0.5) * 0.85 + (textureLod(noises, q * 0.31 - t * 0.005, 0.0).z - 0.5) * 0.26;
	float near = exp(-max(shown, 0.0) * 1.65);
	day = smoothstep(-0.38, 0.46, looks(at, 1.0) + drifts + 0.16 * near - 0.08) * clamp(0.17 * smoothstep(2.4, 0.8, shown) + 0.93 * near, 0.0, 1.0);
	}
	// A wave of light has no body of its own: it runs along the shores through the lines, here
	// sooner and there later, and never as a ring over the open lake.
	float glows = 0.0;
	if (wave.w > 0.0) {
	float comes = distance(spot.xz, wave.xy) + 2.6 * (textureLod(noises, spot.xz * 0.055 + 0.4, 1.0).y - 0.5) - wave.z;
	glows = wave.w * exp(-comes * comes * (comes > 0.0 ? 5.0 : 0.9)) * exp(-max(shore, 0.0) * 1.5);
	}
	// Where only the mirror ends, the morning lies a little over the line, and up to the foot of the
	// cut, which stands a little inside it.
	cut_.x *= 1.0 - smoothstep(0.0, 0.6, here_.sunk);
	float past = cut_.y;
	float runs_on = cut_.x * smoothstep(-0.10, 0.10, past) * smoothstep(0.50, 0.20, past) * smoothstep(0.90, 0.35, land_);
	float over_ = cut_.x * smoothstep(0.40, -0.10, land_);
	day = max(day, over_ * exp(-max(past, 0.0) * max(past, 0.0) * 11.0) * clamp(0.60 + 1.1 * drifts, 0.0, 0.80));
	day = max(day, cut_.x * smoothstep(-0.55, -0.05, past) * smoothstep(0.60, 0.05, past) * smoothstep(0.02, 0.10, land_) * exp(-max(land_, 0.0) * 2.2) * 0.55);
	vec4 one = lines_at(spot, here_, t, max(max(day, glows * 0.9), runs_on * 0.85));
	float open_ = smoothstep(-0.02, 0.05, shore) * (1.0 - 0.6 * gold);
	open_ = max(open_, cut_.x * smoothstep(-0.30, -0.16, past) * smoothstep(0.6, 0.2, past) * 0.9);
	float much = day * open_, dusk = one.w * open_ * (1.0 - day);
	// Light wanders over them.
	vec2 wanders = here_.image > 0.5 ? q3.xz : spot.xz;
	float gleam = one.x > 0.0 ? pow(smoothstep(0.40, 0.80, textureLod(noises, wanders * 0.15 + vec2(t * 0.022, t * 0.014), 0.0).x), 1.6) : 0.0;
	seen += vec3(1.0, 0.76, 0.56) * one.x * runs_on * open_ * (1.0 - day) * 0.46;
	// At dusk they are only a breath of the sky.
	seen *= 1.0 - 0.10 * one.z * dusk;
	seen += pale * (one.x * (0.16 + 0.34 * gleam) + 0.03 * one.y) * dusk;
	seen += mix(vec3(1.00, 0.70, 0.44), DOOR_PALE, wave_pale) * glows * open_ * (1.0 - 0.6 * day) * (one.x * (0.42 + 0.50 * gleam) + 0.030 * (0.4 + one.y));
	if (much <= 0.0005) {
		return seen;
	}
	// The sky of the morning: peach by the land, and through rose and violet into the dusk.
	vec2 s = (runs_at(q3.xz, 0.5) + vec2(0.25 * sin(dot(q3.xz, vec2(0.9, -0.6)) + t * 0.3), one.z * 0.16)) * vec2(0.070, 0.150) + vec2(t * 0.0016, 0.31);
	float warm = clamp(day * 1.15 + (textureLod(noises, s, 1.0).x * 0.7 + textureLod(noises, s * 2.1, 1.0).z * 0.3 - 0.5) * 0.75, 0.0, 1.0);
	vec3 sky = mix(vec3(0.140, 0.150, 0.290), vec3(0.430, 0.270, 0.390), smoothstep(0.05, 0.45, warm));
	sky = mix(sky, vec3(0.930, 0.540, 0.415), smoothstep(0.38, 0.80, warm));
	sky = mix(sky, vec3(1.060, 0.735, 0.520), smoothstep(0.80, 1.08, warm));
	seen = mix(seen, sky * (0.86 + 0.15 * one.z), much * 0.76);
	return seen + vec3(1.0, 0.82, 0.60) * one.x * (0.34 + 0.70 * gleam) * mix(0.55, 1.0, one.w) * much * (1.0 + 0.3 * held);
}
