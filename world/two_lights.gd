class_name TwoLights
extends Node3D
## A place that is modelled as a whole and lit twice (docs/art/two-lights.md):
## dusk on her side, and through the mirror the same place in the first sun of
## morning. A level names it with `"set"`. The level's boxes stay the rule for
## walking and for the mirror; nobody sees them.
##
## The game owns one, calls `show_place` when a level loads and `follow` each
## frame. Presentation only.

const Rules := preload("res://core/mirror_state.gd")
const Geometry := preload("res://core/world_geometry.gd")
const CharacterVisual := preload("res://world/character_visual.gd")
const Ice := preload("res://world/ice.gd")
const Motion := preload("res://ui/motion/motion.gd")
const SetShader := preload("res://world/two_lights_set.gdshader")
const WaterShader := preload("res://world/two_lights_water.gdshader")
const AirShader := preload("res://world/two_lights_air.gdshader")
const FigureShader := preload("res://world/two_lights_figure.gdshader")
const SilverShader := preload("res://world/two_lights_silver.gdshader")
const PaneShader := preload("res://world/two_lights_pane.gdshader")
const GoldShader := preload("res://world/two_lights_gold.gdshader")
const NOISES := "res://assets/sets/noise.png"
const MirrorScene := "res://assets/sets/hand_mirror.glb"
## Where a set's files are; `rise` is how far the ground falls from the break
## to `length` units away, along its curve; `sun` is the way to the sun on the
## real half, as `art_sources/bridge/scene.py` bakes it.
const SETS := {
	"bridge": {"path": "res://assets/sets/bridge/", "drop": 0.9, "length": 4.6, "water": -1.7,
		"dusk": 0.75, "morning": 3.0, "sun": Vector3(0.80, 0.47, 0.62)},
}
## The glass above the mirror's foot: half its width, and its height.
const GLASS := Vector2(0.6, 1.86)
## The mirror grows from her hand, then the morning comes out of it.
const GROW_SECONDS := 0.9
const DAWN_SECONDS := 1.7
const CLOSE_SECONDS := 0.55
const TAP_SECONDS := 0.9
## The mirror in her hand before it grows: its size, and how fast she lifts it.
const HAND_SIZE := 0.165
const LIFT_SECONDS := 0.5
## Her clothes for the figure shader: the kind of cloth by material name.
const CLOTH := {"Beanie": 1, "Hair": 2, "Skin": 3}

var active := false
var height := -1.7
var _set := {}
var _place := Node3D.new()
var _mirror: Node3D
var _air := MeshInstance3D.new()
var _here: Array[MeshInstance3D] = []
var _there: Array[MeshInstance3D] = []
## Every material that needs to know where the mirror is.
var _all: Array[ShaderMaterial] = []
var _hers: Array[ShaderMaterial] = []
var _sisters: Array[ShaderMaterial] = []
var _dressed := {}
var _state := {}
var _open := 0.0
var _front := 0.0
var _whole := 0.0
var _held := 0.0
var _lifted := false
var _hand: BoneAttachment3D
var _face := Vector3.FORWARD
var _time := 0.0
var _tap := Vector4()
var _water: ShaderMaterial

func _ready() -> void:
	add_child(_place)
	add_child(_air)
	_air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false

## True when a level is drawn as a set.
static func has_set(level: Dictionary) -> bool:
	return SETS.has(str(level.get("set", "")))

func show_place(level: Dictionary, ice: Ice) -> void:
	for child: Node in _place.get_children():
		child.free()
	_all.clear()
	_here.clear()
	_there.clear()
	_hers.clear()
	_sisters.clear()
	_dressed.clear()
	_state = {}
	_open = 0.0
	_front = 0.0
	_whole = 0.0
	_held = 0.0
	_lifted = false
	active = has_set(level)
	visible = active
	if ice.material.shader != (WaterShader if active else Ice.IceShader):
		ice.material.shader = WaterShader if active else Ice.IceShader
	if not active:
		return
	_set = SETS[str(level["set"])]
	height = _set["water"]
	var path: String = _set["path"]
	var model := (load(path + "set.glb") as PackedScene).instantiate()
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var gold := part.name.begins_with("Ring")
		for side: int in 2:
			var copy := MeshInstance3D.new()
			copy.mesh = part.mesh
			copy.layers = 1 | Ice.MIRRORED_LAYER
			copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var material := _material(GoldShader if gold else SetShader)
			material.set_shader_parameter("reflection", side == 1)
			if not gold:
				var name := "morning" if side == 1 else "dusk"
				material.set_shader_parameter("light", load(path + name + ".webp"))
				material.set_shader_parameter("scale", _set[name])
				material.set_shader_parameter("water", height)
			copy.material_override = material
			_place.add_child(copy)
			(_there if side == 1 else _here).append(copy)
	model.free()
	_mirror = (load(MirrorScene) as PackedScene).instantiate() as Node3D
	for part: MeshInstance3D in _mirror.find_children("*", "MeshInstance3D", true, false):
		var glass := part.name.begins_with("Pane")
		part.material_override = _material(PaneShader if glass else SilverShader)
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.layers = 1 if glass else 1 | Ice.MIRRORED_LAYER
	_place.add_child(_mirror)
	_mirror.visible = false
	var box := BoxMesh.new()
	box.size = Vector3(60.0, 14.0, 60.0)
	_air.mesh = box
	_air.position = Vector3(0.0, 2.0, 0.0)
	_air.material_override = _material(AirShader)
	_water = ice.material
	_all.append(_water)
	for material: ShaderMaterial in _all:
		material.set_shader_parameter("glass", GLASS)
		material.set_shader_parameter("noises", load(NOISES))
		material.set_shader_parameter("open", 0.0)
		material.set_shader_parameter("front", 0.0)

