extends Control
## A small light that does what a finger can do: it holds the mirror and slides it a
## little, pushes one side of it, turns the view, or touches a stone. The thing moves
## with it, and goes back. It has no words and no arrows.

const SECONDS := 2.4
const SIZE := 17.0
const SLIDES := Vector2(-0.62, 0.0)

## What it adds to the mirror while it plays, and how much it holds it (0 to 1).
var nudge := Vector3.ZERO
var holds := 0.0

var _what := ""
var _t := 0.0
var _stone := Vector2.ZERO
var _view := 0.0
var _at := Vector2.ZERO
var _press := 0.0
var _alpha := 0.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_how(what: String) -> void:
	_what = what
	_t = 0.0


func touch(stone: Vector2) -> void:
	_stone = stone
	show_how("walk")


func stop() -> void:
	_what = ""
	_view = NAN


func seen() -> bool:
	return _alpha > 0.0


## True while it plays.
func step(delta: float, place: StonePlace, glass: Vector3) -> bool:
	if _what == "":
		nudge = nudge.lerp(Vector3.ZERO, 1.0 - exp(-delta * 16.0))
		holds = move_toward(holds, 0.0, delta * 6.0)
		_alpha = move_toward(_alpha, 0.0, delta * 6.0)
		queue_redraw()
		return false
	_t += delta / SECONDS
	# It comes, presses, does it, lets go, and leaves.
	_alpha = smoothstep(0.0, 0.12, _t) * (1.0 - smoothstep(0.86, 1.0, _t))
	_press = smoothstep(0.12, 0.22, _t) * (1.0 - smoothstep(0.62, 0.72, _t))
	var does := smoothstep(0.24, 0.52, _t) * (1.0 - smoothstep(0.62, 0.92, _t))
	holds = 0.0
	nudge = Vector3.ZERO
	var middle := Vector2(glass.x, glass.y)
	match _what:
		"slide":
			nudge = Vector3(SLIDES.x, SLIDES.y, 0.0) * does
			holds = _press
			_at = place.eye.shown(middle + SLIDES * does, 1.45)
		"turn":
			# The side that is nearer to the eye goes away.
			var along := StoneRule.along(glass.z)
			var side := signf(along.dot(place.eye.toward()))
			var way := 1.0 if (-StoneRule.out_of(glass.z) * side).dot(place.eye.toward()) < 0.0 else -1.0
			nudge = Vector3(0.0, 0.0, way * does * 0.55)
			holds = _press
			_at = place.eye.shown(middle + StoneRule.along(glass.z + nudge.z) * side * 0.70, 1.35)
		"view":
			if is_nan(_view) or _t <= delta / SECONDS * 1.5:
				_view = roundf(place.eye.view)
			place.eye.view = _view + does * 0.22
			place.eye.side = _view
			_at = Vector2(size.x * (0.40 + 0.20 * does), size.y * 0.80)
		"walk":
			_at = place.eye.shown(_stone, 0.03)
	queue_redraw()
	if _t >= 1.0:
		_what = ""
	return true


func _draw() -> void:
	if _alpha <= 0.0:
		return
	var white := Color(0.96, 0.98, 1.0)
	var round_ := SIZE * (1.35 - 0.35 * _press)
	for ring: int in 5:
		draw_circle(_at, round_ * (1.0 + ring * 0.20), Color(0.04, 0.06, 0.12, 0.075 * _alpha))
	draw_circle(_at, round_, Color(white, (0.30 + 0.45 * _press) * _alpha), true, -1.0, true)
	draw_arc(_at, round_, 0.0, TAU, 40, Color(white, _alpha), 2.0, true)
