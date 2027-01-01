class_name SnowPrints
extends SubViewport
## The steps that she leaves in the snow, as a picture from above: red is how
## deep the snow is pressed, green is the rim that it is pushed up to. The snow
## that drifts over the place fills them again. The left half has the steps on
## this side of the glass, the right half those on the other side, which are only
## there. `two_lights_set.gdshader` reads it.

const DOTS := 240.0
const MOST := 72
## Where they stay, there are more of them.
const MOST_STAY := 260
const MOST_KEPT := 700
## So many of the oldest are on their way out then.
const GOING := 60
## Seen from far, they are drawn this much larger, and a furrow joins them, as
## small legs leave one in deep snow: its width, and how deep it is.
const FAR_SIZE := 1.45
const FURROW := [[0.200, 0.22], [0.150, 0.42], [0.095, 0.62]]
const FURROW_STEP := 0.42
## A step lies open this long, and is filled over the time after that.
const OPEN_SECONDS := 9.0
const FILL_SECONDS := 26.0
const SIZE := Vector2(0.066, 0.112)
## So long a foot takes to come down.
const WHOLE_SECONDS := 0.12

## The ground that it shows: the corner (x, z) and the size.
var place := Rect2()
## The dots for one unit of it.
var dots := DOTS
var open_seconds := OPEN_SECONDS
## Her boots, beside their usual size.
var larger := 1.0
## Whether the steps stay as long as the place is shown. Then only the oldest of very many go.
var keeps := false
var _steps: Array[Dictionary] = []
var _paper := Node2D.new()
## Where they stay, those that are whole have their own sheet, which is drawn again only when
## one more joins them: `_whole` of them. `_paper` then has only the new one.
var _kept := Node2D.new()
var _whole := 0
var _since := 0.0
static var _sole: ImageTexture

func _init() -> void:
	disable_3d = true
	transparent_bg = true
	render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	gui_disable_input = true
	_kept.draw.connect(func() -> void: _draw_soles(_kept, 0, _whole))
	add_child(_kept)
	_paper.draw.connect(_draw_steps)
	add_child(_paper)

func show_place(area: Rect2, dots_ := DOTS, open_seconds_ := OPEN_SECONDS) -> void:
	place = area
	open_seconds = open_seconds_
	dots = dots_
	size = Vector2i(area.size * dots * Vector2(2.0, 1.0))
	forget()

## A foot comes down at `at` (x, z) and points along `way`.
func press(at: Vector2, way: Vector2, left: bool, beyond: bool) -> void:
	if not place.has_point(at) or way == Vector2.ZERO:
		return
	if _steps.size() >= (MOST_KEPT if keeps else MOST if open_seconds <= OPEN_SECONDS else MOST_STAY):
		_steps.pop_front()
		_whole = maxi(_whole - 1, 0)
		_kept.queue_redraw()
	_steps.append({"at": at, "way": way.angle() + PI * 0.5, "left": left, "beyond": beyond, "age": 0.0})
	_renew()

func forget() -> void:
	_steps.clear()
	_whole = 0
	_kept.queue_redraw()
	_renew()

func _process(delta: float) -> void:
	if _steps.is_empty():
		return
	if keeps:
		# Only a new step changes the picture, until it is whole.
		if _whole == _steps.size():
			return
		for index: int in range(_whole, _steps.size()):
			_steps[index]["age"] += delta
		while _whole < _steps.size() and _steps[_whole]["age"] >= WHOLE_SECONDS:
			_whole += 1
			_kept.queue_redraw()
		_renew()
		return
	for step: Dictionary in _steps:
		step["age"] += delta
	while not _steps.is_empty() and _steps[0]["age"] >= open_seconds + FILL_SECONDS:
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
	var far := open_seconds > OPEN_SECONDS
	if far:
		for band: Array in FURROW:
			for index: int in range(1, _steps.size()):
				var a := _steps[index - 1]
				var b := _steps[index]
				if a["beyond"] == b["beyond"] and (a["at"] as Vector2).distance_to(b["at"]) < FURROW_STEP:
					var from := _on_paper(a)
					var to := from.lerp(_on_paper(b), smoothstep(-0.02, 0.10, b["age"]))
					var ink := Color(band[1], 0.10, 1.0, 1.0)
					_paper.draw_line(from, to, ink, float(band[0]) * dots, true)
					_paper.draw_circle(to, float(band[0]) * dots * 0.5, ink, true, -1.0, true)
	_draw_soles(_paper, _whole, _steps.size())

func _draw_soles(paper: Node2D, from_: int, to_: int) -> void:
	var far := open_seconds > OPEN_SECONDS
	for index: int in range(from_, to_):
		var step := _steps[index]
		var left := 1.0 - smoothstep(0.0, FILL_SECONDS, float(step["age"]) - open_seconds)
		if keeps:
			left = clampf(float(index + MOST_KEPT - _steps.size()) / GOING, 0.0, 1.0)
		# It comes down in a moment, not at once.
		left *= smoothstep(-0.02, 0.10, step["age"])
		var turn := Transform2D(step["way"], _on_paper(step))
		paper.draw_set_transform_matrix(turn.scaled_local(Vector2(1.0 if step["left"] else -1.0, 1.0)))
		var sole := SIZE * larger * dots * 1.5 * (FAR_SIZE if far else 1.0)
		paper.draw_texture_rect(_sole, Rect2(-sole * 0.5, sole), false, Color(left, left, 1.0, 1.0))

func _on_paper(step: Dictionary) -> Vector2:
	return (step["at"] - place.position + (Vector2(place.size.x, 0.0) if step["beyond"] else Vector2.ZERO)) * dots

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
