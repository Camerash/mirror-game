class_name StonePlay
extends Node
## Plays the stages of stones: the controls, her walk, the fall and the way back. The
## rule is `StoneRule`, the picture is `StonePlace`.
##
## - Hold the mirror and slide it. It comes to rest on the nearest corner.
## - Touch one side of the mirror: that side swings away, like a door.
## - Touch a stone that she can reach: she walks there.
## - Swipe beside the mirror: the view turns. Nothing in the stage changes.
## No move is refused. When a move takes the image away under her, she falls, and is
## back where she was before the move, with the mirror.

signal stage_done(index: int)

const Ice := preload("res://world/ice.gd")
const Sounds := preload("res://world/sounds.gd")
const HintHand := preload("res://stones/hint.gd")
const STAGES := "res://stones/stages.json"

const SPEED := 1.8
## A corner of her way is this round.
const ROUNDS := 0.30
const SWING_SECONDS := 0.62
const LIFTS := 0.13
## How fast a mirror that is let go comes to rest.
const SETTLES := 18.0
## A finger that moves less than this has only touched.
const TOUCHES := 9.0
const NEAR := 0.75
const NEAR_BEFORE_GLASS := 0.55
const FALLS := 5.2
const DARK_AFTER := 0.50
const DARK_SECONDS := 0.28
const LIGHT_SECONDS := 0.45
const ENDS_AFTER := 2.1
## She stands still before the door for so long, and then goes in, more slowly.
const WAITS := 1.0
const ENTERS := 0.62
## So long the picture stays after she went in.
const AFTER_HER := 1.0
## She is shown what a touch can do when nothing has happened for so long.
const HINT_FIRST := 3.2
## Sooner when the way is open and she only has to go.
const HINT_WALK := 1.7
const HINT_AGAIN := 6.5

var place := StonePlace.new()
var sounds := Sounds.new()
var stages: Array = []
var index := 0
var rule: StoneRule
## Where the mirror is now, and where it goes to rest (the same when it rests).
var glass := Vector3.ZERO
var rests := Vector3.ZERO
## Where it rested when the view last made room, and the part of the screen for the stage.
var _looked := Vector3.ZERO
var _clear := Rect2()
## The stone that she stands on, or that she comes from while she walks.
var cell := Vector2i.ZERO
var history: Array[Dictionary] = []
var speed := 1.0
var falls := 0

var _yaw := 0.0
var _route: Array[Vector2] = []
var _goal := Vector2i.ZERO
var _down := Vector2.INF
var _drag := {}
## How far the picture of the mirror is still behind the finger that has just taken it.
var _late := Vector3.ZERO
var _swipe := {}
var _swing := {}
var _slides := false
var _fall := {}
var _held := 0.0
var _lift := 0.0
var _shown_rest := Vector3.ZERO
var _knows := {}
var _busy_dark := false
var _done := -1.0
var _idle := 0.0
var _hints := 0
var _did := {}
var _hand := HintHand.new()
var _dark := ColorRect.new()
var _top := Control.new()
var _undo: Button
var _again: Button
var _left: Button
var _right: Button
var _tabs := HBoxContainer.new()


func _init(first := 0) -> void:
	index = first


func _ready() -> void:
	get_window().content_scale_factor = maxf(1.0, DisplayServer.screen_get_scale())
	stages = JSON.parse_string(FileAccess.get_file_as_string(STAGES))["stages"]
	add_child(sounds)
	add_child(place)
	_build()
	if place.her.motion != null:
		place.her.motion.stepped.connect(func(_side: int, _at: Vector3, _way: Vector3) -> void:
			if not _route.is_empty():
				sounds.play("step_%d" % randi_range(1, 3), -9.0, randf_range(0.94, 1.06)))
	get_viewport().size_changed.connect(_frame)
	open(clampi(index, 0, stages.size() - 1))


