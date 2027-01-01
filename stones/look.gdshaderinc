// What the shaders of the stones share. `to_pane` (two_lights.gdshaderinc) takes a
// world point to the mirror: x along the glass, y up, z out behind it, where its
// images stand. What it sees lies at negative z.
#include "res://world/two_lights.gdshaderinc"

// One dot for each place of the stage: 1 where a real stone stands.
uniform sampler2D cells : hint_default_black, filter_linear, repeat_disable;
// The corner (x, z) of that picture, and its size in places.
uniform vec4 cells_at = vec4(0.0, 0.0, 1.0, 1.0);
// The way back from `to_pane`.
uniform mat4 from_pane = mat4(1.0);
// How far the mirror sees.
uniform float deep = 24.0;
// 1 while the mirror is held or moves.
uniform float held = 0.0;
// 1 while the mirror is on its way, 0 when it has come to rest.
uniform float apart = 0.0;
// An image has the exact outline of the land that it shows, moving or not. Only real land takes
// something away from it, and this much water stays between them.
const float CRACK = 0.07;
// How far the image of each piece of land lies under the lake: 1 when real land leaves almost no
// room for it. `pieces` has the number of the piece that is nearest to each place, as `cells`.
uniform float sinks[16];
// How much of the snow under a fir or a door of each piece is open.
uniform float bare[16];
uniform sampler2D pieces : hint_default_black, filter_nearest, repeat_disable;
// A wave of light over what she can now walk to: where from (x, z), how far, how bright.
uniform vec4 wave = vec4(0.0);
// 0: it has the light of the morning. 1: it has that of the door.
uniform float wave_pale = 0.0;
const vec3 DOOR_PALE = vec3(0.780, 0.930, 0.980);

float sunk_at(vec2 from) {
	return sinks[int(textureLod(pieces, (from - cells_at.xy) / cells_at.zw, 0.0).r * 255.0 + 0.5) & 15];
}

float stone_near(vec2 at) {
	return texture(cells, (at - cells_at.xy) / cells_at.zw).r;
}

// Whether a real stone has the place of a point, but for `slack` at its edge.
bool stone_at(vec2 at, float slack) {
	vec2 cell = floor(at + 0.5), off = abs(at - cell);
	return max(off.x, off.y) < 0.5 - slack && texelFetch(cells, ivec2(cell - cells_at.xy - 0.5 + 0.5), 0).r > 0.5;
}

vec3 behind_glass(vec3 world) {
	vec3 at = at_pane(world);
	return (from_pane * vec4(at.xy, -at.z, 1.0)).xyz;
}

// How far inside what the mirror sees, and where its images can stand, a point is; its
// corners are round by `round_`.
float looks(vec3 at, float round_) {
	vec2 q = vec2(abs(at.x) - (1.0 - round_), abs(at.z) - (deep - round_));
	return round_ - length(max(q, vec2(0.0))) - min(max(q.x, q.y), 0.0);
}

// 1 on what the glass sees (`side` -1) or where its images can stand (`side` 1).
float in_strip(vec3 at, float side, float soft) {
	float z = at.z * side;
	return smoothstep(-soft, soft, 1.0 - abs(at.x)) * smoothstep(-soft, soft, z) * smoothstep(-soft * 3.0, soft * 3.0, deep - z);
}

float wave_at(vec3 world) {
	if (wave.w <= 0.0) {
		return 0.0;
	}
	float off = distance(world.xz, wave.xy) - wave.z;
	return wave.w * exp(-off * off * (off > 0.0 ? 40.0 : 5.0));
}
