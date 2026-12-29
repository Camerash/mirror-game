extends SceneTree
## The places where she meets her sister, and the landings: the way each is meant to be solved,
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
	await _corner()
	await _turn()
	await _landings()
	_landings_search()
	await _hand_over()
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

func _turn() -> void:
	await load_level("23_the_turn")
	await press_mirror_button()
	await slide(2, -1.5 - (game.mirror["pivot"] as Vector3).z)
	check(await walk(Vector3(0, 0, -3)), "The turn: the first bridge reaches the bank")
	check(not game.request_walk(game.meeting.goal), "The turn: the ring is still cut off")
	await point(Vector3.RIGHT)
	check(await walk(game.meeting.goal), "The turn: a turn swings the bridge to the ring")
	await slide(2, -3.0 - (game.mirror["pivot"] as Vector3).z)
	await slide(0, 3.5 - (game.mirror["pivot"] as Vector3).x)
	await frames(30)
	check(game.phase == "complete", "The turn: a slide makes the ring whole and they meet")

const FIRST := Vector3(-2.5, 0, 0)
const MIDDLE := Vector3(-2.5, 0, -2.5)
const FAR := Vector3(-2.5, 0, -5)
const TOP := Vector3(-5, 0, -5)
const RING := Vector3(-5, 0, -2.5)

## She is on the landing whose middle is `place`.
func on(place: Vector3) -> bool:
	var feet: Vector3 = game.walker.position
	return maxf(absf(feet.x - place.x), absf(feet.z - place.z)) < 0.5 and absf(feet.y) < 0.05

func _landings() -> void:
	await load_level("25_landings")
	# A finger that lands in the water close beside the ground means the ground.
	var beside: Variant = game._floor_point(game.camera.unproject_position(Vector3(0.95, 0, 0)))
	check(beside != null and Game.Geometry.walkable(beside, game.solids), "The landings: a tap close beside a landing means it")
	check(game._floor_point(game.camera.unproject_position(Vector3(2.4, 0, 0))) == null, "The landings: a tap out on the water means nothing")
	check(not game.request_walk(MIDDLE) and not game.request_walk(RING), "The landings: the bridges on are down")
	await press_mirror_button()
	check(pivot_is(FIRST), "The landings: the mirror stands on the landing nearest to her")
	for index: int in 900:
		if game.two_lights._open >= 1.0:
			break
		await process_frame
	var on_glass: Variant = game._floor_point(game.camera.unproject_position(FIRST + Vector3.UP * 1.2))
	check(on_glass != null and maxf(absf(on_glass.x - FIRST.x), absf(on_glass.z - FIRST.z)) < 0.5, "The landings: a tap on the glass sends her to it: %s" % on_glass)
	await slide(2, -5.0)
	check(pivot_is(FAR) and game.phase == "play" and not game.request_walk(RING), "The landings: the ring closes with the mirror at the far landing, and she cannot get there")
	await slide(2, 4.0)
	check(pivot_is(FIRST), "The landings: a mirror let go on the way glides on to a landing")
	check(await walk(MIDDLE) and on(MIDDLE), "The landings: the first bridge, seen in the mirror, leads on")
	await slide(2, -5.0)
	check(on(MIDDLE) and await walk(TOP) and on(TOP), "The landings: with the mirror far off, a landing that is not there")
	check(not game.request_walk(RING), "The landings: from it there is no way on yet")
	await press_mirror_button()
	for index: int in 600:
		if game.phase == "play" and game.mirror.get("enabled", false):
			break
		await process_frame
	await direct_settled()
	check(on(TOP) and pivot_is(FAR), "The landings: without the mirror she falls, and the last change is taken back")
	await slide(2, 2.5)
	check(on(TOP) and pivot_is(MIDDLE), "The landings: she stays while the place changes round her")
	await _real_ground()
	check(await walk(RING) and on(RING), "The landings: the bridge that she crossed first now leads to the ring")
	check(game.phase == "complete", "The landings: at the ring she has arrived")