func open(number: int) -> void:
	index = number
	rule = StoneRule.from_map(stages[index])
	rule.number = index + 1
	history.clear()
	_did.clear()
	_hints = 0
	_idle = 0.0
	_done = -1.0
	_knows.clear()
	place.show_stage(rule)
	place.eye.view = 0.0
	place.eye.side = 0.0
	_put({"cell": rule.her, "yaw": PI * 0.25, "glass": rule.mirror})
	_frame()
	place.meet()
	_meet(false)
	for number_: int in _tabs.get_child_count():
		(_tabs.get_child(number_) as Button).modulate.a = 1.0 if number_ == index else 0.45


func _frame() -> void:
	var area := SafeArea.rect(_top)
	var narrow := area.size.x < area.size.y
	_clear = area.grow_individual(-14.0, -64.0, -14.0, -104.0) if narrow else area.grow_individual(-60.0, -36.0, -60.0, -UiStyle.TOUCH - 32.0)
	place.eye.frame(place.corners(rule.mirror), _clear)
	_look(true)
	var low := area.end.y - UiStyle.TOUCH - (34.0 if narrow else 20.0)
	var middle := area.get_center().x
	var gap := UiStyle.TOUCH + 14.0
	_undo.position = Vector2(middle - gap * 1.5 - 20.0 - UiStyle.TOUCH * 0.5, low)
	_left.position = Vector2(middle - gap * 0.5 - UiStyle.TOUCH * 0.5, low)
	_right.position = Vector2(middle + gap * 0.5 - UiStyle.TOUCH * 0.5, low)
	_again.position = Vector2(middle + gap * 1.5 + 20.0 - UiStyle.TOUCH * 0.5, low)
	_tabs.position = Vector2(middle - _tabs.size.x * 0.5, area.position.y + 8.0)


## The view makes room for the images of a mirror that has come to rest.
func _look(at_once := false) -> void:
	_looked = rests
	place.eye.keep(place.corners(rests), _clear.grow(8.0), at_once)


func _build() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_top.set_anchors_preset(Control.PRESET_FULL_RECT)
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.theme = UiStyle.theme()
	layer.add_child(_top)
	_top.add_child(_hand)
	_undo = _button("undo", "Back one move (Z)", undo)
	_left = _button("swing_left", "Turn the mirror (R)", turn.bind(1))
	_right = _button("swing_right", "Turn the mirror (Shift+R)", turn.bind(-1))
	_again = _button("restart", "Start this stage again", restart)
	_dark.color = Color(0.022, 0.032, 0.056, 0.0)
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Clear as it is, it would still be drawn over the whole screen.
	_dark.visible = false
	_top.add_child(_dark)
	# Only while the stages are on trial: go straight to one.
	if OS.is_debug_build() and not "--clean" in OS.get_cmdline_user_args():
		_tabs.add_theme_constant_override("separation", 0)
		for number: int in stages.size():
			var tab := Button.new()
			tab.text = str(number + 1)
			tab.flat = true
			tab.focus_mode = Control.FOCUS_NONE
			tab.custom_minimum_size = Vector2(38.0, 40.0)
			tab.add_theme_font_size_override("font_size", 16)
			for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
				tab.add_theme_color_override(state, UiStyle.SNOW)
			for state: String in ["normal", "hover", "pressed"]:
				tab.add_theme_stylebox_override(state, StyleBoxEmpty.new())
			tab.pressed.connect(func() -> void: _through_dark(open.bind(number)))
			_tabs.add_child(tab)
		_top.add_child(_tabs)
		_tabs.reset_size()


func _button(icon: String, words: String, does: Callable) -> Button:
	var made := UiIcons.dim_button(icon, words)
	made.size = made.custom_minimum_size
	made.pressed.connect(func() -> void:
		sounds.play("ui", -8.0)
		_touched()
		does.call())
	_top.add_child(made)
	return made


# --- what the player does ---


## True while she falls or the picture is dark.
func away() -> bool:
	return not _fall.is_empty() or _busy_dark


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		_key(event as InputEventKey)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press(event.position)
		elif _down != Vector2.INF:
			_release(event.position)
	elif event is InputEventMouseMotion and _down != Vector2.INF:
		_move(event.position)


func _key(event: InputEventKey) -> void:
	_touched()
	match event.keycode:
		KEY_R:
			turn(-1 if event.shift_pressed else 1)
		KEY_Q:
			look(1)
		KEY_E:
			look(-1)
		KEY_Z, KEY_BACKSPACE:
			undo()
		KEY_ENTER:
			if _done >= 0.0:
				_done = ENDS_AFTER


