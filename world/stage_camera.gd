class_name StageCamera
extends Camera3D
## Presentation only. Camera changes never alter mirror state or navigation.
signal view_changed
signal motion_finished

## The lens: the angle from the top to the bottom of the view, in degrees.
## Things far away look smaller, so a lift of the mirror (nearer) and a slide
## back (farther) do not look the same. A larger angle makes the effect, and
## the shrink of the back of the stage, stronger. 0 gives a flat view.
const LENS_ANGLE := 30.0
## A flat view stands this far in front of the middle of what it shows. All
## poses are first made as flat poses; `_apply` then moves the lens back on
## the same line, so that the middle of the view keeps the scale of `size`.
const FLAT_DISTANCE := 40.0

var yaw := PI * 0.25
## The distance from the lens to the middle of the view.
var distance := FLAT_DISTANCE
## Where a flat view with this pose would stand. A move starts from here.
var _location := Vector3.ZERO
var target_yaw := PI * 0.25
var bounds := AABB()
## What the view must show. When it is not empty, the view is fitted to these
## points and not to the corners of `bounds`: one box round a whole place has
## corners where nothing stands, and fitting to them leaves the place small.
var points := PackedVector3Array()
var play_rect := Rect2()
var motion: Tween
var busy := false
var initialized := false
## The title's view: 0 is play, 1 is the stage seen from far above.
var afar := 0.0
## How far the view has come nearer to `closer_to` (0 to 1), along its own line:
## its angle and its lens stay.
var closer := 0.0
var closer_to := Vector3.ZERO
const CLOSER_SIZE := 0.60
## The title's slow sway about the stage, in radians, scaled by `afar`.
var drift := 0.0
## The verb for the next fit only, when it is not a settle: moving on between
## places travels with "transition".
var travel_verb := ""

func _init() -> void:
	if LENS_ANGLE > 0.0:
		projection = PROJECTION_PERSPECTIVE
		fov = LENS_ANGLE
	else:
		projection = PROJECTION_ORTHOGONAL
	# Until the first fit, the view looks at the middle of the world from the
	# play angle. A lens cannot show a point in its own plane, and at the
	# origin the points of a stage can be in that plane.
	basis = _view_basis(yaw)
	position = basis.z * FLAT_DISTANCE

## With `needed`, the points that must be seen (`content` also has room round
## them), the view keeps its scale and only slides, as long as that shows them
## all: a stage that changes size under a moved mirror hides how far it went.
func fit(stage_bounds: AABB, rect: Rect2, instant := false, content := PackedVector3Array(), needed := PackedVector3Array()) -> void:
	if rect.size.x < 10 or rect.size.y < 10:
		return
	var changed := not stage_bounds.is_equal_approx(bounds) or not rect.is_equal_approx(play_rect) or content != points
	if initialized and not changed and not instant:
		return
	_stop()
	bounds = stage_bounds
	play_rect = rect
	points = content
	var pose := _pose(yaw)
	if instant or not initialized:
		initialized = true
		_apply(pose["position"], pose["basis"], pose["size"])
		return
	if not needed.is_empty() and size <= float(pose["size"]) * 1.25 \
			and float(_pose(yaw, 0.0, null, null, needed)["size"]) <= size:
		pose = _pose(yaw, size, null, null, needed)
	busy = true
	var start_position := _location
	var start_size := size
	var start_basis := basis
	var verb := travel_verb if not travel_verb.is_empty() else "settle"
	travel_verb = ""
	motion = Motion.blend(self, func(weight: float) -> void:
		_apply(start_position.lerp(pose["position"], weight), start_basis.slerp(pose["basis"], weight), lerpf(start_size, pose["size"], weight)), verb)
	motion.tween_callback(_finish)

## True when the current view already shows all of `stage_bounds` inside
## `rect`, and is not much wider than a fresh fit would be. While this holds,
## the direct controls leave the view where it is.
func covers(stage_bounds: AABB, rect: Rect2, slack := 1.25, content := PackedVector3Array()) -> bool:
	if not initialized or busy or rect.size.x < 10 or rect.size.y < 10:
		return false
	var inner := rect.grow(-12.0)
	for point: Vector3 in _shown(stage_bounds, content):
		if not inner.has_point(unproject_position(point)):
			return false
	return size <= float(_pose(yaw, 0.0, stage_bounds, rect, content)["size"]) * slack

## The points a view of `framed` must show: `content`, or the box's corners.
func _shown(framed: AABB, content: PackedVector3Array) -> PackedVector3Array:
	if not content.is_empty():
		return content
	var corners := PackedVector3Array()
	for index: int in range(8):
		corners.append(framed.get_endpoint(index))
	return corners

func turn(direction: int) -> void:
	if busy or not initialized:
		return
	busy = true
	var start := yaw
	var target := yaw + signi(direction) * PI * 0.5
	target_yaw = target
	# One fixed world pivot. Its place on the screen and the size of the view
	# go evenly from the start to the end: no fit between the two, so the
	# place does not go up and then down in the middle of the turn.
	var pivot := bounds.get_center()
	var frame := get_viewport().get_visible_rect().size
	var end := _pose(target)
	var start_size := size
	var end_size: float = end["size"]
	var from_spot := unproject_position(pivot) - frame * 0.5
	var seen: Vector3 = (end["basis"] as Basis).inverse() * (pivot - end["position"])
	var to_spot := Vector2(seen.x, -seen.y) * frame.y / end_size
	motion = Motion.blend(self, func(weight: float) -> void:
		yaw = lerpf(start, target, weight)
		var view_basis := _view_basis(yaw)
		var height := lerpf(start_size, end_size, weight)
		var spot := from_spot.lerp(to_spot, weight) * height / frame.y
		_apply(pivot + view_basis.z * FLAT_DISTANCE - view_basis.x * spot.x + view_basis.y * spot.y, view_basis, height), "reveal")
	motion.tween_callback(_finish)

