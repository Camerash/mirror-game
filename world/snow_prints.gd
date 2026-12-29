class_name SnowPrints
extends SubViewport
## The steps that she leaves in the snow, as a picture from above: red is how
## deep the snow is pressed, green is the rim that it is pushed up to. The snow
## that drifts over the place fills them again. The left half has the steps on
## this side of the glass, the right half those on the other side, which are only
## there. `two_lights_set.gdshader` reads it.

const DOTS := 240.0
const MOST := 72
## A step lies open this long, and is filled over the time after that.
const OPEN_SECONDS := 9.0
const FILL_SECONDS := 26.0
const SIZE := Vector2(0.066, 0.112)

## The ground that it shows: the corner (x, z) and the size.
var place := Rect2()
## The dots for one unit of it.
var dots := DOTS
var _steps: Array[Dictionary] = []
var _paper := Node2D.new()
var _since := 0.0
static var _sole: ImageTexture

func _init() -> void:
	disable_3d = true
	transparent_bg = true
	render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	gui_disable_input = true
	_paper.draw.connect(_draw_steps)
	add_child(_paper)

func show_place(area: Rect2, dots_ := DOTS) -> void:
	place = area
	dots = dots_
	size = Vector2i(area.size * dots * Vector2(2.0, 1.0))
	_steps.clear()
	_renew()

## A foot comes down at `at` (x, z) and points along `way`.
func press(at: Vector2, way: Vector2, left: bool, beyond: bool) -> void:
	if not place.has_point(at) or way == Vector2.ZERO:
		return
	if _steps.size() >= MOST:
		_steps.pop_front()
	_steps.append({"at": at, "way": way.angle() + PI * 0.5, "left": left, "beyond": beyond, "age": 0.0})
	_renew()

func _process(delta: float) -> void:
	if _steps.is_empty():
		return
	for step: Dictionary in _steps:
		step["age"] += delta
	while not _steps.is_empty() and _steps[0]["age"] >= OPEN_SECONDS + FILL_SECONDS:
		_steps.pop_front()
	# They fill slowly, so a few pictures in a second are enough.
	_since += delta
	if _since > 0.2:
		_renew()

func _renew() -> void:
	_since = 0.0
	_paper.queue_redraw()
	render_target_update_mode = SubViewport.UPDATE_ONCE

func _draw_steps() -> void:
	if _sole == null:
		_sole = _make_sole()
	for step: Dictionary in _steps:
		var left := 1.0 - smoothstep(0.0, FILL_SECONDS, float(step["age"]) - OPEN_SECONDS)
		# It comes down in a moment, not at once.
		left *= smoothstep(-0.02, 0.10, step["age"])
		var turn := Transform2D(step["way"], (step["at"] - place.position + (Vector2(place.size.x, 0.0) if step["beyond"] else Vector2.ZERO)) * dots)
		_paper.draw_set_transform_matrix(turn.scaled_local(Vector2(1.0 if step["left"] else -1.0, 1.0)))
		var sole := SIZE * dots * 1.5
		_paper.draw_texture_rect(_sole, Rect2(-sole * 0.5, sole), false, Color(left, left, 1.0, 1.0))

## The sole of her boot: round before, a narrow middle, a round heel.
static func _make_sole() -> ImageTexture:
	var image := Image.create(48, 80, false, Image.FORMAT_RGBA8)
	for y: int in 80:
		for x: int in 48:
			var p := Vector2((x + 0.5) / 48.0 * 2.0 - 1.0, (y + 0.5) / 80.0 * 2.0 - 1.0) * 1.5
			var ball := ((p - Vector2(-0.05, -0.38)) * Vector2(1.0, 0.98)).length() - 0.62
			var heel := ((p - Vector2(0.03, 0.55)) * Vector2(1.16, 1.10)).length() - 0.46
			var k := clampf(0.5 + 0.5 * (heel - ball) / 0.36, 0.0, 1.0)
			var d := lerpf(heel, ball, k) - 0.36 * k * (1.0 - k)
			var rough := 0.05 * sin(p.x * 11.0 + 1.0) * sin(p.y * 9.0) + 0.04 * sin(p.x * 23.0 + p.y * 17.0)
			d += rough * 0.7
			var deep := smoothstep(0.07, -0.24, d) * (0.88 + 0.12 * smoothstep(-0.7, 0.7, p.y))
			var rim := exp(-pow((d - 0.15) / 0.12, 2.0)) * (0.70 + 2.0 * rough)
			image.set_pixel(x, y, Color(deep, clampf(rim, 0.0, 1.0), 0.0, smoothstep(0.42, 0.16, d)))
	return ImageTexture.create_from_image(image)