## Turns the view by quarters.
func look(way: int) -> void:
	place.eye.side = roundf(place.eye.side if not is_nan(place.eye.side) else place.eye.view) + way
	_did["view"] = true
	sounds.play("view", -6.0)


func _press(at: Vector2) -> void:
	_touched()
	_down = at
	if away() or _done >= 0.0:
		return
	if on_glass(at) and _swing.is_empty() and not place.eye.turns():
		_drag = {"from": glass, "before": _now(), "ground": place.eye.ground(at), "moves": false}
	else:
		_swipe = {"from": place.eye.side if not is_nan(place.eye.side) else place.eye.view, "moves": false}


func _move(at: Vector2) -> void:
	_idle = 0.0
	if not _drag.is_empty():
		if at.distance_to(_down) > TOUCHES and not _drag["moves"]:
			_drag["moves"] = true
			_halt()
			_slides = false
			_drag["from"] = glass
			# It starts from where it stands and catches the finger up, without a jump.
			var off := straight(place.eye.ground(at) - _drag["ground"])
			_late += Vector3(off.x, off.y, 0.0)
		if _drag["moves"]:
			var off := straight(place.eye.ground(at) - _drag["ground"])
			var from: Vector3 = _drag["from"]
			glass = rule.within(Vector3(from.x + off.x, from.y + off.y, from.z))
	elif not _swipe.is_empty():
		var off := at - _down
		if not _swipe["moves"] and absf(off.x) > TOUCHES and absf(off.x) > absf(off.y):
			_swipe["moves"] = true
		if _swipe["moves"]:
			# The near side of the stage follows the finger, a quarter at most.
			place.eye.side = NAN
			place.eye.view = _swipe["from"] + clampf(off.x / minf(230.0, _top.size.x * 0.6), -1.0, 1.0)


func _release(at: Vector2) -> void:
	var only_touched := at.distance_to(_down) <= TOUCHES + 3.0
	_down = Vector2.INF
	if _swipe.get("moves", false):
		var from: float = _swipe["from"]
		var off := place.eye.view - from
		place.eye.side = from + (signf(off) if absf(off) > 0.2 else 0.0)
		if absf(off) > 0.2:
			_did["view"] = true
			sounds.play("view", -6.0)
		_swipe = {}
		return
	_swipe = {}
	if _drag.get("moves", false):
		var before: Dictionary = _drag["before"]
		_drag = {}
		_rest(before)
		return
	_drag = {}
	if only_touched and not away() and _done < 0.0 and not place.eye.turns():
		tap(at)


## A finger that goes along one row drifts a little to the side; the mirror does not. Halfway
## between two rows it follows the finger as it is, so that it never jumps from one to the other.
static func straight(off: Vector2) -> Vector2:
	var much := off.abs()
	var less := minf(much.x, much.y)
	var share := maxf(clampf((less - 0.3) / 0.35, 0.0, 1.0), smoothstep(0.45, 0.90, less / maxf(maxf(much.x, much.y), 0.001)))
	return Vector2(off.x, off.y * share) if much.x > much.y else Vector2(off.x * share, off.y)


func on_glass(at: Vector2, wider := 18.0) -> bool:
	return Geometry2D.is_point_in_polygon(at, place.outline(wider))