## Applies the current pose at once, for the title's `afar` and `drift`.
func refresh() -> void:
	if not initialized:
		return
	if busy:
		_stop()
	_apply_pose(yaw, 0.0)

func _apply_pose(angle: float, height: float) -> void:
	var pose := _pose(angle, height)
	if closer > 0.0:
		var view_basis: Basis = pose["basis"]
		var off := view_basis.inverse() * (closer_to - (pose["position"] as Vector3))
		pose["position"] += (view_basis.x * off.x + view_basis.y * off.y) * closer * 0.72
		pose["size"] *= lerpf(1.0, CLOSER_SIZE, closer)
	_apply(pose["position"], pose["basis"], pose["size"])

func _pose(angle: float, fixed_size := 0.0, stage_bounds: Variant = null, area: Variant = null, content: Variant = null) -> Dictionary:
	var framed: AABB = bounds if stage_bounds == null else stage_bounds
	var shown := _shown(framed, points if content == null else content)
	var fit_rect: Rect2 = play_rect if area == null else area
	var view_basis := _view_basis(angle)
	var centre := framed.get_center()
	var viewport_size := get_viewport().get_visible_rect().size
	var pixels := viewport_size.y / fixed_size if fixed_size > 0.0 else 1.0
	# A small screen keeps a smaller margin, so a phone shows more stage.
	var margin := minf(48.0, 0.08 * minf(fit_rect.size.x, fit_rect.size.y))
	var seen := PackedVector3Array()
	for point: Vector3 in shown:
		seen.append(view_basis.inverse() * (point - centre))
	# The lens across the view from `centre`, and its distance from it.
	var lens := Vector2.ZERO
	var reach := 0.0
	# A flat view fits what it shows in one pass. With a lens, a near point
	# shows larger and a far point smaller, and how much depends on where the
	# lens stands. Each pass fits the points where the last pass's lens shows
	# them; a few passes settle to the exact fit.
	for pass_index: int in (5 if LENS_ANGLE > 0.0 else 1):
		# The view is centred on the middle of what it shows, as seen from
		# this angle. For a box's own corners that is the box's centre.
		var low := Vector2(INF, INF)
		var high := Vector2(-INF, -INF)
		for point: Vector3 in seen:
			var across := Vector2(point.x, point.y)
			if pass_index > 0:
				across = lens + (across - lens) * reach / maxf(reach - point.z, 1.0)
			low = low.min(across)
			high = high.max(across)
		if fixed_size <= 0.0:
			var extent := (high - low).max(Vector2.ONE)
			pixels = minf(maxf(10, fit_rect.size.x - margin) / extent.x, maxf(10, fit_rect.size.y - margin) / extent.y)
			pixels /= lerpf(1.0, 2.2, afar)
		var offset := fit_rect.get_center() - viewport_size * 0.5
		if viewport_size.y > viewport_size.x:
			# In a tall frame the mirror bar is high, for the thumb, so the
			# middle of the area above it is above the middle of the frame.
			# The place goes down toward the middle of the frame, only into
			# free room, so it stays above the bar.
			var room := (fit_rect.size.y - margin - (high.y - low.y) * pixels) * 0.5
			offset.y += clampf(viewport_size.y * 0.5 - fit_rect.get_center().y, 0.0, maxf(room, 0.0))
		lens = (low + high) * 0.5 + Vector2(-offset.x, offset.y) / pixels
		reach = _distance(viewport_size.y / pixels)
	var location := centre + view_basis * Vector3(lens.x, lens.y, FLAT_DISTANCE)
	return {"position": location, "basis": view_basis, "size": viewport_size.y / pixels}

## How far the lens stands from the middle of a view that is `height` tall.
func _distance(height: float) -> float:
	return height * 0.5 / tan(deg_to_rad(LENS_ANGLE) * 0.5) if LENS_ANGLE > 0.0 else FLAT_DISTANCE

## The view's axes at `angle` about the stage. Its z axis is toward the view.
func _view_basis(angle: float) -> Basis:
	angle += drift * afar
	# From afar the view looks down more steeply, and from further away.
	var lift := lerpf(PI / 6.0, 0.95, afar)
	return Basis.looking_at(-Vector3(cos(angle) * cos(lift), sin(lift), sin(angle) * cos(lift)), Vector3.UP)

## `location` is where a flat view would stand. The lens stands back on the
## same line, at the distance where the middle of the view has the scale of a
## flat view `height` tall.
func _apply(location: Vector3, view_basis: Basis, height: float) -> void:
	_location = location
	distance = _distance(height)
	position = location + view_basis.z * (distance - FLAT_DISTANCE)
	basis = view_basis
	size = height
	# The view reaches 60 units past its middle at all distances.
	far = distance + 60.0
	view_changed.emit()

func _stop() -> void:
	if motion and motion.is_valid():
		motion.kill()
	yaw = target_yaw
	busy = false

func _finish() -> void:
	busy = false
	view_changed.emit()
	motion_finished.emit()
