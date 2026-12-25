class_name MirrorTargets
extends RefCounted
const Rules := preload("res://core/mirror_state.gd")
const GUIDE_RADIUS := 2.0

## Pure target selection. Display interpolation never changes committed physics.

static func step(value: float, current: float, increment: float) -> float:
	if increment <= 0.0:
		return value
	if absf(value - current) <= increment * 0.6:
		return current
	return snappedf(value, increment)

## The stop under a slide on one axis (`Rules.stops`). `current` is the stop it
## has now, and it keeps that a little past the middle between two stops.
## `origin` is where the slide began: that place is a stop too, also when a
## turn left the mirror between two stops.
static func slide_stop(value: float, current: float, origin: float, stop: Vector2, limit: Vector2) -> float:
	var between := not Rules.on_stop(origin, stop)
	if absf(value - current) <= (0.3 if between and is_equal_approx(current, origin) else stop.x * 0.5 + 0.05):
		return current
	if between and absf(value - origin) < 0.2:
		return origin
	return clampf(Rules.nearest_stop(value, stop), limit.x, limit.y)

static func interpolate(start: Dictionary, finish: Dictionary, weight: float) -> Dictionary:
	var result := finish.duplicate(true)
	result["pivot"] = (start["pivot"] as Vector3).lerp(finish["pivot"], weight)
	for key: String in ["yaw", "pitch", "width", "height"]:
		result[key] = lerpf(float(start[key]), float(finish[key]), weight)
	return Rules.sync(result)

static func resize_state(origin: Dictionary, key: String, length: float, limits: Dictionary) -> Dictionary:
	var target := Rules.resized(origin, key, length)
	target["pivot"] = Rules.snapped_pivot(target["pivot"], limits)
	return Rules.sync(target)

static func edge_position(state: Dictionary, key: String) -> Vector3:
	var axis := Rules.frame(state).x if key == "width" else Rules.frame(state).y
	return state["pivot"] + axis * float(state[key]) * 0.5

static func spatial_weight(distance: float) -> float:
	return 1.0 - smoothstep(0.0, GUIDE_RADIUS, distance)

static func position_dots(displayed: Vector3, origin: Vector3, limits: Dictionary, vertical: bool) -> Array[Dictionary]:
	var dots: Array[Dictionary] = []
	if vertical:
		for y: float in _steps(displayed.y, float(limits["min"][1]), float(limits["max"][1])):
			_append_dot(dots, Vector3(origin.x,y,origin.z), absf(y-displayed.y))
	else:
		for x: float in _steps(displayed.x, float(limits["min"][0]), float(limits["max"][0])):
			for z: float in _steps(displayed.z, float(limits["min"][2]), float(limits["max"][2])):
				var point := Vector3(x,origin.y,z)
				_append_dot(dots, point, point.distance_to(displayed))
	return dots

static func _steps(centre: float, low: float, high: float) -> Array[float]:
	var result: Array[float] = []
	var first := ceili(maxf(low, centre-GUIDE_RADIUS)*2.0)
	var last := floori(minf(high, centre+GUIDE_RADIUS)*2.0)
	for index: int in range(first,last+1): result.append(float(index)*0.5)
	return result

## The dots of the direct controls: the stops that a slide or a lift from
## `origin` can go to. The place where it began is one of them.
static func stop_dots(displayed: Vector3, origin: Dictionary, limits: Dictionary, vertical: bool) -> Array[Dictionary]:
	var stops := Rules.stops(origin)
	var start: Vector3 = origin["pivot"]
	var places: Array[PackedFloat32Array] = []
	for axis: int in 3:
		var list := PackedFloat32Array([start[axis]])
		if (axis == 1) == vertical:
			var limit := Rules.stop_range(axis, stops[axis], limits)
			var place := maxf(limit.x, Rules.nearest_stop(displayed[axis] - GUIDE_RADIUS, stops[axis]))
			while place <= minf(limit.y, displayed[axis] + GUIDE_RADIUS):
				if not is_equal_approx(place, start[axis]):
					list.append(place)
				place += stops[axis].x
		places.append(list)
	var dots: Array[Dictionary] = []
	for x: float in places[0]:
		for y: float in places[1]:
			for z: float in places[2]:
				var point := Vector3(x, y, z)
				_append_dot(dots, point, point.distance_to(displayed))
	return dots

static func _append_dot(dots: Array[Dictionary], point: Vector3, distance: float) -> void:
	var weight := spatial_weight(distance)
	if weight > 0.0: dots.append({"position":point, "weight":weight})

static func resize_dots(origin: Dictionary, displayed: Dictionary, key: String, limits: Dictionary) -> Array[Dictionary]:
	var dots: Array[Dictionary] = []
	var allowed := Rules.resize_range(origin,key,limits)
	if not is_finite(allowed.x): return dots
	var reference := edge_position(displayed,key)
	for length: int in range(int(allowed.x),int(allowed.y)+1):
		var point := edge_position(resize_state(origin,key,float(length),limits),key)
		_append_dot(dots,point,point.distance_to(reference))
	return dots

static func rotation_angles(displayed_angle: float, increment: float) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if increment <= 0.0: return result
	# Use the current unwrapped revolution: debug steps need not divide 360 degrees.
	var first := ceili((displayed_angle-PI)/increment)
	var last := floori((displayed_angle+PI)/increment)
	for index: int in range(first,last+1):
		var angle := index*increment
		var weight := 1.0-smoothstep(0.0,PI,absf(angle-displayed_angle))
		if weight > 0.0: result.append({"angle":angle,"weight":weight})
	return result