## A touch: a stone that she can reach, then a fir, then the mirror.
func tap(at: Vector2) -> void:
	var ground := place.eye.ground(at)
	var before_glass := on_glass(at, 0.0)
	var free := rule.reach(rests, _next())
	var near := NEAR_BEFORE_GLASS if before_glass else NEAR
	var best := Vector2i(-99, -99)
	for one: Vector2i in free:
		var far := Vector2(one).distance_to(ground)
		if far < near:
			near = far
			best = one
	# The door stands before what is behind it: a touch on it means to go there.
	if not before_glass and _door_at(at) and free.has(rule.ring):
		best = rule.ring
	if best.x > -99 and not (before_glass and best == _next()):
		place.answer_tap(Vector2(best))
		walk(best)
		return
	if not before_glass:
		var fir := _fir_at(at)
		if not fir.is_empty():
			place.shake(fir["cell"], fir["at"])
			sounds.play("land", -14.0, 1.5)
			_look_at(fir["at"])
			return
	if on_glass(at, 8.0):
		push(at)
		return
	if _door_at(at):
		place.answer_tap(Vector2(rule.ring))
		_look_at(Vector2(rule.door.x, rule.door.y))
		return
	# She looks at a stone that she cannot reach yet.
	for one: Vector2i in rule.ground(rests):
		if Vector2(one).distance_to(ground) < NEAR:
			place.answer_tap(Vector2(one))
			_look_at(Vector2(one))
			return


## Whether a touch is on the stone door.
func _door_at(at: Vector2) -> bool:
	if not rule.door.is_finite():
		return false
	var spot := Vector2(rule.door.x, rule.door.y)
	var foot := place.eye.shown(spot, 0.2)
	var top := place.eye.shown(spot, StonePlace.DOOR_HIGH - 0.3)
	return Geometry2D.get_closest_point_to_segment(at, foot, top).distance_to(at) < foot.distance_to(top) * 0.26


func _fir_at(at: Vector2) -> Dictionary:
	var images := rule.gold(rests)
	for stone: Vector2i in rule.stones:
		if not rule.stones[stone] or rule.door.is_finite() and stone == Vector2i(roundi(rule.door.x), roundi(rule.door.y)):
			continue
		var places: Array[Vector2] = [Vector2(stone)]
		places.append_array(images.keys().filter(func(cell_: Vector2i) -> bool: return images[cell_] == stone).map(func(cell_: Vector2i) -> Vector2: return Vector2(cell_)) as Array)
		for spot: Vector2 in places:
			var foot := place.eye.shown(spot)
			var top := place.eye.shown(spot, 0.95)
			var near := Geometry2D.get_closest_point_to_segment(at, foot, top)
			if near.distance_to(at) < foot.distance_to(top) * 0.45:
				return {"cell": stone, "at": spot}
	return {}


## Pushes the side of the mirror that was touched, like a door: it goes away.
func push(at: Vector2) -> void:
	var middle := place.eye.shown(Vector2(glass.x, glass.y), 1.0)
	var end := Vector2(glass.x, glass.y) + StoneRule.along(glass.z)
	var side := 1.0 if (at.x > middle.x) == (place.eye.shown(end, 1.0).x > middle.x) else -1.0
	# A turn to the left takes this side toward -out.
	turn(-1 if (-StoneRule.out_of(glass.z) * side).dot(place.eye.toward()) > 0.0 else 1)


func turn(way: int) -> void:
	if away() or _done >= 0.0 or not _swing.is_empty() or not _drag.is_empty():
		return
	var before := _now()
	_halt()
	_swing = {"from": rests, "to": rests.z + way * StoneRule.QUARTER, "t": 0.0, "before": before}
	_did["turn"] = true
	sounds.play("swing", -4.0)


func walk(to: Vector2i) -> void:
	if not _swing.is_empty():
		return
	var from := _next()
	var cells := rule.path(rests, from, to)
	if cells.is_empty() and from != to:
		return
	if _route.is_empty():
		if cells.is_empty():
			return
		history.append(_now())
	_goal = to
	var here := Vector2(place.her.position.x, place.her.position.z)
	var turns: Array[Vector2] = []
	if not _route.is_empty():
		turns.append(Vector2(from))
	for one: Vector2i in cells:
		turns.append(Vector2(one))
	_route = _rounded(here, turns)
	_did["walk"] = true


## When the mirror starts to move she goes no farther than to the next place.
func _halt() -> void:
	if _route.is_empty() or _enters:
		return
	_goal = _next()
	if not rule.ground(rests).has(_goal):
		_goal = cell
	_route = [Vector2(_goal)]


## The cell where a new way begins: the next one that she comes to.
func _next() -> Vector2i:
	if _route.is_empty():
		return cell
	var here := Vector2(place.her.position.x, place.her.position.z)
	var there := here + (_route[0] - here).limit_length(0.5)
	return Vector2i(there.round())


