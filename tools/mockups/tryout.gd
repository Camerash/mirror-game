extends Node
## Lets the owner play one stage of stones and switch its looks while they play. It is the
## main scene of a test app that `mac_app.sh` makes from a copy; the game never uses it.
##
## The stage and the switches come from a list (`stage9_looks/tryout.json`): every switch has
## a name, the uniform it sets on each material that knows it, its choices in order, and a key
## that goes to the next one. In place of a uniform a switch can name what it `does` (`_does`).
##
## With `"measure": SECONDS` in the list (`speed.json`) the app first goes by itself through every
## choice, one at a time, and stays that long on each. `speed.txt` says how long the pictures took.

const LIST := "res://tools/mockups/tryout.json"
const MUSIC := preload("res://assets/audio/ambient_loop.wav")
## As in `app.gd`: the shape of a phone, in points.
const WINDOW := Vector2(400, 866)
const PALE := 0.55
const SPEED := "user://speed.txt"

var play: StonePlay
var stage := 0
var switches: Array = []
## Which choice of each switch is on.
var chosen: Array[int] = []
var _row := HFlowContainer.new()
var _buttons: Array = []
var _on := StyleBoxFlat.new()
var _off := StyleBoxEmpty.new()
var _took: Array[float] = []
var _since := 0.0
## What is still to be measured by itself: the switch and the choice. And the seconds for each.
var _to_measure: Array[Vector2i] = []
var _each := 5.0
var _pipelines := 0
var _last := 0
var _lake_on := true


func _ready() -> void:
	var list: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LIST))
	stage = int(list["stage"]) - 1
	switches = list["switches"]
	_shape_window()
	play = StonePlay.new(stage)
	add_child(play)
	# The stages after this one are not part of the test.
	play.stages.resize(stage + 1)
	var music := AudioStreamPlayer.new()
	music.stream = MUSIC
	music.bus = "Music"
	add_child(music)
	music.play()
	_build()
	for number: int in switches.size():
		chosen.append(0)
		choose(number, int(switches[number].get("first", 0)))
	if list.has("measure"):
		_each = float(list["measure"])
		_to_measure.append(Vector2i(0, chosen[0]))
		for number: int in switches.size():
			for choice: int in switches[number]["choices"].size():
				if choice != chosen[number]:
					_to_measure.append(Vector2i(number, choice))
	_write("start %s, screen %s at %.0f, %s" % [Time.get_datetime_string_from_system(), get_window().size, DisplayServer.screen_get_refresh_rate(), RenderingServer.get_video_adapter_name()])


## It starts again after she has gone through the door.
func _process(_delta: float) -> void:
	# By the clock: the engine never tells of more than 0.13 seconds.
	var now := Time.get_ticks_usec()
	if _last > 0:
		_measure((now - _last) / 1000000.0)
	_last = now
	if play._done > play._gone + StonePlay.AFTER_HER and not play._busy_dark:
		play._through_dark(play.open.bind(stage), 1.6)


## Writes down how long the pictures take, as nobody has measured it on a phone: for every few
## seconds the mean, the middle one, the slowest in a hundred and the slowest, in milliseconds,
## then the time of the scripts and which choice of each switch was on. A single long one gets its
## own line, with what may have caused it.
func _measure(delta: float) -> void:
	var compiled := 0
	for what: Performance.Monitor in [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]:
		compiled += int(Performance.get_monitor(what))
	if delta > 0.050:
		_write("long %.0f  scripts %.1f  pipelines %d  drag %s  at %.1f" % [delta * 1000.0, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, compiled - _pipelines, not play._drag.is_empty(), Time.get_ticks_msec() / 1000.0])
	_pipelines = compiled
	_since += delta
	if _since <= 0.0:
		return
	_took.append(delta * 1000.0)
	if _since < _each:
		return
	var mean := _since * 1000.0 / _took.size()
	_took.sort()
	var on := PackedStringArray()
	for number: int in switches.size():
		on.append("%s %s" % [switches[number]["name"], switches[number]["choices"][chosen[number]][0]])
	_write("%.1f  %.1f %.1f %.1f  scripts %.1f  %s%s" % [mean, _took[_took.size() / 2], _took[int(_took.size() * 0.99)], _took[-1], Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, ", ".join(on), "  by itself" if not _to_measure.is_empty() else ""])
	_took.clear()
	_since = 0.0
	if _to_measure.is_empty():
		return
	var last: Vector2i = _to_measure.pop_front()
	choose(last.x, int(switches[last.x].get("first", 0)))
	if not _to_measure.is_empty():
		choose(_to_measure[0].x, _to_measure[0].y)
		# The change itself takes time, and is not what is asked.
		_since = -0.5


