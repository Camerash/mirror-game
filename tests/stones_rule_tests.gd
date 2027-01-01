extends SceneTree
## The rule (`stones/rule.gd`) and its stages: what the mirror makes,
## where she can walk, when she falls, and that each stage can be solved in the
## number of mirror moves it was made for, and never in fewer.
##
##   godot --headless --path . --script res://tests/stones_rule_tests.gd


## For each stage the fewest moves of the mirror, and one way to do it: where the
## mirror goes, and where she walks then.
const WAYS := [
	[1, [[3.5, 0.5, 1, 1, 0]]],
	[1, [[1.5, 0.5, 1, 0, 3]]],
	[1, [[0.5, 2.5, 0, 0, 3]]],
	[1, [[1.5, 1.5, 0, 0, 5]]],
	[1, [[2.5, 0.5, 3, 4, 2]]],
	[2, [[2.5, 0.5, 1, 1, 2], [2.5, 3.5, 1, 4, 3]]],
	[2, [[2.5, 3.5, 1, 4, 4], [3.5, 2.5, 0, 3, 0]]],
	# Two, when she stays on the gold and it brings her to where a tree was (`StoneRule`).
	[2, [[3.5, 1.5, 2, 3, 3], [2.5, 1.5, 2, 2, 3], [1.5, 1.5, 2, 3, 0]]],
	[4, [[3.5, 3.5, 1, 2, 3], [3.5, 2.5, 1, 2, 2], [3.5, 1.5, 1, 2, 1], [3.5, 0.5, 1, 1, 0]]],
	[4, [[1.5, 2.5, 0, 2, 0], [2.5, 2.5, 0, 3, 0], [3.5, 2.5, 0, 5, 1], [4.5, 2.5, 2, 4, 5]]],
]
var failures := 0
var checks := 0