static func _rounded(from: Vector2, turns: Array[Vector2]) -> Array[Vector2]:
	var way: Array[Vector2] = []
	var last := from
	for number: int in turns.size():
		var at := turns[number]
		if number + 1 < turns.size():
			var into := (at - last).normalized()
			var out := (turns[number + 1] - at).normalized()
			if into.dot(out) < 0.99 and last.distance_to(at) > ROUNDS:
				var a := at - into * ROUNDS
				var b := at + out * ROUNDS
				way.append(a)
				for share: float in [0.25, 0.5, 0.75]:
					way.append(a.lerp(at, share).lerp(at.lerp(b, share), share))
				way.append(b)
				last = at
				continue
		way.append(at)
		last = at
	return way


func undo() -> void:
	if away() or not _drag.is_empty():
		return
	if not _swing.is_empty():
		history.append(_swing["before"])
		_swing = {}
	if history.is_empty():
		return
	if _done >= 0.0:
		_done = -1.0
		while history.size() > 1 and history.back()["cell"] == rule.ring:
			history.pop_back()
	var back: Dictionary = history.pop_back()
	var only_mirror: bool = back["cell"] == cell and _route.is_empty()
	if only_mirror:
		# The mirror goes back the way it came.
		_swing = {}
		var to: Vector3 = back["glass"]
		to.z = glass.z + angle_difference(glass.z, to.z)
		rests = to
		_slides = true
		_from = back
		sounds.play("swing", -9.0)
	else:
		_through_dark(_put.bind(back), 0.55)


func restart() -> void:
	if away():
		return
	_through_dark(func() -> void:
		history.clear()
		_done = -1.0
		place.forget_steps()
		_put({"cell": rule.her, "yaw": PI * 0.25, "glass": rule.mirror}))


func _touched() -> void:
	_idle = 0.0
	_hand.stop()


# --- what follows ---


func _now() -> Dictionary:
	return {"cell": cell, "yaw": place.her.rotation.y, "glass": rests}


## Puts her and the mirror somewhere at once. The picture is dark then.
func _put(state: Dictionary) -> void:
	cell = state["cell"]
	glass = state["glass"]
	rests = rule.rest(glass)
	glass = rests
	_shown_rest = rests
	_late = Vector3.ZERO
	_route.clear()
	_swing = {}
	_drag = {}
	_slides = false
	_fall = {}
	place.reached = 0.0
	_enters = false
	_done = -1.0
	place.take_her(false)
	place.her.reset_motion()
	place.follow(glass, 0.0, 0.0, 0.0)
	place.rise()
	place.her.position = Vector3(cell.x, place.height(Vector2(cell), glass), cell.y)
	place.her.rotation.y = state["yaw"]
	# She was put here, so her feet leave nothing.
	place.treads = false
	_know()


func _through_dark(does: Callable, share := 1.0) -> void:
	_busy_dark = true
	_touched()
	_dark.visible = true
	var tween := create_tween()
	tween.tween_property(_dark, "color:a", 1.0, DARK_SECONDS * share / speed)
	tween.tween_callback(func() -> void:
		does.call()
		_busy_dark = false)
	tween.tween_interval(0.06 / speed)
	tween.tween_property(_dark, "color:a", 0.0, LIGHT_SECONDS * share / speed).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void: _dark.visible = _dark.color.a > 0.0)


## Lets the mirror come to rest on the nearest corner.
func _rest(before: Dictionary) -> void:
	rests = rule.rest(glass)
	rests.z = glass.z
	_slides = true
	_from = before
	if not rule.rest(glass).is_equal_approx(before["glass"]):
		history.append(before)
		_did["slide"] = true


