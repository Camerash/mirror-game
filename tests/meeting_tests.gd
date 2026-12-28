extends SceneTree
## The places where she meets her sister: the way each is meant to be solved,
## through the player's own controls, and the near misses that must not end it.

const Game := preload("res://game.gd")
const MirrorRules := preload("res://core/mirror_state.gd")

var game: Node3D
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(message)

func frames(count: int) -> void:
	for index: int in count:
		await process_frame

func load_level(file: String) -> void:
	game.load_level(Game.LEVEL_PATHS.find("res://levels/%s.json" % file))
	await direct_settled()

func pivot_is(place: Vector3) -> bool:
	return (game.mirror["pivot"] as Vector3).is_equal_approx(place)

## Walks to `target` and waits until she has stopped and turned.
func walk(target: Vector3) -> bool:
	if not game.request_walk(target):
		return false
	for index: int in 900:
		if game.walker.route.is_empty():
			break
		await process_frame
	await frames(30)
	return true

func run() -> void:
	game = Game.new()
	game.direct_controls = true
	game.auto_advance = false
	root.add_child(game)
	await frames(2)
	await _halfway()
	await _look_back()
	await _corner()
	_order()
	game.queue_free()
	await frames(1)
	print("Meeting tests: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func _halfway() -> void:
	await load_level("20_halfway")
	check(await walk(game.meeting.goal), "Halfway: she can walk to the half ring")
	check(game.phase == "play", "Halfway: the half ring alone ends nothing")
	await load_level("20_halfway")
	await press_mirror_button()
	check(pivot_is(Vector3(0.5, 0, 0)) and not game.meeting.aligned(game.mirror), "Halfway: the first raise does not make the ring whole")
	await slide(0, 2.0)
	check(pivot_is(Vector3(2.5, 0, 0)) and game.meeting.aligned(game.mirror), "Halfway: a slide to the broken end makes it whole")
	check(game.phase == "play", "Halfway: they have not met yet")
	await walk(game.meeting.goal)
	check(game.phase == "complete", "Halfway: they meet at the glass")

func _look_back() -> void:
	await load_level("21_look_back")
	check(not game.request_walk(game.meeting.goal), "Look back: the far side is cut off")
	await press_mirror_button()
	await slide(0, 2.5 - (game.mirror["pivot"] as Vector3).x)
	check(await walk(game.meeting.goal), "Look back: the copy bridges the gap")
	check(game.phase == "play" and not game.meeting.aligned(game.mirror), "Look back: the bridge does not make the ring whole")
	await press_mirror_button()
	check(game.phase == "play" and game.walker.position.distance_to(game.meeting.spot()) < 0.1, "Look back: she stands on real ground when the bridge goes")
	await press_mirror_button()
	await frames(30)
	check(pivot_is(Vector3(5.5, 0, 0)) and game.phase == "complete", "Look back: raised at the ring, the mirror looks back and they meet")

func _corner() -> void:
	await load_level("22_the_corner")
	await press_mirror_button()
	await slide(0, 2.5 - (game.mirror["pivot"] as Vector3).x)
	check(await walk(game.meeting.goal), "The corner: the copy bridges the gap")
	await press_mirror_button()
	await press_mirror_button()
	check(pivot_is(game.meeting.goal) and game.phase == "play", "The corner: the mirror stands in the ring but does not look the right way")
	await point(game.meeting.face)
	check(game.meeting.aligned(game.mirror), "The corner: one turn makes the ring whole")
	await frames(30)
	check(game.phase == "complete", "The corner: they meet")

func _order() -> void:
	for index: int in Game.MEET_PATHS.size():
		game.level_index = Game.LEVEL_PATHS.find(Game.MEET_PATHS[index])
		var next := Game.LEVEL_PATHS.find(Game.MEET_PATHS[index + 1]) if index + 1 < Game.MEET_PATHS.size() else -1
		check(game._next_index() == next, "The places follow each other: " + Game.MEET_PATHS[index])
	game.level_index = Game.PUZZLE_PATHS.size() - 1
	check(game._next_index() == -1, "The play order does not run into the trial places")

func direct_settled() -> void:
	## Waits until a direct action has applied (or gone back) and the stage
	## has settled again.
	for index: int in 600:
		if game.phase != "preview" and game.pending.is_empty() and game.settle_frames == 0 and not game.camera.busy:
			return
		await process_frame


func press_mirror_button() -> void:
	game.bar.action_requested.emit("mirror_toggle", null)
	await direct_settled()


func slide(axis: int, units: float) -> void:
	## A glass slide (x or z) is held, dragged until the mirror goes `units`
	## along one axis, and let go. The lift knob (y) is held, pushed once for
	## each unit of height, and let go.
	var start: Vector2 = game.bar.centre
	var kind := "lift" if axis == 1 else "move"
	game.begin_grip(kind, start)
	if axis == 1:
		for step: int in roundi(absf(units)):
			game.lift_by(int(signf(units)), 0)
	else:
		var pivot: Vector3 = game.mirror["pivot"]
		var world: Vector3 = [Vector3.RIGHT, Vector3.UP, Vector3.BACK][axis] * units
		var finish: Vector2 = start + game.camera.unproject_position(pivot + world) - game.camera.unproject_position(pivot)
		for step: int in range(1, 13):
			game._drag(start.lerp(finish, step / 12.0))
			await process_frame
	await frames(8)
	game.end_grip(kind)
	await direct_settled()


func point(direction: Vector3) -> void:
	## The turn knob is held, asks for a grid direction, and is let go.
	var faced: Dictionary = MirrorRules.faced(game.mirror, direction)
	game.begin_grip("turn", game.bar.centre)
	game.aim_to(faced["yaw"], faced["pitch"])
	await frames(8)
	game.end_grip("turn")
	await direct_settled()