func _initialize() -> void:
	var stages: Array = JSON.parse_string(FileAccess.get_file_as_string("res://stones/stages.json"))["stages"]
	check(stages.size() == WAYS.size(), "every stage has its solution here")
	for index: int in stages.size():
		var rule := StoneRule.from_map(stages[index])
		var name := "stage %d: " % (index + 1)
		var at: Vector2i = rule.her
		check(rule.rest(rule.mirror).is_equal_approx(rule.mirror), name + "the mirror starts at rest")
		check(rule.path(rule.mirror, at, rule.ring).is_empty(), name + "it is not solved at the start")
		for step: Array in WAYS[index][1]:
			var glass := Vector3(step[0], step[1], step[2] * StoneRule.QUARTER)
			var way := rule.path(glass, at, Vector2i(step[3], step[4]))
			check(not way.is_empty(), name + "she can walk to %d, %d" % [step[3], step[4]])
			at = Vector2i(step[3], step[4])
		check(at == rule.ring, name + "it ends at the real ring")
		var wrong := as_shown(stages[index], index + 1)
		check(wrong == Vector2i.ZERO, name + "land under her did not carry her %d times, and water did %d times" % [wrong.x, wrong.y])
		var fewest := solve(rule)
		check(fewest == WAYS[index][0], name + "fewest mirror moves %d, not %d" % [fewest, WAYS[index][0]])
	_rule()
	print("stones rule: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _rule() -> void:
	var rule := StoneRule.from_map({"map": ["@.*", "...", "T..", "##."], "mirror": [0.5, 1.5, 0]})
	var gold := rule.gold(Vector3(0.5, 1.5, 0.0))
	check(gold == {Vector2i(0, 1): Vector2i(0, 2), Vector2i(1, 0): Vector2i(1, 3)}, "an image stands as far behind the glass, and none where a real stone stands")
	check(rule.ground(Vector3(0.5, 1.5, 0.0)).has(Vector2i(1, 0)), "she can stand on an image")
	check(not rule.ground(Vector3(0.5, 1.5, 0.0)).has(Vector2i(0, 1)), "the image of a tree is full, too")
	check(not rule.gold(Vector3(0.5, 1.5, PI)).has(Vector2i(1, 0)), "the mirror sees with one side only")
	check(rule.gold(Vector3(0.5, 3.5, 0.0)).is_empty(), "nothing before the glass, no image")
	var long := StoneRule.from_map({"map": ["@*.....#"], "mirror": [3.5, 0.5, 1]})
	check(long.gold(Vector3(3.5, 0.5, StoneRule.QUARTER)).is_empty() and long.gold(Vector3(2.5, 0.5, StoneRule.QUARTER)).has(Vector2i(-2, 0)), "however far the stone is, and over the edge of the stage")
	var on := Vector2(1, 0)
	check(rule.carries(Vector3(0.5, 1.5, 0.0), on), "an image carries her")
	check(rule.carries(Vector3(0.5, 1.6, 0.0), on), "a small push does not drop her")
	check(not rule.carries(Vector3(0.5, 1.7, 0.0), on), "it goes away under her")
	check(not rule.carries(Vector3(0.5, 1.5, 0.3), on), "it swings away under her")
	check(rule.carries(Vector3(1.5, 1.5, 0.0), on), "a mirror that slides along itself keeps the same image there")
	check(not rule.carries(Vector3(-0.5, 1.5, 0.0), on), "until its edge has passed")
	check(rule.carries(Vector3(9.0, 9.0, 1.0), Vector2(0, 0)), "a real stone always does")
	check(rule.rest(Vector3(-4.0, 1.9, -0.1)).is_equal_approx(Vector3(-0.5, 1.5, 0.0)), "it rests on a corner of the stage")
	var far := Vector3(9.0, 9.0, 0.0)
	var door := StoneRule.from_map({"map": ["#*@"], "mirror": [0.5, 1.5, 0], "door": [0, 0, 1]})
	check(door.path(far, Vector2i(2, 0), Vector2i(1, 0)).size() == 1, "she walks up to the front of a door")
	check(door.path(far, Vector2i(1, 0), Vector2i(0, 0)).is_empty(), "and not past it")
	check(door.gold(Vector3(1.5, 0.5, -PI * 0.5)).has(Vector2i(3, 0)) and not door.ground(Vector3(1.5, 0.5, -PI * 0.5)).has(Vector2i(3, 0)), "its image is as full as it is")


## What carries her is the land that the picture shows, turned over by the mirror: never a hole
## between two places that are one bank, and never open water. Returns how often each was wrong.
func as_shown(stage: Dictionary, number: int) -> Vector2i:
	var rule := StoneRule.from_map(stage)
	var map: Image = (load("res://assets/sets/stones/land%d_map.png" % number) as Texture2D).get_image()
	var luck := RandomNumberGenerator.new()
	luck.seed = number
	var wrong := Vector2i.ZERO
	for _n: int in 4000:
		var glass := Vector3(luck.randf_range(0.0, rule.size.x - 1.0), luck.randf_range(0.0, rule.size.y - 1.0), luck.randi_range(0, 3) * StoneRule.QUARTER)
		var at := Vector2(luck.randi_range(-3, rule.size.x + 3), luck.randi_range(-3, rule.size.y + 3))
		var seen := StoneRule.local(glass, at)
		if rule.stones.has(Vector2i(at)) or absf(seen.x) > 0.85 or seen.y > -0.16:
			continue
		var from := StoneRule.image_of(glass, at)
		if rule.stones.get(Vector2i(from.round()), false):
			continue
		# The map begins 1.5 places before the first stone (`StonePlace._map_at`).
		var dot := ((from + Vector2(1.5, 1.5)) / Vector2(rule.size.x + 2.0, rule.size.y + 2.0) * Vector2(map.get_size()))
		var inside := map.get_pixelv(Vector2i(dot)).r if Rect2(Vector2.ZERO, map.get_size()).has_point(dot) else 0.0
		var carried := rule.carries(glass, at)
		if inside > 0.68 and not carried:
			wrong.x += 1
		elif inside < 0.46 and carried:
			wrong.y += 1
	return wrong


## Every place where the mirror can go in one drag while she stands on gold: there must be land
## under her all the way.
func rides(rule: StoneRule, glass: Vector3, cell: Vector2i) -> Dictionary:
	var seen := {glass: true}
	var open: Array[Vector3] = [glass]
	while not open.is_empty():
		var at: Vector3 = open.pop_front()
		for way: Vector2i in StoneRule.WAYS:
			var next := at + Vector3(way.x, way.y, 0.0)
			if seen.has(next) or rule.within(next) != next:
				continue
			var held := true
			for share: int in range(1, 21):
				held = held and rule.carries(at.lerp(next, share / 20.0), cell)
			if held:
				seen[next] = true
				open.append(next)
	return seen


## The fewest moves of the mirror from the start to the ring. She may stay on gold as long as
## land is under her all the time.
func solve(rule: StoneRule) -> int:
	var rests: Array[Vector3] = []
	for x: int in rule.size.x + 1:
		for z: int in rule.size.y + 1:
			for turn: int in 4:
				rests.append(Vector3(x - 0.5, z - 0.5, turn * StoneRule.QUARTER))
	var known := {[rule.her, rule.mirror]: 0}
	var open: Array = known.keys()
	while not open.is_empty():
		var state: Array = open.pop_front()
		var moves: int = known[state]
		var cells := rule.reach(state[1], state[0])
		if cells.has(rule.ring):
			return moves
		for cell: Vector2i in cells:
			var on_gold: bool = rule.stones.get(cell, true) != false
			for glass: Vector3 in (rides(rule, state[1], cell).keys() if on_gold else rests):
				var next := [cell, glass]
				if not known.has(next):
					known[next] = moves + 1
					open.append(next)
	return -1


func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(message)