func _process(delta: float) -> void:
	delta = minf(delta, 0.05) * speed
	_mirror(delta)
	if rests != _looked and _drag.is_empty() and _swing.is_empty():
		_look()
	_ground(delta)
	_walk(delta)
	var moves: bool = _drag.get("moves", false) or not _swing.is_empty()
	var ease := 1.0 - exp(-delta * 14.0)
	_lift = lerpf(_lift, LIFTS if moves else 0.0, ease)
	_held = lerpf(_held, 1.0 if moves or _slides else _hand.holds, 1.0 - exp(-delta * 9.0))
	place.clear = lerpf(place.clear, 1.0 if _hidden() else 0.0, 1.0 - exp(-delta * 6.0))
	_late *= exp(-delta * 13.0)
	place.follow(shown(), _lift + LIFTS * _hand.holds * 0.6, _held, delta)
	_end(delta)
	_teach(delta)
	_undo.disabled = history.is_empty() or away()
	_left.disabled = away() or _done >= 0.0
	_right.disabled = _left.disabled


## The mirror as the picture has it: a little behind the finger that has just taken it.
func shown() -> Vector3:
	return glass + _hand.nudge - _late


func _mirror(delta: float) -> void:
	if not _swing.is_empty():
		_swing["t"] = minf(_swing["t"] + delta / SWING_SECONDS, 1.0)
		var from: Vector3 = _swing["from"]
		glass = Vector3(from.x, from.y, lerpf(from.z, _swing["to"], smoothstep(0.0, 1.0, _swing["t"])))
		if _swing["t"] >= 1.0:
			var before: Dictionary = _swing["before"]
			_swing = {}
			glass = rule.rest(glass)
			rests = glass
			if _fall.is_empty():
				history.append(before)
				_meet(true)
	elif _slides:
		glass = rests + (glass - rests) * exp(-delta * SETTLES)
		if glass.distance_to(rests) < 0.004:
			_slides = false
			glass = rule.rest(rests)
			rests = glass
			_meet(true)
	# A soft tick for each corner that it passes.
	var near := rule.rest(glass)
	if not near.is_equal_approx(_shown_rest):
		_shown_rest = near
		if not _drag.is_empty():
			sounds.play("ui", -15.0, 0.8)


## What the mirror has just joined: light runs from there over all that she can reach.
func _meet(moved: bool) -> void:
	var free := rule.reach(rests, cell)
	var fresh := false
	var from := Vector2(cell)
	if moved and _fall.is_empty():
		for one: Vector2i in free:
			if rule.stones.has(one) and not _knows.has(one):
				fresh = true
		if fresh:
			var near := INF
			for one: Vector2i in free:
				if not rule.stones.has(one) and Vector2(one).distance_to(cell) < near:
					near = Vector2(one).distance_to(cell)
					from = Vector2(one)
	if fresh:
		place.light_way(free, from)
		place.ice.ring(Vector3(from.x, StonePlace.WATER, from.y))
		sounds.play("confirm", -5.0)
	else:
		place.mark(free)
		if moved:
			sounds.play("ui", -10.0)
	_knows = free


func _know() -> void:
	_knows = rule.reach(rests, cell)


## Whether the land as it is shown still carries her: where her feet are, or, in the middle of a
## step from one place to the next, where she comes from. Also when the mirror rests: a step that
## began before it was moved may end where nothing is left.
func _ground(_delta: float) -> void:
	if not _fall.is_empty() or _busy_dark:
		return
	var moves: bool = _slides or not _swing.is_empty() or _drag.get("moves", false)
	var feet := Vector2(place.her.position.x, place.her.position.z)
	var at := shown() if moves else rests
	if not _enters and not rule.carries(at, feet) and not rule.carries(at, Vector2(cell)):
		if not moves and history.is_empty():
			return
		var before: Dictionary = _swing["before"] if not _swing.is_empty() else (_drag["before"] if _drag.get("moves", false) else (_from if _slides else history.back()))
		if not history.is_empty() and is_same(history.back(), before):
			history.pop_back()
		falls += 1
		_moves_it = 0.0
		place.treads = false
		if place.her.motion != null:
			place.her.motion.reaches = false
		_fall = {"t": 0.0, "speed": 0.0, "before": before, "splash": false}
		_route.clear()
		_drag = {}
		_down = Vector2.INF


