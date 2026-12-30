class_name StoneEye
extends Camera3D
## The view of the stones: 45 degrees to them, 30 degrees down, through the game's
## lens. It stands on one of four sides and turns freely between them. The stage has
## one size from every side, so a turn never zooms.

const DOWN := PI / 6.0
const LENS := 30.0
## How fast it comes to rest on a side.
const SETTLES := 11.0

## Where it is, in quarters. It goes on past 4 and below 0.
var view := 0.0
## The side it goes to, or NAN while a finger holds it.
var side := 0.0

var _middles: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _far := 20.0


func _init() -> void:
	fov = LENS
	keep_aspect = Camera3D.KEEP_HEIGHT


## Shows all of `points` inside `rect` from each side.
func frame(points: PackedVector3Array, rect: Rect2) -> void:
	var screen := get_viewport().get_visible_rect().size
	if points.is_empty() or rect.size.x < 10.0 or rect.size.y < 10.0:
		return
	var unit := tan(deg_to_rad(LENS) * 0.5) / (screen.y * 0.5)
	var area := Rect2((rect.position - screen * 0.5) * unit, rect.size * unit)
	_far = 0.0
	for quarter: int in 4:
		_far = maxf(_far, _fit(points, area, quarter, 0.0))
	for quarter: int in 4:
		_fit(points, area, quarter, _far)
	_stand()


## Finds the middle for one side, and the distance unless it is given.
func _fit(points: PackedVector3Array, area: Rect2, quarter: int, given: float) -> float:
	var turned := _turned(quarter)
	var away := given if given > 0.0 else 20.0
	# From the middle of them all, or the stage would be nearer from one side than from another.
	var all := AABB(points[0], Vector3.ZERO)
	for point: Vector3 in points:
		all = all.expand(point)
	var middle := all.get_center()
	for pass_: int in 12:
		var low := Vector2(INF, INF)
		var high := -low
		for point: Vector3 in points:
			var at := turned.inverse() * (point - middle)
			var shown := Vector2(at.x, -at.y) / (away - at.z)
			low = low.min(shown)
			high = high.max(shown)
		if given <= 0.0:
			away *= maxf((high.x - low.x) / area.size.x, (high.y - low.y) / area.size.y)
		var off := ((low + high) * 0.5 - area.get_center()) * away
		middle += turned.x * off.x - turned.y * off.y
	_middles[quarter] = middle
	return away


static func _turned(quarters: float) -> Basis:
	var angle := (quarters + 0.5) * PI * 0.5
	return Basis.looking_at(-Vector3(cos(angle) * cos(DOWN), sin(DOWN), sin(angle) * cos(DOWN)), Vector3.UP)


func _process(delta: float) -> void:
	if not is_nan(side):
		view = lerpf(side, view, exp(-delta * SETTLES))
		if absf(view - side) < 0.002:
			view = side
	_stand()


## Whether it is so far from its side that a tap would hit something else.
func turns() -> bool:
	return is_nan(side) or absf(view - side) > 0.2


func _stand() -> void:
	var from := floorf(view)
	var middle := _middles[posmod(int(from), 4)].lerp(_middles[posmod(int(from) + 1, 4)], view - from)
	var turned := _turned(view)
	global_transform = Transform3D(turned, middle + turned.z * _far)
	far = _far + 60.0


## The way to the eye on the ground (x, z).
func toward() -> Vector2:
	return Vector2(global_basis.z.x, global_basis.z.z).normalized()


## The point of the ground under a point of the screen (x, z).
func ground(on_screen: Vector2) -> Vector2:
	var from := project_ray_origin(on_screen)
	var way := project_ray_normal(on_screen)
	var hit := from - way * (from.y / minf(way.y, -0.01))
	return Vector2(hit.x, hit.z)


func shown(at: Vector2, high := 0.0) -> Vector2:
	return unproject_position(Vector3(at.x, high, at.y))
