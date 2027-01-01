class_name StoneRule
extends RefCounted
## The rule of the stones, with no picture and no input:
## - The stones of a stage are real. They stand on a grid and never move.
## - The mirror is two stones wide. It stands on a corner between stones and
##   looks one of four ways. It can go to every corner of the stage.
## - It reflects the real stones straight before it, however far they are.
##   Each has its image (gold) as far behind the glass. Where a real stone
##   stands already, there is no image.
## - She walks on real stones and on images. A stone with a tree is full, and so
##   is its image. But she is real: where the mirror brings the image of a tree to her, the
##   tree gives way, and she stands on its land.
## - When the image under her goes, she falls.
##
## A place is (x, z) in stones. A mirror is Vector3(x, z, angle): with angle 0 it
## looks along z, and a quarter more looks along x. Only a mirror that has come to
## rest has cells of gold; `image_of` and `carries` also work while it moves.

## Farther than any stage is long: what bounds an image is the width of the mirror alone.
const DEEP := 24.0
const QUARTER := PI * 0.5
const WAYS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
## At a shore the land carries her as far as this from the middle of its place.
const HOLDS := 0.36
## So much room she needs before the ice. When it comes nearer it takes her place.
const BODY := 0.15

var size := Vector2i.ZERO
## Which stage it is, counted from 1: its land has the same number.
var number := 0
## Every real stone, and true where a tree fills it.
var stones := {}
var her := Vector2i.ZERO
var ring := Vector2i.ZERO
## Where the mirror stands when the stage begins.
var mirror := Vector3.ZERO
## The place that a stone door fills (x, z) and the way it looks, or INF. The ring is the
## place before it, and from there she goes out through it. In the puzzle it is as a tree.
var door := Vector3.INF
## What the stage is there to teach: "slide", "turn", "view" or nothing.
var shows := ""


static func from_map(stage: Dictionary) -> StoneRule:
	var made := StoneRule.new()
	var map: Array = stage["map"]
	made.size = Vector2i((map[0] as String).length(), map.size())
	for z: int in made.size.y:
		for x: int in made.size.x:
			var mark := (map[z] as String)[x]
			if mark == ".":
				continue
			made.stones[Vector2i(x, z)] = mark == "T"
			if mark == "@":
				made.her = Vector2i(x, z)
			elif mark == "*":
				made.ring = Vector2i(x, z)
	made.mirror = Vector3(stage["mirror"][0], stage["mirror"][1], float(stage["mirror"][2]) * QUARTER)
	if stage.has("door"):
		made.door = Vector3(stage["door"][0], stage["door"][1], float(stage["door"][2]) * QUARTER)
		made.stones[Vector2i(stage["door"][0], stage["door"][1])] = true
	made.shows = stage.get("shows", "")
	return made


## The way the glass looks, and the way along it.
static func out_of(angle: float) -> Vector2:
	return Vector2(sin(angle), cos(angle))


static func along(angle: float) -> Vector2:
	return Vector2(cos(angle), -sin(angle))


## A place seen from the mirror: how far along the glass, and how far before it.
static func local(glass: Vector3, at: Vector2) -> Vector2:
	var off := at - Vector2(glass.x, glass.y)
	return Vector2(off.dot(along(glass.z)), off.dot(out_of(glass.z)))


static func image_of(glass: Vector3, at: Vector2) -> Vector2:
	return at - out_of(glass.z) * 2.0 * local(glass, at).y


## Whether the glass reflects what is at a place that it sees from there.
static func reflects(from_glass: Vector2, slack := 0.01) -> bool:
	return absf(from_glass.x) < 1.0 - slack and from_glass.y > 0.0 and from_glass.y < DEEP


## The nearest place where the mirror can rest.
func rest(glass: Vector3) -> Vector3:
	var kept := within(glass)
	return Vector3(roundf(kept.x - 0.5) + 0.5, roundf(kept.y - 0.5) + 0.5, wrapf(roundf(kept.z / QUARTER), 0.0, 4.0) * QUARTER)


func within(glass: Vector3) -> Vector3:
	return Vector3(clampf(glass.x, -0.5, size.x - 0.5), clampf(glass.y, -0.5, size.y - 0.5), glass.z)


## The images that a mirror at rest makes: each cell, and the stone it comes from.
func gold(glass: Vector3) -> Dictionary:
	var made := {}
	for stone: Vector2i in stones:
		if reflects(local(glass, stone)):
			var cell := Vector2i(image_of(glass, stone).round())
			if not stones.has(cell):
				made[cell] = stone
	return made


## Where she can stand: each cell, and whether it is real.
func ground(glass: Vector3) -> Dictionary:
	var free := {}
	for stone: Vector2i in stones:
		if not stones[stone]:
			free[stone] = true
	var images := gold(glass)
	for cell: Vector2i in images:
		if not stones[images[cell]]:
			free[cell] = false
	return free


## The cells from `from` to `to`, without the first, or [] when there is no way.
func path(glass: Vector3, from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var before := reach(glass, from)
	var cells: Array[Vector2i] = []
	if not before.has(to):
		return cells
	var at := to
	while at != from:
		cells.push_front(at)
		at = before[at]
	return cells


## Every cell that she can walk to, and the one she comes from.
func reach(glass: Vector3, from: Vector2i) -> Dictionary:
	var free := ground(glass)
	var before := {from: from}
	var open: Array[Vector2i] = [from]
	while not open.is_empty():
		var at: Vector2i = open.pop_front()
		for way: Vector2i in WAYS:
			var next := at + way
			if free.has(next) and not before.has(next):
				before[next] = at
				open.append(next)
	return before


## Whether something is still under her at `at`, also while the mirror moves.
func carries(glass: Vector3, at: Vector2) -> bool:
	if stones.get(Vector2i(at.round()), true) == false:
		return true
	var seen := local(glass, at)
	if seen.y > -BODY or not reflects(Vector2(seen.x, -seen.y), 0.08):
		return false
	return holds(image_of(glass, at))


## Whether the land reaches under a point of it. Places beside each other are one bank: it is
## whole between them, and only ends where there is water.
func holds(at: Vector2) -> bool:
	var cell := Vector2i(at.round())
	if not stones.has(cell):
		return false
	var off := at - Vector2(cell)
	var x := Vector2i(int(signf(off.x)), 0) if absf(off.x) > HOLDS else Vector2i.ZERO
	var z := Vector2i(0, int(signf(off.y))) if absf(off.y) > HOLDS else Vector2i.ZERO
	return stones.has(cell + x) and stones.has(cell + z) and stones.has(cell + x + z)