func _material(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	_all.append(material)
	return material

## How far the drawn ground is from the flat ground of the rules, at `point`.
func lift(point: Vector3) -> float:
	if not active:
		return 0.0
	if _state.has("pivot") and bool(_state.get("enabled", false)):
		var n := Rules.normal(_state).normalized()
		var out := n.dot(point - (_state["pivot"] as Vector3))
		if out > 0.0 and out <= Rules.depth(_state):
			point -= n * 2.0 * out
	return -float(_set["drop"]) * pow(minf(absf(point.z), 6.0) / float(_set["length"]), 2.0)

## The flat ground point that the eye sees at the drawn ground under a ray.
func ground_under(origin: Vector3, way: Vector3) -> Vector3:
	var at := origin
	var level := 0.0
	for step: int in 8:
		at = origin + way * ((level - origin.y) / way.y)
		level = lift(at)
	return Vector3(at.x, 0.0, at.z)

## A tap on the ground answers with a ring of light on the snow.
func answer_tap(point: Vector3) -> void:
	_tap = Vector4(point.x, point.y + lift(point), point.z, 1.0)

## `shown` is the mirror as drawn. `sister` is her sister, when they meet.
## `there` is true while she stands where the mirror belongs and has not raised
## it: she lifts it, and the morning shows in it. `face` is the way to the glass;
## she turns a little to the right of the picture, so that the small glass is
## seen, and later her sister's face.
func follow(shown: Dictionary, her: CharacterVisual, sister: CharacterVisual, whole: bool, there: bool, face: Vector3, delta: float) -> void:
	if not active:
		return
	_time += delta
	if face != Vector3.ZERO:
		_face = face
	var enabled: bool = shown.get("enabled", false) and shown.has("pivot")
	if shown.has("pivot"):
		_state = shown.duplicate()
	if enabled:
		_open = move_toward(_open, 1.0, delta * Motion.speed / GROW_SECONDS)
		if _open > 0.55:
			_front = move_toward(_front, Rules.depth(_state) + 0.01, delta * Motion.speed * Rules.depth(_state) / DAWN_SECONDS)
	else:
		_front = move_toward(_front, 0.0, delta * Motion.speed * 9.0 / CLOSE_SECONDS)
		if _front < 0.4:
			_open = move_toward(_open, 0.0, delta * Motion.speed / CLOSE_SECONDS)
	_whole = move_toward(_whole, 1.0 if whole and _front > 0.6 else 0.0, delta * 1.6)
	if her != null:
		her.position.y = lift(her.global_position * Vector3(1, 0, 1))
		if not _dressed.has(her):
			_dress(her, _hers, false)
		if there or enabled and her.action == "Raise":
			var look := face + (get_viewport().get_camera_3d().global_basis.x * (1.5 if there else 1.0))
			her.rotation.y = lerp_angle(her.rotation.y, atan2(look.x, look.z), minf(delta * 7.0, 1.0))
		if there and not _lifted and her.action == "":
			her.play_action("Raise")
		elif _lifted and not there and not enabled and her.action == "Raise":
			her.play_action("Lower")
	_lifted = there
	_held = move_toward(_held, 1.0 if there or _open > 0.0 else 0.0, delta * Motion.speed / LIFT_SECONDS)
	if sister != null and not _dressed.has(sister):
		_dress(sister, _sisters, true)
	_tap.w = maxf(_tap.w - delta / TAP_SECONDS, 0.0)
	_place_mirror(her)
	_tell(her, sister)

func _place_mirror(her: CharacterVisual) -> void:
	_mirror.visible = _held > 0.0 and (her != null or _open > 0.0)
	if not _mirror.visible:
		return
	var grown := smoothstep(0.0, 1.0, _open)
	var full := Transform3D.IDENTITY
	if _state.has("pivot"):
		var foot: Vector3 = _state["pivot"]
		full = Transform3D(Rules.frame(_state).orthonormalized(), foot + Vector3.UP * lift(foot))
	var hand := _hand_of(her)
	var from := full
	if hand != null:
		# In her hand the small glass stands as the large one will. Its two faces
		# are alike, so it grows by the shorter turn.
		var stood := Basis.looking_at(_face, Vector3.UP)
		if stood.z.dot(full.basis.z) < 0.0:
			stood = stood.rotated(Vector3.UP, PI)
		from = Transform3D(stood, hand.global_position + Vector3.UP * 0.045)
	var size := lerpf(HAND_SIZE * smoothstep(0.0, 1.0, _held), 1.0, grown)
	var stand := Basis(from.basis.get_rotation_quaternion().slerp(full.basis.get_rotation_quaternion(), grown))
	_mirror.global_transform = Transform3D(stand.scaled(Vector3.ONE * size), from.origin.lerp(full.origin, grown))

## The place of the hand that she raises.
func _hand_of(her: CharacterVisual) -> BoneAttachment3D:
	if her == null or is_instance_valid(_hand) and her.is_ancestor_of(_hand):
		return _hand if her != null else null
	var skeletons := her.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return null
	_hand = BoneAttachment3D.new()
	_hand.bone_name = "Hand.L"
	skeletons[0].add_child(_hand)
	return _hand

func _tell(her: CharacterVisual, sister: CharacterVisual) -> void:
	var pane := Transform3D.IDENTITY
	var turned := Basis.IDENTITY
	var image := Transform3D.IDENTITY
	if _state.has("pivot"):
		var frame := Rules.frame(_state)
		var n := Rules.normal(_state).normalized()
		pane = Transform3D(Basis(frame.y.cross(n), frame.y, n), _state["pivot"]).affine_inverse()
		turned = Basis(Vector3.RIGHT - n * 2.0 * n.x, Vector3.UP - n * 2.0 * n.y, Vector3.BACK - n * 2.0 * n.z)
		image = Transform3D(turned, n * 2.0 * n.dot(_state["pivot"] as Vector3))
	var reach := Vector3(float(_state.get("width", 3.0)) * 0.5, float(_state.get("height", 3.0)) * 0.5, Rules.depth(_state) if _state.has("pivot") else 3.0)
	var sun: Vector3 = turned * (_set["sun"] as Vector3).normalized()
	for part: MeshInstance3D in _there:
		part.global_transform = image
		part.visible = _front > 0.0
	_air.visible = _front > 0.05
	var glint := Vector4(0.0, -100.0, 0.0, 0.0)
	if _mirror.visible:
		var small := _mirror.global_transform * Vector3(0.0, GLASS.y * 0.5, 0.0)
		glint = Vector4(small.x, small.y, small.z, _held * (1.0 - smoothstep(0.0, 0.35, _open)))
	for material: ShaderMaterial in _all + _hers + _sisters:
		material.set_shader_parameter("glint", glint)
		material.set_shader_parameter("to_pane", Projection(pane))
		material.set_shader_parameter("pane_reach", reach)
		material.set_shader_parameter("front", _front)
		material.set_shader_parameter("open", smoothstep(0.0, 1.0, _open))
		material.set_shader_parameter("sun_way", sun)
		material.set_shader_parameter("ice_time", _time)
		material.set_shader_parameter("whole", _whole)
		material.set_shader_parameter("tap", _tap)
	var feet := Vector4(0.0, -100.0, 0.0, 0.8)
	if her != null:
		feet = Vector4(her.global_position.x, her.global_position.y, her.global_position.z, 0.8)
	for part: MeshInstance3D in _here:
		(part.material_override as ShaderMaterial).set_shader_parameter("figure", feet)
	for material: ShaderMaterial in _hers:
		material.set_shader_parameter("figure", feet)
	var theirs := Vector4(0.0, -100.0, 0.0, 0.8)
	if sister != null and sister.visible:
		theirs = Vector4(sister.global_position.x, sister.global_position.y, sister.global_position.z, 0.8)
	for part: MeshInstance3D in _there:
		(part.material_override as ShaderMaterial).set_shader_parameter("figure", theirs)
	for material: ShaderMaterial in _sisters:
		material.set_shader_parameter("figure", theirs)

## Gives a figure of her the cloth of this place, on this instance only.
func _dress(who: CharacterVisual, list: Array[ShaderMaterial], in_sun: bool) -> void:
	_dressed[who] = true
	if DisplayServer.get_name() == "headless":
		return
	for mesh: MeshInstance3D in who.find_children("*", "MeshInstance3D", true, false):
		for surface: int in mesh.mesh.get_surface_count():
			var source := mesh.mesh.surface_get_material(surface) as StandardMaterial3D
			if source == null:
				continue
			var made := ShaderMaterial.new()
			made.shader = FigureShader
			# Emission holds the model's own colour (`CharacterVisual._tuned`).
			made.set_shader_parameter("colour", source.emission)
			made.set_shader_parameter("kind", int(CLOTH.get(source.resource_name, 0)))
			made.set_shader_parameter("in_sun", in_sun)
			made.set_shader_parameter("glass", GLASS)
			mesh.set_surface_override_material(surface, made)
			list.append(made)

## Puts her own clothes back on when she leaves for a place without a set.
func undress(who: CharacterVisual) -> void:
	if who == null:
		return
	who.position.y = 0.0
	for mesh: MeshInstance3D in who.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh == null:
			continue
		for surface: int in mesh.mesh.get_surface_count():
			mesh.set_surface_override_material(surface, null)