func _walk(delta: float) -> void:
	var her := place.her
	if not _fall.is_empty():
		_fall["t"] += delta
		_fall["speed"] += FALLS * delta
		her.position.y -= _fall["speed"] * delta
		her.update_motion(delta, Vector3.ZERO, false, false)
		if not _fall["splash"] and her.position.y < StonePlace.WATER - 0.25:
			_fall["splash"] = true
			place.splash(her.position)
			sounds.play("land", -4.0, 0.9)
		if _fall["t"] > DARK_AFTER and not _busy_dark:
			_through_dark(_put.bind(_fall["before"]))
		return
	var velocity := Vector3.ZERO
	var left := 0.0
	if not _route.is_empty():
		var here := Vector2(her.position.x, her.position.z)
		var from := here
		var fast := SPEED * (ENTERS if _enters else 1.0)
		var step := fast * delta
		while not _route.is_empty() and step > 0.0:
			var to := _route[0]
			var far := here.distance_to(to)
			if far <= step:
				here = to
				step -= far
				_route.pop_front()
			else:
				here += (to - here).normalized() * step
				step = 0.0
		var way := (here - from).normalized()
		velocity = Vector3(way.x, 0.0, way.y) * fast
		place.treads = true
		var last := here
		for point: Vector2 in _route:
			left += last.distance_to(point)
			last = point
		her.position.x = here.x
		her.position.z = here.y
		var on := Vector2i(here.round())
		if not _enters and on != cell and rule.ground(rests).has(on):
			cell = on
		if _route.is_empty():
			velocity = Vector3.ZERO
			if not _enters:
				cell = _goal
				_arrive()
	var high := place.height(Vector2(her.position.x, her.position.z), shown())
	if _enters:
		high = maxf(high, place.height(Vector2(cell), shown()))
	# Snow that slides under her has her on it at once: her feet are never in it or over it.
	var rides: bool = _route.is_empty() and (_slides or not _swing.is_empty() or _drag.get("moves", false))
	her.position.y = lerpf(her.position.y, high, 1.0 - exp(-delta * (60.0 if rides else 16.0)))
	if her.motion != null:
		# She moves the mirror from afar: her eyes and her head go to it first, then she turns, and her
		# hand with the red mitten goes up and follows it. Between two moves the hand stays up, then
		# waits half way, and only then it sinks.
		var takes := not _drag.is_empty() or not _swing.is_empty() or _hand.holds > 0.3
		if takes:
			her.motion.look_at = Vector3(glass.x, 1.5, glass.y)
			_looks = 0.9
		_looks = maxf(_looks - delta, 0.0)
		_moves_it = STAYS_UP + STAYS_LOW if takes else maxf(_moves_it - delta, 0.0)
		var raises := _moves_it > 0.0 and _route.is_empty() and _done < 0.0 and _fall.is_empty()
		her.motion.reach_at = Vector3(glass.x, 1.35, glass.y)
		her.motion.reaches = raises
		her.motion.reach_aside = smoothstep(0.5, -0.3, Vector2(sin(her.rotation.y), cos(her.rotation.y)).dot(place.eye.toward()))
		her.motion.reach_turn = clampf(angle_difference(rests.z, glass.z) * 0.6, -0.9, 0.9)
		her.motion.reach_much = 1.0 if _moves_it > STAYS_LOW else 0.45
		her.motion.reach_turns = 0.0
		if raises:
			_watched += delta
			if _watched < 0.11:
				her.motion.reach_much = 0.0
			# It is a little to her left, so that her arm goes out beside her.
			var to := Vector2(glass.x - her.position.x, glass.y - her.position.z)
			if to.length() > 0.3:
				var yaw := atan2(to.x, to.y) - 0.22
				# Her eyes and her head go to it first. She turns only when it is far to her side.
				var off := absf(angle_difference(her.rotation.y, yaw))
				if _watched > 0.10 and off > 0.50 or _turns_to:
					_turns_to = off > 0.06
					her.turn_to(yaw, delta, 0.30)
				# Her hand is up when her body is round, not before.
				her.motion.reach_turns = smoothstep(0.20, 0.90, off) if _turns_to or off > 0.50 else 0.0
				her.motion.reach_much = minf(her.motion.reach_much, lerpf(1.0, 0.45, her.motion.reach_turns))
		else:
			_watched = 0.0
			_turns_to = false
		her.motion.look_much = lerpf(her.motion.look_much, 1.0 if _looks > 0.0 and _route.is_empty() else 0.0, 1.0 - exp(-delta * (14.0 if _looks > 0.0 else 6.0)))
		her.motion.glad = lerpf(her.motion.glad, 1.0 if _done >= 0.0 else 0.0, 1.0 - exp(-delta * 3.0))
	if _done >= 0.0 and _route.is_empty():
		var face := Vector2(place.eye.global_basis.z.x, place.eye.global_basis.z.z)
		if rule.door.is_finite():
			face = -StoneRule.out_of(rule.door.z)
		her.turn_to(atan2(face.x, face.y), delta, 0.16)
	her.update_motion(delta, velocity, true, false, left if left > 0.0 else INF)