func _write(line: String) -> void:
	var file := FileAccess.open(SPEED, FileAccess.READ_WRITE if FileAccess.file_exists(SPEED) else FileAccess.WRITE)
	if file:
		file.seek_end()
		file.store_line(line)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		for number: int in switches.size():
			if OS.find_keycode_from_string(switches[number]["key"]) == event.keycode:
				choose(number, (chosen[number] + 1) % switches[number]["choices"].size())
				get_viewport().set_input_as_handled()


func choose(number: int, choice: int) -> void:
	chosen[number] = choice
	_show_choice(number, choice)
	if switches[number].has("does"):
		_does(switches[number]["does"], float(switches[number]["choices"][choice][1]))
		return
	var key: String = switches[number]["uniform"]
	var known := false
	for material: ShaderMaterial in play.place._all():
		for uniform: Dictionary in material.shader.get_shader_uniform_list():
			if uniform["name"] == key:
				material.set_shader_parameter(key, float(switches[number]["choices"][choice][1]))
				known = true
	if not known:
		push_error("tryout: no shader has the uniform " + key)


## What is not a uniform.
func _does(what: String, value: float) -> void:
	var view := get_viewport()
	match what:
		"glass":
			play.place.ice_blends = value > 0.5
		"dots":
			view.scaling_3d_scale = value
			var chip := RenderingServer.get_rendering_device()
			# Apple's own way keeps lines sharp. Elsewhere the mobile renderer has only a plain stretch.
			var sharp := value < 1.0 and chip and chip.has_feature(RenderingDevice.SUPPORTS_METALFX_SPATIAL)
			view.scaling_3d_mode = Viewport.SCALING_3D_MODE_METALFX_SPATIAL if sharp else Viewport.SCALING_3D_MODE_BILINEAR
		"edges":
			view.msaa_3d = Viewport.MSAA_4X if value > 2.0 else Viewport.MSAA_2X
		"lake":
			# Only to see what the lake's own view costs: it then keeps its last picture.
			if _lake_on != (value > 0.5):
				_lake_on = not _lake_on
				RenderingServer.viewport_set_active(play.place.ice.view.get_viewport_rid(), _lake_on)
		_:
			push_error("tryout: nothing does " + what)


func _show_choice(number: int, choice: int) -> void:
	for other: int in _buttons[number].size():
		var button: Button = _buttons[number][other]
		button.modulate.a = 1.0 if other == choice else PALE
		for state: String in ["normal", "hover", "pressed"]:
			button.add_theme_stylebox_override(state, _on if other == choice else _off)


func _build() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_on.bg_color = Color(UiStyle.SNOW, 0.20)
	_on.set_corner_radius_all(12)
	# Both have the same size, so that nothing moves when a choice changes.
	for box: StyleBox in [_on, _off]:
		box.set_content_margin_all(0.0)
		box.content_margin_left = 10.0
		box.content_margin_right = 10.0
	_row.theme = UiStyle.theme()
	_row.alignment = FlowContainer.ALIGNMENT_CENTER
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_theme_constant_override("h_separation", 20)
	_row.add_theme_constant_override("v_separation", 2)
	layer.add_child(_row)
	for number: int in switches.size():
		var one := HBoxContainer.new()
		one.mouse_filter = Control.MOUSE_FILTER_IGNORE
		one.add_theme_constant_override("separation", 2)
		one.add_child(UiStyle.label(switches[number]["name"], "small", UiStyle.SNOW))
		one.add_child(_space(4.0))
		var made: Array[Button] = []
		for choice: int in switches[number]["choices"].size():
			var button := Button.new()
			button.text = switches[number]["choices"][choice][0]
			button.focus_mode = Control.FOCUS_NONE
			button.custom_minimum_size = Vector2(44.0, 44.0)
			button.add_theme_font_size_override("font_size", 18)
			for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
				button.add_theme_color_override(state, UiStyle.SNOW)
			button.pressed.connect(choose.bind(number, choice))
			one.add_child(button)
			made.append(button)
		_buttons.append(made)
		_row.add_child(one)
	get_viewport().size_changed.connect(_place_row)
	_place_row.call_deferred()


func _space(wide: float) -> Control:
	var space := Control.new()
	space.custom_minimum_size.x = wide
	return space


func _place_row() -> void:
	_row.position = Vector2(8.0, 56.0)
	_row.size = Vector2(_row.get_viewport_rect().size.x - 16.0, 0.0)


func _shape_window() -> void:
	if DisplayServer.get_name() == "headless" or OS.has_feature("mobile") or "--keep-window" in OS.get_cmdline_user_args():
		return
	var size := WINDOW * DisplayServer.screen_get_scale()
	var usable := Vector2(DisplayServer.screen_get_usable_rect().size) * 0.95
	size *= minf(1.0, minf(usable.x / size.x, usable.y / size.y))
	get_window().size = Vector2i(size.round())
	get_window().move_to_center()
