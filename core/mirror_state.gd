class_name MirrorState
extends RefCounted
## Angles are radians. The panel frame and its selected source side are independent.

static func normal(state: Dictionary) -> Vector3:
	return frame(state).z * float(state.get("source_sign", 1))

## How far the mirror reaches along its normal, on each side: it copies what
## lies this deep behind it and replaces what lies this deep in front (owner,
## 2026-11-19: the cut-away is bounded by the width and height). A 3 x 3
## pane reaches 3. A place can give its mirror another reach (`"reach"`).
# ponytail: the larger side. In the game the pane is always 3 x 3 (owner,
# 2026-11-19: no size control), so the box is a cube; only the classic editor
# (debug) resizes. Decide the rule for an oblong pane if a stage needs one.
static func depth(state: Dictionary) -> float:
	return float(state["reach"]) if state.has("reach") else maxf(float(state.get("width", 3.0)), float(state.get("height", 3.0)))

static func frame(state: Dictionary) -> Basis:
	if state.has("yaw"):
		return Basis(Vector3.UP, float(state["yaw"])) * Basis(Vector3.RIGHT, float(state["pitch"]))
	var facing := Vector3.ZERO
	facing[int(state["axis"])] = float(state["source"])
	var up: Vector3 = state.get("frame_up", Vector3.UP if absf(facing.y) < 0.5 else Vector3.BACK)
	if absf(up.dot(facing)) > 0.5:
		up = Vector3.UP if absf(facing.y) < 0.5 else Vector3.BACK
	return Basis(up.cross(facing), up, facing)

static func normalized(state: Dictionary) -> Dictionary:
	return sync(state.duplicate(true)) if state.has("yaw") else oriented(state, frame(state))

static func oriented(state: Dictionary, orientation: Basis) -> Dictionary:
	var result := state.duplicate(true)
	result["yaw"] = atan2(-orientation.x.z, orientation.x.x)
	result["pitch"] = atan2(-orientation.z.y, orientation.y.y)
	result["source_sign"] = int(state.get("source_sign", 1))
	return sync(result)

static func sync(state: Dictionary) -> Dictionary:
	var facing := normal(state)
	state["axis"] = facing.abs().max_axis_index()
	state["source"] = 1 if facing[int(state["axis"])] >= 0 else -1
	state["frame_up"] = frame(state).y
	state["offset"] = state["pivot"][int(state["axis"])]
	if not horizontal(state):
		state["vertical_axis"] = state["axis"]
		state["vertical_source"] = state["source"]
	return state

static func horizontal(state: Dictionary) -> bool:
	return absf(frame(state).z.y) > 0.99999

static func rotated(state: Dictionary, kind: String, angle: float) -> Dictionary:
	var result := normalized(state)
	var key := "yaw" if kind == "turn" else "pitch"
	result[key] = float(result[key]) + angle
	return sync(result)

static func reversed(state: Dictionary) -> Dictionary:
	var result := normalized(state)
	result["source_sign"] = -int(result["source_sign"])
	return sync(result)

## The same panel turned about its pivot so its copy side faces `direction`,
## a unit grid axis. The selected side is kept, so pointing the opposite way
## is the half turn that exchanges the source and reflected sides. Yaw stays
## in the current revolution, so a display blend turns the short way round.
static func faced(state: Dictionary, direction: Vector3) -> Dictionary:
	var result := normalized(state)
	var side := float(result["source_sign"])
	if absf(direction.y) > 0.5:
		result["pitch"] = -side * signf(direction.y) * PI * 0.5
	else:
		var yaw := atan2(direction.x * side, direction.z * side)
		result["yaw"] = float(result["yaw"]) + wrapf(yaw - float(result["yaw"]), -PI, PI)
		result["pitch"] = 0.0
	return sync(result)

## True when two states give the same world and the same panel: both without
## a panel, or the same pose, side and size with the same enabled state.
static func same(a: Dictionary, b: Dictionary) -> bool:
	if bool(a.get("enabled", false)) != bool(b.get("enabled", false)) or a.has("pivot") != b.has("pivot"):
		return false
	if not a.has("pivot"):
		return true
	return (a["pivot"] as Vector3).is_equal_approx(b["pivot"]) \
		and is_zero_approx(wrapf(float(a.get("yaw", 0.0)) - float(b.get("yaw", 0.0)), -PI, PI)) \
		and is_equal_approx(float(a.get("pitch", 0.0)), float(b.get("pitch", 0.0))) \
		and int(a.get("source_sign", 1)) == int(b.get("source_sign", 1)) \
		and is_equal_approx(float(a.get("width", 3.0)), float(b.get("width", 3.0))) \
		and is_equal_approx(float(a.get("height", 3.0)), float(b.get("height", 3.0)))

static func turn(state: Dictionary, direction: int) -> Dictionary:
	return state.duplicate(true) if horizontal(state) else rotated(state, "turn", signi(direction) * PI * 0.5)

static func tilt(state: Dictionary, direction := 1) -> Dictionary:
	return rotated(state, "tilt", signi(direction) * PI * 0.5)

static func snapped_pivot(pivot: Vector3, limits: Dictionary) -> Vector3:
	for axis: int in 3:
		pivot[axis] = clampf(snappedf(pivot[axis], 0.5), ceilf(float(limits["min"][axis]) * 2) * 0.5, floorf(float(limits["max"][axis]) * 2) * 0.5)
	return pivot