## For so long her hand stays up after a move, and then it waits half way.
const STAYS_UP := 0.7
const STAYS_LOW := 0.6

var _looks := 0.0
## For how long she still holds the mirror from afar, and whether she turns to it.
var _moves_it := 0.0
var _turns_to := false
var _watched := 0.0
## How all was before the mirror slides to where it rests.
var _from := {}
## Whether she goes through the door, and when she was gone.
var _enters := false
var _gone := INF


func _look_at(at: Vector2) -> void:
	if place.her.motion != null:
		place.her.motion.look_at = Vector3(at.x, 0.3, at.y)
	_looks = 1.4


## She is where she was going to.
func _arrive() -> void:
	_know()
	if cell == rule.ring:
		_done = 0.0
		place.light_way(rule.reach(rests, cell), Vector2(cell), rule.door.is_finite())
		place.ice.ring(Vector3(cell.x, StonePlace.WATER, cell.y))
		sounds.play("goal", -2.0)
		stage_done.emit(index)


func _end(delta: float) -> void:
	place.reached = move_toward(place.reached, 1.0 if _done >= 0.0 else 0.0, delta / 0.5)
	if _done < 0.0 or _busy_dark:
		return
	_done += delta
	var ends := ENDS_AFTER
	if rule.door.is_finite():
		if not _enters and _done > WAITS:
			_enter()
		if _enters and _route.is_empty():
			_gone = minf(_gone, _done)
		ends = _gone + AFTER_HER
	if _done > ends and index + 1 < stages.size():
		_through_dark(open.bind(index + 1), 1.6)


## She goes through the door, and the light in it takes her.
func _enter() -> void:
	_enters = true
	_gone = INF
	place.take_her(true)
	var on := Vector2(rule.door.x, rule.door.y)
	_route = [on, on - StoneRule.out_of(rule.door.z) * 0.55]


## Whether the back of the mirror stands before her or before where she can go.
func _hidden() -> bool:
	if StoneRule.out_of(glass.z).dot(place.eye.toward()) > 0.0:
		return false
	var her := place.her.position
	return StoneRule.local(glass, Vector2(her.x, her.z)).y > 0.0 and on_glass(place.eye.unproject_position(her + Vector3.UP * 0.4), 0.0)


# --- what the stage shows by itself, without words ---


## When nothing happens for a while, a light touches the thing and does what a finger
## can do, and the thing answers. It stops at the first touch, and it is only shown
## until the player has done it.
func _teach(delta: float) -> void:
	var busy := away() or _done >= 0.0 or _down != Vector2.INF or not _swing.is_empty() or _slides or not _route.is_empty()
	if busy:
		_hand.stop()
	# It is asked every time, so that it also goes away while something else happens.
	var plays := _hand.step(delta, place, glass)
	if busy:
		_idle = 0.0
		return
	_idle += delta
	var open_: bool = _knows.has(rule.ring) and index < 3
	if plays or _idle < (HINT_WALK if open_ and not _did.has("walk") else (HINT_FIRST if _hints == 0 else HINT_AGAIN)):
		return
	_idle = 0.0
	if open_:
		_hints += 1
		_did["walk"] = true
		_hand.touch(Vector2(rule.ring))
	elif rule.shows != "" and not _did.has(rule.shows):
		_hints += 1
		_hand.show_how(rule.shows)
