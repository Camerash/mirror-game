// The lines of the lake. They lie round the land, and round its image just the same, and lap
// slowly outward. They do not come from the ice: where it looks, its morning only lies on them,
// and turns the dark water to rose and peach. So the land, its image and the water between
// them read as one thing, and there is no lane of light with an edge.

// How far the water is from the land, in places (`art_sources/stones/land.py far`).
uniform sampler2D far_land : filter_linear, repeat_disable, hint_default_white;
uniform vec4 far_at = vec4(0.0, 0.0, 1.0, 1.0);
// How far the water by the ice is behind it while it moves: along the glass, and in its turn.
uniform vec2 drag = vec2(0.0);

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

// How far it is to any land or image, and how far to what the mirror sees or shows.
vec2 from_shores(vec3 spot, vec3 at) {
	float real_ = from_land(spot.xz);
	float seen_ = both(real_, to_window(at.x, -at.z));
	float image_ = both(from_land(behind_glass(spot).xz), to_window(at.x, at.z));
	return vec2(soft_min(real_, image_, 0.30), soft_min(seen_, image_, 0.30));
}

// The line, the swell under it, the side of it (-1 to 1), and how much of it there is here.
vec4 lines_at(vec3 spot, vec3 at, float t, float shore, float day) {
	vec2 p = spot.xz + drag * 0.35 * exp(-dot(at.xz, at.xz) * 0.25);
	// Far from the land they loosen into wide turns, as ink on water does after a breath.
	vec2 a = p + 0.85 * vec2(sin(p.y * 0.83 + t * 0.11 + 0.7), sin(p.x * 0.71 - t * 0.09 + 2.1));
	vec2 b = a + 0.38 * vec2(sin(a.y * 1.90 - t * 0.16), sin(a.x * 1.63 + t * 0.14 + 1.3));
	float turns = 0.62 * sin(dot(b, vec2(0.62, 1.05)) + t * 0.07) + 0.38 * sin(dot(b, vec2(-1.55, 0.78)) + 1.7);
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
	float brush = textureLod(noises, p * 0.075 + b * 0.022 + vec2(t * 0.0030, t * 0.0042), 1.0).z;
	float wide = mix(0.005, 0.021, smoothstep(0.36, 0.72, brush)) * mix(0.8, 1.15, day);
	// Lines that stand too close for the picture become one tone.
	float clear_ = smoothstep(0.55, 0.22, length(d));
	float line = smoothstep(wide + dot_, max(wide - dot_, 0.0), off / held_steep) * smoothstep(0.34 - 0.16 * day, 0.54 - 0.16 * day, brush) * smoothstep(0.45, 1.1, steep) * clear_;
	return vec4(line, smoothstep(0.50, 0.0, off) * clear_, sin(6.2832 * fract(f)) * clear_, exp(-far * 0.95) * smoothstep(-0.02, 0.06, shore));
}

// `gold`: how much of an image shows in the water here.
vec3 lake(vec3 seen, vec3 at, vec3 spot, vec2 run, float gold, float t, vec3 pale) {
	vec2 shore = from_shores(spot, at);
	// The morning lies round what is seen and what is shown, like warm water round a spring, and
	// thins out between them. It wanders, so it never has the straight sides of a beam.
	vec2 q = spot.xz + 0.30 * vec2(sin(spot.z * 1.7 + t * 0.10), sin(spot.x * 1.5 - t * 0.08 + 1.0));
	float drifts = (textureLod(noises, q * 0.11 + vec2(t * 0.005, -t * 0.003), 0.0).x - 0.5) * 0.85 + (textureLod(noises, q * 0.31 - t * 0.005, 0.0).z - 0.5) * 0.26;
	float near = exp(-max(shore.y, 0.0) * 1.65);
	float day = smoothstep(-0.38, 0.46, looks(at, 1.0) + drifts + 0.16 * near - 0.08) * clamp(0.17 * smoothstep(2.4, 0.8, shore.y) + 0.93 * near, 0.0, 1.0);
	// A wave of light has no body of its own: it runs along the shores through the lines, here
	// sooner and there later, and never as a ring over the open lake.
	float comes = distance(spot.xz, wave.xy) + 2.6 * (textureLod(noises, spot.xz * 0.055 + 0.4, 1.0).y - 0.5) - wave.z;
	float light = wave.w * exp(-comes * comes * (comes > 0.0 ? 5.0 : 0.9)) * exp(-max(shore.x, 0.0) * 1.5);
	vec4 one = lines_at(spot, at, t, shore.x, max(day, light * 0.9));
	float open_ = smoothstep(-0.02, 0.05, shore.x) * (1.0 - 0.6 * gold);
	float much = day * open_, dusk = one.w * open_ * (1.0 - day);
	// Light wanders over them.
	float gleam = pow(smoothstep(0.40, 0.80, textureLod(noises, spot.xz * 0.15 + vec2(t * 0.022, t * 0.014), 0.0).x), 1.6);
	// At dusk they are only a breath of the sky.
	seen *= 1.0 - 0.10 * one.z * dusk;
	seen += pale * (one.x * (0.16 + 0.34 * gleam) + 0.03 * one.y) * dusk;
	seen += mix(vec3(1.00, 0.70, 0.44), DOOR_PALE, wave_pale) * light * open_ * (1.0 - 0.6 * day) * (one.x * (0.42 + 0.50 * gleam) + 0.030 * (0.4 + one.y));
	// The sky of the morning: peach by the land, and through rose and violet into the dusk.
	vec2 s = (run + vec2(0.25 * sin(dot(spot.xz, vec2(0.9, -0.6)) + t * 0.3), one.z * 0.16)) * vec2(0.070, 0.150) + vec2(t * 0.0016, 0.31);
	float warm = clamp(day * 1.15 + (textureLod(noises, s, 1.0).x * 0.7 + textureLod(noises, s * 2.1, 1.0).z * 0.3 - 0.5) * 0.75, 0.0, 1.0);
	vec3 sky = mix(vec3(0.140, 0.150, 0.290), vec3(0.430, 0.270, 0.390), smoothstep(0.05, 0.45, warm));
	sky = mix(sky, vec3(0.930, 0.540, 0.415), smoothstep(0.38, 0.80, warm));
	sky = mix(sky, vec3(1.060, 0.735, 0.520), smoothstep(0.80, 1.08, warm));
	seen = mix(seen, sky * (0.86 + 0.15 * one.z), much * 0.76);
	return seen + vec3(1.0, 0.82, 0.60) * one.x * (0.34 + 0.70 * gleam) * mix(0.55, 1.0, one.w) * much * (1.0 + 0.3 * held);
}
