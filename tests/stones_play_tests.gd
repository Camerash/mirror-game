extends SceneTree
## Plays the stages of stones with a finger, as a player does: slides, turns, walks, falls,
## goes back, turns the view. It holds what the controls must do, not how it looks.
##
##   godot --headless --fixed-fps 20 --path . --script res://tests/stones_play_tests.gd

## For each stage: where the mirror goes (x, z, quarters) and where she walks then.
const WAYS := [
	[[3.5, 0.5, 1, 1, 0]],
	[[1.5, 0.5, 1, 0, 3]],
	[[0.5, 2.5, 0, 0, 3]],
	[[1.5, 1.5, 0, 0, 5]],
	[[2.5, 0.5, 3, 4, 2]],
	[[2.5, 0.5, 1, 1, 2], [2.5, 3.5, 1, 4, 3]],
	[[2.5, 3.5, 1, 4, 4], [3.5, 2.5, 0, 3, 0]],
	[[3.5, 1.5, 2, 3, 3], [2.5, 1.5, 2, 2, 3], [1.5, 1.5, 2, 3, 0]],
	[[3.5, 3.5, 1, 2, 3], [3.5, 2.5, 1, 2, 2], [3.5, 1.5, 1, 2, 1], [3.5, 0.5, 1, 1, 0]],
	[[1.5, 2.5, 0, 2, 0], [2.5, 2.5, 0, 3, 0], [3.5, 2.5, 0, 5, 1], [4.5, 2.5, 2, 4, 5]],
]
## Where she stands on an image in the tests of falls.
const IMAGE := Vector2i(1, 3)
var play: StonePlay
var checks := 0
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	root.size = Vector2i(390, 844)
	play = StonePlay.new()
	root.add_child(play)
	await frames(3)
	for index: int in WAYS.size():
		await _whole_stage(index)
	await _out()
	await _doors()
	await _views()
	await _falls()
	await _stays()
	await _brings()
	await _keeps_steps()
	await _back()
	await _hints()
	print("stones play: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


## Every stage, from its start to the ring, seen from another side each time.
func _whole_stage(index: int) -> void:
	await _open(index, index % 4)
	var name := "stage %d: " % (index + 1)
	for step: Array in WAYS[index]:
		var goal := Vector3(step[0], step[1], step[2] * StoneRule.QUARTER)
		while absf(angle_difference(play.rests.z, goal.z)) > 0.1:
			key(KEY_R)
			await calm()
		if not play.rests.is_equal_approx(goal):
			await slide(Vector2(goal.x - play.rests.x, goal.y - play.rests.y))
		check(play.rests.is_equal_approx(goal), name + "the mirror is where the finger let it go: %s, not %s" % [play.rests, goal])
		check(await whole(), name + "all of it is in the picture")
		await tap(play.place.eye.shown(Vector2(step[3], step[4])))
		await calm()
		check(play.cell == Vector2i(step[3], step[4]), name + "she walked to %d, %d and is at %s" % [step[3], step[4], play.cell])
	check(play._done >= 0.0, name + "it is done")


## Where a stone door stands she goes out through it, and the next stage begins. Until the
## dark comes, a step back brings her back.
func _out() -> void:
	var index := 8
	for goes_back: bool in [true, false]:
		await _open(index, 2)
		var last: Array = WAYS[index].back()
		play._put({"cell": Vector2i(2, 1), "yaw": 0.0, "glass": Vector3(last[0], last[1], last[2] * StoneRule.QUARTER)})
		await tap(play.place.eye.shown(Vector2(play.rule.door.x, play.rule.door.y), 1.0))
		check(not play._route.is_empty(), "a touch on the door sends her to it")
		await calm()
		check(play._done >= 0.0 and play.cell == play.rule.ring, "she comes to the door")
		var near := play.place.her.position.x
		for tick: int in 60:
			if near - play.place.her.position.x < 0.7:
				await frames(1)
		check(near - play.place.her.position.x > 0.7, "she goes through it")
		check(play.index == index, "and the picture stays for a moment")
		if goes_back:
			play.undo()
			await calm()
			check(play.cell == Vector2i(2, 1) and play._done < 0.0 and not play._enters, "back again before the door")
			continue
		await frames(60)
		check(play.index == index + 1, "then the next stage opens")


## A touch on a side of the glass pushes that side away, from wherever it is seen.
func _doors() -> void:
	var wrong := 0
	for view: int in 4:
		for quarter: int in 4:
			for side: float in [-1.0, 1.0]:
				await _open(2, view)
				play._put({"cell": play.rule.her, "yaw": 0.0, "glass": Vector3(2.5, 1.5, quarter * StoneRule.QUARTER)})
				await frames(2)
				var along := StoneRule.along(play.glass.z) * side
				var end := Vector2(play.glass.x, play.glass.y) + along * 0.75
				await tap(play.place.eye.shown(end, 1.45))
				await calm()
				var after := (StoneRule.along(play.rests.z) * side).dot(play.place.eye.toward())
				if after > 0.0:
					wrong += 1
	check(wrong == 0, "a door pushed the wrong way %d of 32 times" % wrong)


func _views() -> void:
	await _open(7, 0)
	for number: int in 4:
		await drag(Vector2(80, 640), Vector2(300, 650))
		await calm()
		check(is_equal_approx(play.place.eye.view, number + 1.0), "a swipe turns the view by one side")
	await drag(Vector2(80, 640), Vector2(110, 645))
	await calm()
	check(is_equal_approx(play.place.eye.view, 4.0), "a short swipe goes back")
	check(play.history.is_empty(), "the view is not a move")
	# On gold she stays where she is when the view turns.
	await _on_image()
	check(play.cell == IMAGE, "she stands on an image")
	await drag(Vector2(80, 700), Vector2(300, 700))
	await calm()
	check(play.cell == IMAGE and play.history.size() == 2, "she still does after the view has turned")


func _falls() -> void:
	for turns: bool in [false, true]:
		await _on_image()
		var glass := play.rests
		if turns:
			key(KEY_R)
		else:
			await slide(Vector2(1, 0))
		await calm()
		check(play.falls == (2 if turns else 1), "she falls when the image goes away under her")
		check(play.cell == IMAGE and play.rests.is_equal_approx(glass), "she and the mirror are back where they were")
		check(play.history.size() == 2, "a fall is no move")
		check(absf(play.place.her.position.y - play.place.height(Vector2(IMAGE), play.glass)) < 0.02, "she stands on the image again")


## The mirror slides along itself, and the same stone is under her all the time.
func _stays() -> void:
	await _on_image()
	await slide(Vector2(0, -1))
	await calm()
	check(play._fall.is_empty() and play.cell == IMAGE and is_equal_approx(play.rests.y, 2.5), "she stays where the image under her stays")


## Whatever the mirror does, as long as land is shown under her she stands on top of it, and it is
## never the image of a piece that goes down into the lake.
func _brings() -> void:
	await _open(8, 0)
	await slide(Vector2(0, 3))
	await calm()
	await tap(play.place.eye.shown(Vector2(2, 3)))
	await calm()
	var luck := RandomNumberGenerator.new()
	luck.seed = 9
	var wrong := 0
	for number: int in 8:
		var eye: StoneEye = play.place.eye
		var from := eye.shown(Vector2(play.glass.x, play.glass.y), 0.7)
		var to := eye.shown(eye.ground(from) + Vector2(luck.randf_range(-0.9, 0.9), luck.randf_range(-0.9, 0.9)))
		button(from, true)
		for share: int in range(1, 13):
			move(from.lerp(to, share / 12.0))
			await process_frame
			var feet := Vector2(play.place.her.position.x, play.place.her.position.z)
			if play._fall.is_empty() and not play._busy_dark and play.rule.carries(play.shown(), feet):
				var at := StoneRule.image_of(play.shown(), feet)
				var sunk: float = 0.0
				for piece: Dictionary in play.place._pieces:
					if piece["cells"].has(Vector2i(at.round())):
						sunk = piece["sunk"]
				if sunk > 0.0 or absf(play.place.her.position.y - play.place.height(feet, play.shown())) > 0.04:
					wrong += 1
		button(to, false)
		await calm()
	check(wrong == 0, "the gold that moves under her was not at her feet in %d pictures" % wrong)


## Real land never has the steps that she makes on gold, and no move of the mirror takes any away.
func _keeps_steps() -> void:
	await _open(8, 0)
	# Without a screen she has no cloth, and her feet tell nobody where they are (`StonePlace._dress`).
	if not play.place.her.motion.stepped.is_connected(play.place._step):
		play.place.her.motion.stepped.connect(play.place._step)
	await slide(Vector2(0, 3))
	await calm()
	await tap(play.place.eye.shown(Vector2(2, 3)))
	await calm()
	var steps: Array = play.place._prints._steps
	var real := steps.filter(func(step: Dictionary) -> bool: return not step["beyond"]).size()
	var gold := steps.size() - real
	check(real > 3 and gold > 1, "she leaves steps on her side (%d) and others on the gold (%d)" % [real, gold])
	await slide(Vector2(1, 0))
	await calm()
	key(KEY_Z)
	await calm()
	check(play.place._prints._steps.size() >= real + gold, "her steps are still there when the mirror has moved")
	play.restart()
	await calm()
	check(play.place._prints._steps.is_empty(), "a new start has fresh snow")


func _back() -> void:
	await _open(3, 0)
	await slide(Vector2(-2, -2))
	await calm()
	await tap(play.place.eye.shown(Vector2(0, 3)))
	await calm()
	check(play.history.size() == 2, "a slide and a walk are two moves")
	for number: int in 3:
		key(KEY_Z)
		await calm()
	check(play.cell == play.rule.her and play.rests.is_equal_approx(play.rule.mirror), "back to the start, move by move")
	await slide(Vector2(-1, 0))
	await calm()
	play.restart()
	await calm()
	check(play.history.is_empty() and play.rests.is_equal_approx(play.rule.mirror), "the stage starts again")
	# A finger that drifts a little keeps the row.
	await slide(Vector2(-2, 0.28))
	check(play.rests.is_equal_approx(play.rule.mirror + Vector3(-2, 0, 0)), "a small drift does not move it to another row")
	# Round the whole circle, near and far: the mirror goes as the finger goes, and never jumps.
	var jump := 0.0
	for far: float in [0.1, 0.3, 0.5, 0.7, 1.0, 2.0]:
		for i in 720:
			var on := Vector2.from_angle(TAU * i / 720.0) * far
			jump = maxf(jump, StonePlay.straight(on).distance_to(StonePlay.straight(Vector2.from_angle(TAU * (i + 1) / 720.0) * far)) / far)
	check(jump < 0.05, "a finger that goes across the rows does not make it jump: %.3f" % jump)


## The light that shows what a finger can do: it comes when nothing happens, moves nothing
## for good, and goes at the first touch.
func _hints() -> void:
	await _open(0, 0)
	var moved := 0.0
	for number: int in 100:
		await process_frame
		moved = maxf(moved, play._hand.nudge.length())
	check(moved > 0.5 and play.rests.is_equal_approx(play.rule.mirror) and play.history.is_empty(), "it slides the mirror and makes no move")
	await frames(10)
	await slide(Vector2(-1, 0))
	check(not play._hand.seen() and play._hand.nudge.length() < 0.01, "it is gone after a touch")
	await frames(50)
	check(play._hand.seen(), "then it touches the ring")
	await tap(play.place.eye.shown(Vector2(play.rule.ring)))
	await frames(12)
	check(not play._hand.seen() and not play._route.is_empty(), "it is gone while she walks")
	await calm()


## She walks out on an image in stage 9.
func _on_image() -> void:
	await _open(8, 0)
	await slide(Vector2(0, 3))
	await tap(play.place.eye.shown(Vector2(IMAGE)))
	await calm()


func _open(index: int, view: int) -> void:
	play.open(index)
	play._busy_dark = false
	play.place.eye.view = view
	play.place.eye.side = view
	await frames(2)


func slide(by: Vector2) -> void:
	var from := play.place.eye.shown(Vector2(play.glass.x, play.glass.y), 0.7)
	await drag(from, play.place.eye.shown(play.place.eye.ground(from) + by))
	await calm()


func drag(from: Vector2, to: Vector2) -> void:
	button(from, true)
	for number: int in 10:
		move(from.lerp(to, (number + 1) / 10.0))
		await process_frame
	button(to, false)


func move(at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(event)


func tap(at: Vector2) -> void:
	button(at, true)
	await process_frame
	button(at, false)


func button(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.pressed = down
	root.push_input(event)


func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event)


## Every stone and every image in the picture, and none under the row of buttons.
func whole() -> bool:
	await frames(24)
	var screen := root.get_visible_rect()
	screen.end.y = play._undo.global_position.y
	for cell: Vector2i in play.rule.stones.keys() + play.rule.gold(play.rests).keys():
		if not screen.grow(-10.0).has_point(play.place.eye.shown(Vector2(cell))):
			return false
	return true


func calm() -> void:
	for number: int in 600:
		await process_frame
		if not play.away() and play._swing.is_empty() and not play._slides and play._route.is_empty() and play.place.eye.view == play.place.eye.side:
			return
	check(false, "it never came to rest")


func frames(count: int) -> void:
	for number: int in count:
		await process_frame


func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(message)
