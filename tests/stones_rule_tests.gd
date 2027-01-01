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
	[3, [[3.5, 1.5, 2, 3, 3], [2.5, 1.5, 2, 2, 3], [1.5, 1.5, 2, 3, 0]]],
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


## The fewest moves of the mirror from the start to the ring. She may stay on gold
## as long as the same stone is under her while the mirror slides along itself.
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
			for glass: Vector3 in rests:
				if rule.stones.get(cell, true) != false:
					var slide := Vector2(glass.x - state[1].x, glass.y - state[1].y)
					if glass.z != state[1].z or absf(slide.dot(StoneRule.out_of(glass.z))) > 0.01 or slide.length() > 1.01 or not rule.carries(glass, cell):
						continue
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