## What is drawn as solid ground beyond the mirror is what she can walk to.
func _real_ground() -> void:
	for index: int in 120:
		if not game.two_lights._turns:
			break
		await process_frame
	var copy: RefCounted = game.two_lights._copies[game.two_lights._now]
	check(copy.stand.is_equal_approx(MIDDLE) and copy.holds_her and copy.holds_ring, "The landings: the picture of the new place has come")
	var parts: Array[Dictionary] = Game.Geometry.grounds(game.level, game.mirror, game.walker.position)
	for part: Dictionary in parts:
		var middle: Vector2 = part["rect"].get_center()
		var there: Vector3 = Vector3(middle.x, 0, middle.y)
		check(Game.Geometry.walkable(there, game.solids), "The landings: ground is drawn where the rules have it: %s" % there)
		check(part["joined"] == not game.navigation.route(game.walker.position, there).is_empty(), "The landings: what hangs together is what she can walk to: %s" % there)
	check(copy.sures.size() == 3, "The landings: two landings and the bridge between them are real: %d" % copy.sures.size())

## Every way to play it, by the rules alone: the fewest changes of the mirror
## that lead her to the ring.
func _landings_search() -> void:
	var level: Dictionary = Game.Levels.load_level("res://levels/25_landings.json")
	var base := MirrorRules.normalized(level["mirror"])
	var places := MirrorRules.stands(base)
	var face: Vector3 = Vector3(-1, 0, -1).normalized() * float(level["apart"])
	var spots: Array[Vector3] = []
	for middle: Vector3 in [Vector3.ZERO, FIRST, MIDDLE, FAR, TOP, RING]:
		spots.append(middle - face)
	# For the mirror down (0) and for each place of it: which spots lie together.
	var leads: Array = []
	for index: int in places.size() + 1:
		var state := base.duplicate(true)
		state["enabled"] = index > 0
		if index > 0:
			state["pivot"] = places[index - 1]
		var solids: Array[Dictionary] = Game.Geometry.generate(level, MirrorRules.sync(state))
		var graph: RefCounted = Game.Navigation.new()
		graph.rebuild(solids)
		var rows: Array = []
		for from: Vector3 in spots:
			var row: Array[int] = []
			for to: int in spots.size():
				if Game.Geometry.walkable(from, solids) and Game.Geometry.walkable(spots[to], solids) and not graph.route(from, spots[to]).is_empty():
					row.append(to)
			rows.append(row)
		leads.append(rows)
	var ring := 5
	var seen := {Vector2i(0, 0): 0}
	var line: Array[Vector2i] = [Vector2i(0, 0)]
	var fewest := -1
	while not line.is_empty() and fewest < 0:
		var now: Vector2i = line.pop_front()
		for spot: int in leads[now.x][now.y]:
			if spot == ring and now.x > 0:
				fewest = seen[now]
				break
			for next: int in leads.size():
				# Down it can only be raised where she is nearest.
				if now.x == 0 and next > 0 and not places[next - 1].is_equal_approx(MirrorRules.nearest_stand(base, spots[spot])):
					continue
				var then := Vector2i(next, spot)
				if (leads[next][spot] as Array).is_empty() or seen.has(then):
					continue
				seen[then] = seen[now] + 1
				line.append(then)
	check(fewest == 3, "The landings: three changes of the mirror lead to the ring, and no fewer: %d" % fewest)

## From a drawn place the picture fills with light, and the next place is behind it.
func _hand_over() -> void:
	await load_level("24_bridge")
	game._begin_sweep()
	check(not game.can_edit(), "The hand-over: nothing can be changed while the light comes")
	for index: int in 400:
		if game.level_index == Game.LEVEL_PATHS.find("res://levels/25_landings.json") and is_zero_approx(game.dark_veil.color.a):
			break
		await process_frame
	check(game.level_index == Game.LEVEL_PATHS.find("res://levels/25_landings.json") and game.phase == "play" and is_zero_approx(game.dark_veil.color.a), "The hand-over: the light goes and she can play on")

func _order() -> void:
	for index: int in Game.DRAWN_PATHS.size():
		game.level_index = Game.LEVEL_PATHS.find(Game.DRAWN_PATHS[index])
		check(game._next_index() == Game.LEVEL_PATHS.find(Game.DRAWN_PATHS[(index + 1) % Game.DRAWN_PATHS.size()]), "The drawn places go round: " + Game.DRAWN_PATHS[index])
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
