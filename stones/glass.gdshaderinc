// The two sides of the mirror. Before it: warm glass, in which its images are seen clearly
// and what only stands behind it is seen through a haze. Behind it: the plain back of a
// mirror, a dark panel with a raised edge.
#include "res://stones/look.gdshaderinc"

// How much of what stands behind the back must be seen (she, or what holds her).
uniform float clear = 0.0;
uniform float haze = 1.0;
uniform float ice_time = 0.0;
varying vec3 world;
varying vec2 on;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	on = VERTEX.xy;
}

// How far inside the arch a point is.
float inside(vec2 p) {
	const float straight = 1.62, top = 0.44, half_ = 0.985;
	if (p.y < straight) {
		return min(half_ - abs(p.x), p.y);
	}
	vec2 q = vec2(p.x, p.y - straight) / vec2(half_, top);
	float k = length(q);
	return k * (1.0 - k) / max(length(q / vec2(half_, top)), 0.001);
}

void fragment() {
	bool front_ = at_pane(CAMERA_POSITION_WORLD).z < 0.0;
	float rim = inside(on);
	float high = clamp(on.y / 2.06, 0.0, 1.0);
	if (front_) {
		// Morning light in the glass, brighter up, with a slow slant that moves with the eye.
		vec3 eye = normalize(CAMERA_POSITION_WORLD - world);
		float slant = on.x * 0.55 + on.y * 0.8 + dot(eye.xz, vec2(0.6, -0.4)) * 1.6;
		float bands = texture(noises, vec2(slant * 0.23 + ice_time * 0.004, 0.31)).x;
		float cloud = texture(noises, on * vec2(0.16, 0.10) + vec2(ice_time * 0.003, 0.0)).y;
		vec3 seen = mix(vec3(0.260, 0.125, 0.070), vec3(0.560, 0.330, 0.190), smoothstep(0.0, 1.0, high * 0.85 + (cloud - 0.5) * 0.5));
		seen += morning_color * vec3(0.9, 0.75, 0.6) * smoothstep(0.52, 0.80, bands) * 0.20;
		seen += morning_color * exp(-rim * 16.0) * 0.30;
		seen *= 1.0 + 0.25 * held;
		ALBEDO = film(seen);
		ALPHA = clamp(mix(0.40, 0.66, high) * haze + exp(-rim * 22.0) * 0.3, 0.0, 0.92);
	} else {
		// Old boards painted dark, a raised moulding, and the last sky on them.
		float line = abs(rim - 0.155);
		float raised = smoothstep(0.045, 0.030, line);
		float shade = smoothstep(0.030, 0.0, abs(rim - 0.205)) * 0.45 + smoothstep(0.10, 0.0, rim) * 0.4;
		float board = fract(on.x * 2.03 + 0.5);
		float gap = smoothstep(0.018, 0.0, min(board, 1.0 - board)) * step(0.17, rim);
		float grain = texture(noises, vec2(on.x * 2.6 + floor(on.x * 2.03 + 0.5) * 0.37, on.y * 0.11)).x;
		vec3 seen = mix(vec3(0.020, 0.028, 0.050), vec3(0.046, 0.064, 0.112), high) * (0.86 + 0.28 * grain);
		seen *= 1.0 - 0.45 * gap;
		seen = mix(seen, vec3(0.085, 0.110, 0.172) * (0.75 + 0.5 * high), raised * 0.80);
		seen *= 1.0 - shade * 0.55;
		// A thread of the light on its other side comes round the edge.
		seen += morning_color * exp(-rim * 60.0) * 0.16 * (1.0 + 2.0 * held);
		ALBEDO = film(seen);
		ALPHA = mix(0.97, 0.60, clear * smoothstep(0.02, 0.12, rim));
	}
}
