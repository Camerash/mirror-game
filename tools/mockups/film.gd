extends SceneTree
## Plays one stage of the stones with a real finger and takes pictures of it. For mock-ups: no
## check and no part of the game. How to use it: docs/art/mockups.md.
##
##   godot --path PROJECT --fixed-fps 30 -s res://tools/mockups/film.gd -- \
##       OUT_DIR WIDTH HEIGHT SCALE EVERY STAGE "uniform=number,uniform=number" "words"
##
## EVERY: 0 saves only the shots, 1 each picture (f00000.jpg ...), 2 each second one.
##
## Words, done one after another. x and z are places of the grid, as in stages.json.
##   skip             play on without drawing (quick)
##   film             draw again. Needed before the first shot
##   wait:N           N pictures go by
##   still:N          N pictures go by and are not saved
##   slide:X,Z,N      drag the mirror by X,Z places in N pictures, then let go
##   hold:X,Z,N       the same, but the finger stays down
##   push:-1          touch the left side of the mirror (1: the right side), which turns it
##   swipe:P          swipe sideways by P points, which turns the view
##   tap:X,Z          touch a place, so that she walks there
##   her:X,Z          put her on a place at once
##   key:R            press a key (key:Shift+R)
##   shot:NAME        save NAME.png at full quality

var play: StonePlay
var out := ""
var every := 1
var asked := 1
var passed := 0
var made := 0
var finger := Node2D.new()


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() < 8:
		printerr("film.gd: 8 arguments are needed, see the top of the file")
		quit(1)
		return
	out = a[0]
	asked = int(a[4])
	every = asked
	root.size = Vector2i(int(a[1]), int(a[2]))
	play = StonePlay.new(int(a[5]) - 1)
	root.add_child(play)
	root.content_scale_factor = float(a[3])
	play._frame()
	if not choose(a[6]):
		quit(1)
		return
	var layer := CanvasLayer.new()
	layer.layer = 50
	root.add_child(layer)
	layer.add_child(finger)
	finger.visible = false
	finger.draw.connect(func() -> void:
		finger.draw_circle(Vector2.ZERO, 15.0, Color(1, 1, 1, 0.38), true, -1.0, true)
		finger.draw_arc(Vector2.ZERO, 15.0, 0, TAU, 40, Color(1, 1, 1, 0.8), 1.5, true))
	for word: String in a[7].split(" ", false):
		await do(word.get_slice(":", 0), word.get_slice(":", 1))
	quit()


## Sets the switches of the look on every material that knows them. A switch that no shader knows
## would make a picture of the wrong look without a word, so it stops the run.
func choose(text: String) -> bool:
	for pair: String in text.split(",", false):
		var key := pair.get_slice("=", 0)
		var known := false
		for material: ShaderMaterial in play.place._all():
			for uniform: Dictionary in material.shader.get_shader_uniform_list():
				if uniform["name"] == key:
					material.set_shader_parameter(key, float(pair.get_slice("=", 1)))
					known = true
		if not known:
			printerr("film.gd: ERROR no shader has the uniform ", key)
			return false
	return true


func do(what: String, arg: String) -> void:
	var p := arg.split_floats(",")
	var eye: StoneEye = play.place.eye
	match what:
		"skip":
			every = 0
			RenderingServer.render_loop_enabled = false
		"film":
			RenderingServer.render_loop_enabled = true
			await go(2)
			every = asked
		"wait":
			await go(int(arg))
		"still":
			every = 0
			await go(int(arg))
			every = asked
		"slide", "hold":
			var from := eye.shown(Vector2(play.glass.x, play.glass.y), 0.7)
			var to := eye.shown(eye.ground(from) + Vector2(p[0], p[1]))
			if what == "slide":
				await drag(from, to, int(p[2]))
			else:
				button(from, true)
				for i in int(p[2]):
					move(from.lerp(to, (i + 1.0) / p[2]))
					await go(1)
		"swipe":
			var size := root.get_visible_rect().size
			var half := Vector2(p[0] * 0.5, 0.0)
			var middle := Vector2(size.x * 0.5, size.y * 0.80)
			await drag(middle - half, middle + half, 24)
		"tap":
			await press(eye.shown(Vector2(p[0], p[1]), p[2] if p.size() > 2 else 0.0))
		"push":
			var along := StoneRule.along(play.glass.z)
			var middle := Vector2(play.glass.x, play.glass.y)
			if signf(eye.shown(middle + along).x - eye.shown(middle).x) != signf(p[0]):
				along = -along
			await press(eye.shown(middle + along * 0.75, 1.2))
		"her":
			play._put({"cell": Vector2i(int(p[0]), int(p[1])), "yaw": PI * 0.25, "glass": play.glass})
		"key":
			var e := InputEventKey.new()
			e.shift_pressed = arg.begins_with("Shift+")
			e.keycode = OS.find_keycode_from_string(arg.trim_prefix("Shift+"))
			e.pressed = true
			root.push_input(e)
		"shot":
			await process_frame
			root.get_texture().get_image().save_png(out + "/" + arg + ".png")
		_:
			printerr("film.gd: ERROR unknown word ", what)


func go(count: int) -> void:
	for i in count:
		if every > 1:
			# Pictures that are not saved need not be drawn (this needs --fixed-fps).
			RenderingServer.render_loop_enabled = (passed + 1) % every == 0
		await process_frame
		passed += 1
		if every > 0 and passed % every == 0:
			root.get_texture().get_image().save_jpg("%s/f%05d.jpg" % [out, made], 0.93)
			made += 1


func press(at: Vector2) -> void:
	finger.position = at
	finger.visible = true
	await go(5)
	button(at, true)
	await go(3)
	button(at, false)
	await go(4)
	finger.visible = false


func drag(from: Vector2, to: Vector2, count: int) -> void:
	finger.position = from
	finger.visible = true
	await go(5)
	button(from, true)
	for i in count:
		move(from.lerp(to, smoothstep(0.0, 1.0, (i + 1.0) / count)))
		await go(1)
	await go(3)
	button(to, false)
	await go(3)
	finger.visible = false


func move(at: Vector2) -> void:
	finger.position = at
	var e := InputEventMouseMotion.new()
	e.position = at * root.content_scale_factor
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(e)


func button(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = at * root.content_scale_factor
	e.pressed = down
	root.push_input(e)
