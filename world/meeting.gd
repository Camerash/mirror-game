class_name Meeting
extends Node3D
## The end of a place where she meets her sister (`meet` in the level file).
##
## Half a ring lies on the ground. Its cut shows where the mirror must stand,
## and `face` is the way it must look. The half ring has a reflection as the
## stones have, so a slide brings the two halves together. When the ring is
## whole her sister stands on the other side and does what she does, mirrored.
## At no other time does the glass show anyone.
##
## Where the mirror stands only at chosen places (`"stands"`) she is `alone`: she has
## no reflection, and the place ends when she reaches the ring, which is whole. She
## stops only on ground that no mirror changes, so nothing goes from under her.
##
## The game owns one, calls `show_place` when a level loads and `follow` each
## frame. Presentation only, except `aligned` and `met`, which are the rule.

const Rules := preload("res://core/mirror_state.gd")
const Geometry := preload("res://core/world_geometry.gd")
const CharacterVisual := preload("res://world/character_visual.gd")
## How far from the glass each of the two stops, unless the level says (`"apart"`).
const APART := 0.2
## Within this distance of her spot she is there.
const NEAR := 0.08
## In a ring that is whole she has arrived a little before its middle.
const REACHED := 0.15
## A tap this near the middle of an island means the island.
const ISLAND := 0.62
const INNER := 0.40
const OUTER := 0.50
const GOLD := Color("d9a24a")
## The part of the ring that lies behind the glass is only a trace.
const TRACE := 0.25
## Her sister comes into sight over this time, once the pane has risen.
const COME_SECONDS := 0.7

var active := false
## The place is drawn as a set, which has its own ring and light.
var plain := false
var alone := false
var goal := Vector3.ZERO
## The way she looks at her sister: level, one unit long.
var face := Vector3.RIGHT
## Where she waits on each island, and the islands' middles. Where the mirror can
## stand it is a little before the middle.
var spots: Array[Vector3] = []
var islands: Array[Vector3] = []
## Where the place opens, she has not taken the mirror out yet.
var _start := Vector3.INF
var _apart := APART
var _half := MeshInstance3D.new()
var _image := MeshInstance3D.new()
var _warmth := OmniLight3D.new()
## Her sister, once she has been seen here.
var sister: CharacterVisual
var _shown := 0.0
var _materials: Array[StandardMaterial3D] = []

func _ready() -> void:
	for part: MeshInstance3D in [_half, _image]:
		var material := StandardMaterial3D.new()
		material.albedo_color = GOLD
		material.metallic = 0.75
		material.roughness = 0.27
		material.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
		material.emission_enabled = true
		material.emission = GOLD
		material.emission_energy_multiplier = 0.2
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		part.material_override = material
		add_child(part)
	_warmth.light_color = Color("ffcf8a")
	_warmth.omni_range = 1.3
	_warmth.omni_attenuation = 1.6
	add_child(_warmth)
	visible = false

## Sets up the place, or puts everything away for a level without `meet`.
func show_place(level: Dictionary) -> void:
	active = level.has("meet")
	if plain != level.has("set") and sister != null:
		# She wears the light of the place she was seen in.
		sister.free()
		sister = null
		_materials.clear()
	plain = level.has("set")
	visible = active
	alone = active and Rules.has_stands(level["mirror"])
	_come(0.0)
	if not active:
		return
	goal = Geometry.vector(level["goal"])
	face = Geometry.vector(level["meet"]).normalized()
	_apart = float(level.get("apart", APART))
	_start = Geometry.vector(level["start"]) if alone else Vector3.INF
	spots.clear()
	islands.clear()
	if not alone:
		spots.append(spot())
	for ground: Dictionary in (level["absolutes"] if alone else []):
		var middle := Geometry.vector(ground["center"]) * Vector3(1, 0, 1)
		islands.append(middle)
		spots.append(middle - face * _apart if Rules.stands(level["mirror"]).any(middle.is_equal_approx) else middle)
	_half.mesh = _half_ring()
	_image.mesh = _half.mesh
	_image.visible = false
	_half.visible = not plain
	_warmth.visible = not plain
	_warmth.position = goal + Vector3.UP * 0.3 - face * 0.2

