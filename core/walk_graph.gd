class_name WalkGraph
extends RefCounted

const Geometry := preload("res://core/world_geometry.gd")
const Queries := preload("res://core/solid_queries.gd")
const STEP := 0.25
const EDGE_OFFSETS: Array[Vector3i] = [
	Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(1, 0, 1), Vector3i(1, 0, -1),
]
## Where she can walk. A mirror change needs a new one, and it is much the
## longest work of the change (up to 40 ms), so it is made on another thread.
## Whoever asks for it gets the finished one: nothing sees half a graph.
var graph: AStar3D:
	get:
		_finish()
		return _made.graph
var solids: Array[Dictionary] = []
var _made := Work.new()
var _task := -1

func rebuild(world: Array[Dictionary]) -> void:
	_made.dropped = true
	_finish()
	solids = world
	_made = Work.new()
	_made.solids = world
	_task = WorkerThreadPool.add_task(_made.make, true, "Where she can walk")

## Whether the graph can be asked now, without waiting for it.
func ready() -> bool:
	return _task < 0 or WorkerThreadPool.is_task_completed(_task)

func _finish() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _task >= 0:
		_made.dropped = true
		WorkerThreadPool.wait_for_task_completion(_task)

class Work extends RefCounted:
	var graph := AStar3D.new()
	var solids: Array[Dictionary] = []
	var ids: Dictionary = {}
	## Set when the world changed again before this was ready.
	var dropped := false

	func make() -> void:
		var columns: Dictionary = {}
		var polygon_world := Geometry.has_polygons(solids)
		for solid: Dictionary in solids:
			var bounds: AABB = solid["bounds"]
			for x: int in range(ceili(bounds.position.x / STEP), floori(bounds.end.x / STEP) + 1):
				if dropped:
					return
				for z: int in range(ceili(bounds.position.z / STEP), floori(bounds.end.z / STEP) + 1):
					var candidates: Array = Queries.floor_points(x * STEP, z * STEP, [solid], solids) if polygon_world else [Vector3(x * STEP, bounds.end.y, z * STEP)]
					for point: Vector3 in candidates:
						var key := Vector3i(roundi(point.x / STEP), roundi(point.y * 1000), roundi(point.z / STEP))
						if ids.has(key) or not Geometry.walkable(point, solids):
							continue
						var id := graph.get_available_point_id()
						ids[key] = id
						graph.add_point(id, point)
						var column := Vector2i(x, z)
						if not columns.has(column):
							columns[column] = []
						columns[column].append(id)
		for key: Vector3i in ids:
			if dropped:
				return
			var id: int = ids[key]
			for offset: Vector3i in EDGE_OFFSETS:
				for other: int in columns.get(Vector2i(key.x + offset.x, key.z + offset.z), []):
					if Geometry.clear_segment(graph.get_point_position(id), graph.get_point_position(other), solids):
						graph.connect_points(id, other)

func route(start: Vector3, target: Vector3) -> PackedVector3Array:
	if Geometry.clear_segment(start, target, solids):
		return _surface_route(PackedVector3Array([start, target]))
	if graph.get_point_count() == 0:
		return PackedVector3Array()
	var from := _closest_visible(start)
	var to := _closest_visible(target)
	if from < 0 or to < 0:
		return PackedVector3Array()
	var path := graph.get_point_path(from, to)
	if path.is_empty():
		return PackedVector3Array()
	path.insert(0, start)
	path.append(target)
	return _surface_route(_simplify(path))

## The walkable point nearest to `target`, no further than her own width from
## it. A tap near an edge or a wall is not a place she can stand on, because
## her feet need room; it means the nearest place that is.
func nearest_walkable(target: Vector3, reach := Geometry.RADIUS * 1.6) -> Vector3:
	if Geometry.walkable(target, solids):
		return target
	for ring: int in range(1, 7):
		var best := target
		var best_distance := INF
		for step: int in 16:
			var offset := Vector2.from_angle(TAU * step / 16.0) * reach * ring / 6.0
			for point: Vector3 in Queries.floor_points(target.x + offset.x, target.z + offset.y, solids):
				var distance := point.distance_to(target)
				if distance < best_distance and absf(point.y - target.y) <= reach and Geometry.walkable(point, solids):
					best = point
					best_distance = distance
		if best_distance < INF:
			return best
	return target

func _closest_visible(point: Vector3) -> int:
	var near: Array[Vector2] = []
	for id: int in graph.get_point_ids():
		near.append(Vector2(point.distance_squared_to(graph.get_point_position(id)), id))
	# The nearest first, and of two that are as near the older one.
	near.sort()
	for one: Vector2 in near:
		if Geometry.clear_segment(point, graph.get_point_position(int(one.y)), solids):
			return int(one.y)
	return -1

func _simplify(path: PackedVector3Array) -> PackedVector3Array:
	var result := PackedVector3Array()
	var index := 0
	result.append(path[index])
	while index < path.size() - 1:
		var next := path.size() - 1
		while next > index + 1 and not Geometry.clear_segment(path[index], path[next], solids):
			next -= 1
		result.append(path[next])
		index = next
	return result

func _surface_route(path: PackedVector3Array) -> PackedVector3Array:
	if not Geometry.has_polygons(solids):
		return path
	var result := PackedVector3Array()
	for index: int in range(path.size()-1):
		var segment := Queries.surface_path(path[index], path[index+1], solids)
		if segment.is_empty():
			return PackedVector3Array()
		if not result.is_empty():
			segment.remove_at(0)
		result.append_array(segment)
	return result
