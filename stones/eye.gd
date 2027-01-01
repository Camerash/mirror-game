class_name StoneEye
extends Camera3D
## The view of the stones: 45 degrees to them, 30 degrees down, through the game's
## lens. It stands on one of four sides and turns freely between them. The stage has
## one size from every side, so a turn never zooms.

const DOWN := PI / 6.0
const LENS := 30.0
## How fast it comes to rest on a side.
const SETTLES := 11.0
## How fast it glides aside for an image that would be outside.
const GLIDES := 4.0

## Where it is, in quarters. It goes on past 4 and below 0.
var view := 0.0
## The side it goes to, or NAN while a finger holds it.
var side := 0.0

var _middles: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
## How far it stands aside on each side, and where it goes to.
var _aside: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _asides: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _far := 20.0


func _init() -> void:
	fov = LENS
	keep_aspect = Camera3D.KEEP_HEIGHT


## Shows all of `points` inside `rect` from each side.
func frame(points: PackedVector3Array, rect: Rect2) -> void:
	if points.is_empty() or rect.size.x < 10.0 or rect.size.y < 10.0:
		return
	var area := _area(rect)
	_far = 0.0
	for quarter: int in 4:
		_far = maxf(_far, _fit(points, area, quarter, 0.0))
	for quarter: int in 4:
		_fit(points, area, quarter, _far)
	_stand()


## Glides as little as it must to have `points` inside `rect`, and never nearer or
## farther. When they do not all fit, it cuts the same from both ends.
func keep(points: PackedVector3Array, rect: Rect2, at_once := false) -> void:
	var area := _area(rect)
	for quarter: int in 4:
		var turned := _turned(quarter)
		var aside := Vector3.ZERO
		for pass_: int in 6:
			var seen := _seen(points, turned, _middles[quarter] + aside, _far)
			var off := Vector2.ZERO
			for axis: int in 2:
				var low := seen.position[axis] - area.position[axis]
				var high := seen.end[axis] - area.end[axis]
				if seen.size[axis] > area.size[axis]:
					off[axis] = (low + high) * 0.5
				else:
					off[axis] = minf(low, 0.0) + maxf(high, 0.0)
			if off == Vector2.ZERO:
				break
			aside += (turned.x * off.x - turned.y * off.y) * _far
		_asides[quarter] = aside
		if at_once:
			_aside[quarter] = aside
	_stand()


## A part of the screen, as the lens sees it from a distance of 1.
func _area(rect: Rect2) -> Rect2:
	var screen := get_viewport().get_visible_rect().size
	var unit := tan(deg_to_rad(LENS) * 0.5) / (screen.y * 0.5)
	return Rect2((rect.position - screen * 0.5) * unit, rect.size * unit)


static func _seen(points: PackedVector3Array, turned: Basis, middle: Vector3, away: float) -> Rect2:
	var low := Vector2(INF, INF)
	var high := -low
	var back := turned.inverse()
	for point: Vector3 in points:
		var at := back * (point - middle)
		var shown_ := Vector2(at.x, -at.y) / (away - at.z)
		low = low.min(shown_)
		high = high.max(shown_)
	return Rect2(low, high - low)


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
		var seen := _seen(points, turned, middle, away)
		if given <= 0.0:
			away *= maxf(seen.size.x / area.size.x, seen.size.y / area.size.y)
		var off := (seen.get_center() - area.get_center()) * away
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
	for quarter: int in 4:
		_aside[quarter] = _aside[quarter].lerp(_asides[quarter], 1.0 - exp(-delta * GLIDES))
	_stand()


## Whether it is so far from its side that a tap would hit something else.
func turns() -> bool:
	return is_nan(side) or absf(view - side) > 0.2


func _stand() -> void:
	var from := floorf(view)
	var one := posmod(int(from), 4)
	var next := posmod(one + 1, 4)
	var middle := (_middles[one] + _aside[one]).lerp(_middles[next] + _aside[next], view - from)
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