## Where she stands to meet her sister, or in the ring.
func spot() -> Vector3:
	return goal if alone else goal - face * _apart

## Where she goes for a tap at `target`, from `feet`: to an island, never to a stop
## on a bridge. A tap on a bridge means its other end.
func spot_of(target: Vector3, feet: Vector3) -> Vector3:
	var near := range(islands.size())
	near.sort_custom(func(a: int, b: int) -> bool: return islands[a].distance_to(target) < islands[b].distance_to(target))
	if near.is_empty():
		return target
	var here: bool = islands[near[0]].distance_to(feet * Vector3(1, 0, 1)) < ISLAND
	return spots[near[1] if here and islands[near[0]].distance_to(target) > ISLAND else near[0]]

## Whether she is where she can hold the mirror up and give it to its place.
func at_a_spot(feet: Vector3) -> bool:
	return active and spots.any(func(at: Vector3) -> bool: return at != _start and Vector2(at.x - feet.x, at.z - feet.z).length() < 0.35)

## The mirror stands in the cut of the ring and looks the way it asks.
func aligned(mirror: Dictionary) -> bool:
	if not active or alone or not mirror.get("enabled", false) or not mirror.has("pivot"):
		return false
	return Rules.normal(mirror).dot(face) > 0.999 \
		and absf((goal - (mirror["pivot"] as Vector3)).dot(face)) < 0.01 and _in_reach(mirror, goal - face * 0.01)

func at_ring(feet: Vector3) -> bool:
	return active and feet.distance_to(spot()) < 0.35

func met(mirror: Dictionary, feet: Vector3) -> bool:
	if alone:
		return at_ring(feet) and feet.distance_to(goal) < REACHED
	return aligned(mirror) and feet.distance_to(spot()) < NEAR

## `shown` is the mirror as drawn; `mirror` the one that stands. `still` is
## false while a finger or a settle moves it.
func follow(shown: Dictionary, mirror: Dictionary, still: bool, her: CharacterVisual, delta: float) -> void:
	if not active:
		return
	var up: bool = shown.get("enabled", false) and shown.has("pivot")
	var reflection := _reflection(shown) if up else Transform3D.IDENTITY
	_image.visible = not plain and up and _in_reach(shown, goal - face * 0.01)
	if _image.visible:
		_image.transform = reflection
	var taken := up and not plain and not _image.visible and _replaced(shown, goal - face * 0.01)
	var material := _half.material_override as StandardMaterial3D
	material.albedo_color.a = move_toward(material.albedo_color.a, TRACE if taken else 1.0, delta * 3.0)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if material.albedo_color.a < 0.999 else BaseMaterial3D.TRANSPARENCY_DISABLED
	material.emission_energy_multiplier = 0.2 * material.albedo_color.a
	_warmth.light_energy = 0.8 * material.albedo_color.a
	if plain:
		# `TwoLights` shows her reflection there, in the glass itself.
		return
	var here := still and her != null and aligned(mirror) and _in_reach(mirror, her.global_position)
	if here and sister == null:
		_make_sister()
	_come(move_toward(_shown, 1.0, delta / COME_SECONDS) if here else 0.0)
	if here:
		sister.global_transform = reflection * her.global_transform
		_mimic(her)

## Shows her reflection by a glass that stands anywhere, as in a place that is
## drawn as a set. Without `her` the glass is empty.
func reflect(her: CharacterVisual, reflection: Transform3D) -> void:
	if her != null and sister == null:
		_make_sister()
	_come(1.0 if her != null else 0.0)
	if her != null:
		sister.global_transform = reflection * her.global_transform
		_mimic(her)

