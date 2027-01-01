// The doorway, as `art_sources/stones/door.py` cuts it, and how far it has woken.
const float DOOR_WIDE = 0.275, DOOR_SPRING = 1.10, DOOR_ROUND = 0.92;
// 0: nobody there. 1: she stands before it.
uniform float woken = 0.0;
uniform float door_time = 0.0;

// How far a point of its face (across, up) is from the doorway.
float from_door(vec2 at) {
	return length(vec2(at.x, max(at.y - DOOR_SPRING, 0.0) * DOOR_ROUND)) - DOOR_WIDE;
}