## Where a mirror that faces as `state` does can stop with the direct controls:
## for each axis, the space between two stops (x) and the place of one (y).
## A copy moves only when the mirror moves through its glass, so an upright or
## a flat mirror has half steps on the axis that it faces and whole steps along
## the glass. The ground stones have their middles at half heights: a mirror
## tilted 45 degrees puts their copies on stone places at a whole height only
## from a half place along its facing. At 45 degrees on the ground, whole
## places do that. Turned and tilted 45 degrees, no place does.
static func stops(state: Dictionary) -> Array[Vector2]:
	var facing := normal(state).abs()
	var result: Array[Vector2] = [Vector2(1, 0), Vector2(1, 0), Vector2(1, 0)]
	for axis: int in 3:
		if facing[axis] > 0.999:
			result[axis].x = 0.5
		elif axis != 1 and facing[axis] > 0.001 and facing.y > 0.001 and facing[2 - axis] < 0.001:
			result[axis].y = 0.5
	return result

static func on_stop(value: float, stop: Vector2) -> bool:
	return absf(value - nearest_stop(value, stop)) < 0.001

static func nearest_stop(value: float, stop: Vector2) -> float:
	return roundf((value - stop.y) / stop.x) * stop.x + stop.y

## The stop `count` steps from `value` (down when negative). From a place
## between two stops, the first step goes to the next stop that way.
static func step_from(value: float, count: int, stop: Vector2) -> float:
	if count == 0:
		return value
	var place := (value - stop.y) / stop.x
	var from := roundf(place)
	if not on_stop(value, stop):
		from = floorf(place) if count > 0 else ceilf(place)
	return (from + count) * stop.x + stop.y

## The first and the last stop inside the placement area on `axis`.
static func stop_range(axis: int, stop: Vector2, limits: Dictionary) -> Vector2:
	return Vector2(ceilf((float(limits["min"][axis]) - stop.y) / stop.x - 0.001) * stop.x + stop.y,
		floorf((float(limits["max"][axis]) - stop.y) / stop.x + 0.001) * stop.x + stop.y)

## In a place that is drawn as a whole the mirror can stand only at chosen points
## (`"stands"` in the level's `mirror`), such as the landings of a crossing. Then
## each place where it stands makes a whole shape.
static func has_stands(state: Dictionary) -> bool:
	return not (state.get("stands", []) as Array).is_empty()

static func stands(state: Dictionary) -> Array[Vector3]:
	var result: Array[Vector3] = []
	for at: Array in state.get("stands", []):
		result.append(Vector3(at[0], at[1], at[2]))
	return result

static func nearest_stand(state: Dictionary, point: Vector3) -> Vector3:
	var best := point
	var far := INF
	for at: Vector3 in stands(state):
		if at.distance_squared_to(point) < far - 0.0001:
			far = at.distance_squared_to(point)
			best = at
	return best

## The ways between stands: each pair that lies on one ground axis, side by side.
static func ways(state: Dictionary) -> Array[PackedVector3Array]:
	var all := stands(state)
	var step := INF
	for a: Vector3 in all:
		for b: Vector3 in all:
			if a != b:
				step = minf(step, a.distance_to(b))
	var result: Array[PackedVector3Array] = []
	for i: int in all.size():
		for j: int in range(i + 1, all.size()):
			var to := (all[j] - all[i]).abs()
			if to.length() < step + 0.01 and (to.x < 0.01 or to.z < 0.01):
				result.append(PackedVector3Array([all[i], all[j]]))
	return result

## The place nearest to `point` on those ways. Close to a stand it is the stand.
static func on_way(state: Dictionary, point: Vector3) -> Vector3:
	var best := nearest_stand(state, point)
	var far := INF
	for way: PackedVector3Array in ways(state):
		var at := Geometry3D.get_closest_point_to_segment(point, way[0], way[1])
		if at.distance_squared_to(point) < far:
			far = at.distance_squared_to(point)
			best = at
	var stand := nearest_stand(state, best)
	return stand if best.distance_to(stand) < 0.22 else best

## The stand beside `from` that way along a ground axis, or `from` itself.
static func next_stand(state: Dictionary, from: Vector3, axis: int, way: float) -> Vector3:
	for ends: PackedVector3Array in ways(state):
		for i: int in 2:
			if ends[i].is_equal_approx(from) and (ends[1 - i] - from)[axis] * way > 0.01:
				return ends[1 - i]
	return from

static func resized(state: Dictionary, dimension: String, length: float) -> Dictionary:
	# Derive from the gesture's initial state: the negative edge stays fixed.
	var result := state.duplicate(true)
	var direction := frame(state).x if dimension == "width" else frame(state).y
	result["pivot"] = state["pivot"] + direction * (length - float(state.get(dimension, 3))) * 0.5
	result[dimension] = length
	result["offset"] = result["pivot"][int(result["axis"])]
	return result

static func resize_range(state: Dictionary, dimension: String, limits: Dictionary) -> Vector2:
	var low := INF
	var high := -INF
	for length: int in range(1, 7):
		var pivot: Vector3 = resized(state, dimension, length)["pivot"]
		var valid := true
		for axis: int in 3:
			valid = valid and pivot[axis] >= float(limits["min"][axis]) - 0.0001 and pivot[axis] <= float(limits["max"][axis]) + 0.0001
		if valid:
			low = minf(low, length)
			high = maxf(high, length)
	return Vector2(low, high)