## `point` is on the side that the mirror copies, and near enough.
static func _in_reach(mirror: Dictionary, point: Vector3) -> bool:
	var at := _on_pane(mirror, point)
	return at.z <= 0.001 and at.z >= -Rules.depth(mirror) and _beside(mirror, at)

## `point` is behind the glass, where the copy takes the ground's place.
static func _replaced(mirror: Dictionary, point: Vector3) -> bool:
	var at := _on_pane(mirror, point)
	return at.z > 0.001 and at.z <= Rules.depth(mirror) and _beside(mirror, at)

## The place of `point` on the pane: across, up, and out along its normal.
static func _on_pane(mirror: Dictionary, point: Vector3) -> Vector3:
	var frame := Rules.frame(mirror)
	var from: Vector3 = point - (mirror["pivot"] as Vector3)
	return Vector3(from.dot(frame.x), from.dot(frame.y), from.dot(Rules.normal(mirror)))

static func _beside(mirror: Dictionary, at: Vector3) -> bool:
	return mirror.get("whole", false) or absf(at.x) <= float(mirror.get("width", 3.0)) * 0.5 and absf(at.y) <= float(mirror.get("height", 3.0)) * 0.5

static func reflection_by(plane: Vector3, on: Vector3) -> Transform3D:
	var n := plane.normalized()
	var turned := Basis(Vector3.RIGHT - n * 2.0 * n.x, Vector3.UP - n * 2.0 * n.y, Vector3.BACK - n * 2.0 * n.z)
	return Transform3D(turned, n * 2.0 * n.dot(on))

static func _reflection(mirror: Dictionary) -> Transform3D:
	return reflection_by(Rules.normal(mirror), mirror["pivot"])

func _make_sister() -> void:
	sister = CharacterVisual.new()
	sister.frozen = true
	add_child(sister)
	sister.set_process(false)
	# Her own materials, so that she can come into sight slowly.
	for mesh: MeshInstance3D in sister.find_children("*", "MeshInstance3D", true, false):
		for surface: int in mesh.mesh.get_surface_count():
			var source := mesh.mesh.surface_get_material(surface) as StandardMaterial3D
			if source != null:
				var own := source.duplicate() as StandardMaterial3D
				mesh.set_surface_override_material(surface, own)
				_materials.append(own)

func _come(amount: float) -> void:
	_shown = amount
	if sister == null:
		return
	sister.visible = amount > 0.0
	if plain:
		return
	for material: StandardMaterial3D in _materials:
		material.albedo_color.a = amount
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS if amount < 1.0 else BaseMaterial3D.TRANSPARENCY_DISABLED

func _mimic(her: CharacterVisual) -> void:
	var from := her.find_children("*", "Skeleton3D", true, false)
	var to := sister.find_children("*", "Skeleton3D", true, false)
	if from.is_empty() or to.is_empty():
		return
	for bone: int in (from[0] as Skeleton3D).get_bone_count():
		(to[0] as Skeleton3D).set_bone_pose(bone, (from[0] as Skeleton3D).get_bone_pose(bone))
	# And they blink together.
	if her.motion != null and not her.motion.lids.is_empty():
		for skin: MeshInstance3D in sister.find_children("*", "MeshInstance3D", true, false):
			skin.set_instance_shader_parameter("lids", her.motion.lids[0].get_instance_shader_parameter("lids"))

## Half of a ring on her side of the cut, in world places.
func _half_ring() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var middle := (INNER + OUTER) * 0.5
	var tube := (OUTER - INNER) * 0.5
	var along := Vector3.UP.cross(face)
	for step: int in 24:
		for side: int in 8:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				var angle := PI * float(step + corner.x) / 24.0
				var turn := TAU * float(side + corner.y) / 8.0
				var out := along * cos(angle) - face * sin(angle)
				var normal := out * cos(turn) + Vector3.UP * sin(turn)
				tool.set_normal(normal)
				tool.add_vertex(goal + Vector3.UP * 0.055 + out * middle + normal * tube)
	return tool.commit()
