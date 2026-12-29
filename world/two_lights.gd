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
const Meeting := preload("res://world/meeting.gd")
const Ice := preload("res://world/ice.gd")
const Motion := preload("res://ui/motion/motion.gd")
const SnowPrints := preload("res://world/snow_prints.gd")
const SetShader := preload("res://world/two_lights_set.gdshader")
const WaterShader := preload("res://world/two_lights_water.gdshader")
const AirShader := preload("res://world/two_lights_air.gdshader")
const FigureShader := preload("res://world/two_lights_figure.gdshader")
const VeilShader := preload("res://world/two_lights_veil.gdshader")
const ThinShader := preload("res://world/two_lights_thin.gdshader")
const SilverShader := preload("res://world/two_lights_silver.gdshader")
const AuraShader := preload("res://world/two_lights_aura.gdshader")
const PaneShader := preload("res://world/two_lights_pane.gdshader")
const BeyondShader := preload("res://world/two_lights_beyond.gdshader")
const GoldShader := preload("res://world/two_lights_gold.gdshader")
const CradleShader := preload("res://world/two_lights_cradle.gdshader")
const StandShader := preload("res://world/two_lights_stand.gdshader")
const FlakeShader := preload("res://world/two_lights_flake.gdshader")
const Snowfall := preload("res://world/snowfall.gd")
const NOISES := "res://assets/sets/noise.png"
const MirrorScene := "res://assets/sets/hand_mirror.glb"
## Where a set's files are; `rise` is how far the ground falls from the break
## to `length` units away, along its curve; `sun` is the way to the sun on the
## real half, as `art_sources/bridge/scene.py` bakes it; `stands` is the ground
## that it covers from above (x, z), where the water under it is dark. `morning_reach`
## is how far the morning is drawn (half its width, half its height, its depth) where
## the mirror divides the whole place (`"whole"` in the level's mirror).
## `firm` is how real its other side is far from her, where she walks all over it.
## `ring_shines` is how much of its own light the ring has where it is small.
## `steps_stay` is how many seconds her steps lie open.
## `snow_by_map`: where the snow takes a step is read from the picture `deep.png`.
## `in_water` is how bright the frame's image in the water is.
## `mirror_size` is the size of the mirror that stands, beside the bridge's.
const SETS := {
	"bridge": {"path": "res://assets/sets/bridge/", "drop": 0.9, "length": 4.6, "water": -1.7,
		"walk": Rect2(-0.8, -0.2, 1.6, 4.8), "dusk": 0.75, "morning": 3.0, "sun": Vector3(0.80, 0.47, 0.62),
		"stands": [Rect2(-0.95, 0.0, 1.9, 10.0)]},
	"landings": {"path": "res://assets/sets/landings/", "drop": 0.0, "length": 1.0, "water": -1.10,
		"walk": Rect2(-6.0, -6.0, 7.0, 7.0), "dots": 140.0, "dusk": 0.75, "morning": 3.0, "sun": Vector3(0.62, 0.47, -0.80),
		"morning_reach": Vector3(5.2, 4.0, 7.5), "mirror_size": 0.80, "firm": 0.26, "ring_shines": 0.75, "steps_stay": 1200.0, "snow_by_map": true, "in_water": 0.35,
		"stands": [Rect2(-0.65, -0.65, 1.3, 1.3), Rect2(-3.15, -0.65, 1.3, 1.3), Rect2(-3.15, -3.15, 1.3, 1.3), Rect2(-3.15, -5.65, 1.3, 1.3),
			Rect2(-5.65, -3.15, 1.3, 1.3), Rect2(-2.5, -0.45, 2.5, 0.9), Rect2(-2.95, -5.0, 0.9, 2.5)]},
}
## The most parts that the water knows (`stands`).
const MOST_STANDS := 8
## The glass above the mirror's foot: half its width, and its height.
const GLASS := Vector2(0.6, 1.86)
## One breath: the mirror leaves her hand and grows, and before it has grown the
## morning runs out from its edge. It goes back the same way, faster.
const GROW_SECONDS := 0.85
## The part of the growing after which the morning comes out.
const SPILLS := 0.56
## The stones lie a little lower than the ground of the level, and snow gives way.
const SINKS := 0.018
const DAWN_SECONDS := 1.25
## The part of the growing after which it stands on the ground.
const LANDS := 0.74
const CLOSE_SECONDS := 0.50
## The part of the growing in which it is still in her hand.
const LEAVES := 0.10
const TAP_SECONDS := 0.9
## How much of its own morning air the glass keeps once it stands.
const WARM := 0.42
## As she steps through, her reflection thins out: from `MEETS` before the glass,
## and at `ONE` before it there is only she.
const MEETS := 0.23
const ONE := 0.03
## Her boots throw up powder where the snow is this deep, and when a foot has
## come this far from where it stood.
const POWDER_FROM := 0.35
const STRIDE := 0.10
## The mirror in her hand before it grows: its size, and how fast she lifts it.
const HAND_SIZE := 0.165
const LIFT_SECONDS := 0.5
## The foot of the small glass from her wrist: to the right of the picture, up,
## and ahead.
const GRIP := Vector3(0.124, 0.045, 0.022)
signal landed(at: Vector3)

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
## Her reflection's clothes: the mesh, its surface, and what it wears whole and thin.
var _thins: Array[Array] = []
var _powder: Array[ShaderMaterial] = []
var _dressed := {}
var _state := {}
var _open := 0.0
var _front := 0.0
var _out := 0.0
var _whole := 0.0
var _held := 0.0
var _lifted := false
var _hand: BoneAttachment3D
var _face := Vector3.FORWARD
## Where the small glass is while she holds it.
var _glass_at := Vector3.ZERO
var _grown := 0.0
var _let_go := Vector3.ZERO
var _time := 0.0
var _tap := Vector4()
## The glass as drawn: the way out of its far side, and what it shows.
var _facing := Vector3.BACK
var _beyond: MeshInstance3D
var _clear := 0.0
var _dawn := 0.0
var _landed := false
## Where the mirror stands only on landings (`"stands"`), what it makes at each of
## them is a picture of its own that never moves (`two_lights.gdshaderinc`). Two
## copies of the place take turns: the one that is there, and the one that comes out
## of the glass while the mirror slides on. A third is the true reflection, which
## only the glass itself shows on its way.
class Copy:
	var parts: Array[MeshInstance3D] = []
	var stand := Vector3.INF
	var image := Transform3D.IDENTITY
	var plane := Vector4(0.0, 0.0, 1.0, 0.0)
	## The ground there that she can walk to, from above (x, z), and how solid it is.
	## The rest stays a memory.
	var sures := PackedVector4Array()
	var sure := 0.0
	## Whether there is ground under her, and under the ring.
	var holds_her := true
	var holds_ring := true
var _copies: Array[Copy] = []
var _now := 0
var _turn := 0.0
var _turns := false
const TRUE_ONE := 2
## The part of the way to the next landing in which the new place comes.
const TURN_FROM := 0.30
const TURN_TO := 0.97
const TURN_SECONDS := 1.0
## Nothing new comes while the mirror goes faster than this (units per second).
const RUSHES := 3.2
var _speed := 0.0
var _was_at := Vector3.INF
## How far it comes, in units of the ground.
const TURN_FAR := 9.5
const MOST_SURE := 6
const SURE := 0.94
const SURE_SECONDS := 0.7
## Posts and snow stand out this far round the ground of the rules.
const ROUND := 0.26
var _level := {}
## The ground under her, and how much of it stays where the new place has none.
var _under_her := Rect2()
var _stays := 0.0
const CRUMBLE_SECONDS := 0.45
## True while the change is not made yet, so that nothing falls. The game sets it.
var held := false
## Mist that holds the ring where the mirror leaves no ground under it.
var _cradle: MeshInstance3D
var _lies := 1.0
## Breaths of light where the mirror could stand, while she moves it.
var _stands: Array[MeshInstance3D] = []
var _offers := 0.0
const OFFER_SECONDS := 0.35
## Once a place is there, a wave of light runs over what the glass shows and over
## its image at once, and again after a while.
var _echo := INF
const ECHO_SPEED := 2.6
const ECHO_FAR := 6.5
const ECHO_AGAIN := 26.0
## The place where the ring is reached: the morning comes from it, over everything.
var _fills := 0.0
var _fills_from := Vector3.INF
const FILL_SECONDS := 3.4
## Where she looks for a moment, because she cannot go there.
var _wants := Vector3.INF
var _wants_left := 0.0
var _puff := _snow_puff()
## The powder that her boots throw up, one for each foot, and her steps.
var _kicks: Array[CPUParticles3D] = [_snow_puff(), _snow_puff()]
var _prints := SnowPrints.new()
var _stood: Array[Vector3] = [Vector3.INF, Vector3.INF]
## Where the snow is deep, seen from above (`art_sources/bridge/snow.py`).
var _deep: Image
## The snow that falls: far and small, near and larger, and a few flakes right
## before the eye. And the cloud that the mirror's foot throws up.
var _falls: Array[GPUParticles3D] = [GPUParticles3D.new(), GPUParticles3D.new(), GPUParticles3D.new()]
const FALLS := [[90, 0.018, 0.62, 0.55, 4.6], [54, 0.030, 0.80, 0.80, 4.0], [9, 0.050, 0.30, 1.15, 2.6]]
var _cloud := _snow_puff()
var _image := Transform3D.IDENTITY
## In her hand the glass first shows her as she is, in the dusk. While she looks,
## the first light comes into it.
const GLEAM := 0.85
const GLEAM_SECONDS := 3.0
var _gleam := 0.0
## The small mirror calls to be raised: while `beckons`, and she holds it, its
## light breathes with `breath` (up to 1, from the mirror button). `calls` is how
## much, for the button.
var beckons := false
var breath := 0.0
var calls := 0.0
const CALL_SECONDS := 0.8
const ANSWERED_SECONDS := 0.4
var _aura: MeshInstance3D
## How much of her reflection is in the glass.
var _shown := 0.0
var _water: ShaderMaterial

func _ready() -> void:
	add_child(_place)
	add_child(_air)
	add_child(_puff)
	add_child(_prints)
	add_child(_cloud)
	_cloud.amount = 16
	_cloud.lifetime = 2.0
	_cloud.initial_velocity_min = 0.05
	_cloud.initial_velocity_max = 0.30
	_cloud.gravity = Vector3(0.05, 0.02, 0.02)
	_cloud.scale_amount_min = 7.0
	_cloud.scale_amount_max = 15.0
	_cloud.color = Color(0.78, 0.84, 0.96, 0.13)
	for index: int in 3:
		var fall: Array = FALLS[index]
		Snowfall.fall(_falls[index], fall[0], fall[1], fall[2], fall[3])
		var way := _falls[index].process_material as ParticleProcessMaterial
		way.emission_box_extents = Vector3(fall[4], 0.5, fall[4])
		# They wander, but none of them turns and climbs.
		way.turbulence_influence_min = 0.0
		way.turbulence_influence_max = 0.025
		_falls[index].lifetime = 7.0 / fall[3]
		_falls[index].preprocess = 7.0 / fall[3]
		add_child(_falls[index])
	for kick: CPUParticles3D in _kicks:
		# Fine powder, gone in a moment.
		kick.amount = 22
		kick.lifetime = 0.42
		kick.emission_box_extents = Vector3(0.034, 0.002, 0.042)
		kick.initial_velocity_min = 0.12
		kick.initial_velocity_max = 0.46
		kick.damping_min = 1.0
		kick.damping_max = 2.6
		kick.scale_amount_min = 0.12
		kick.scale_amount_max = 0.55
		add_child(kick)
	# The powder takes the light that it flies in, as the flakes do.
	for powder: CPUParticles3D in [_puff, _cloud, _kicks[0], _kicks[1]]:
		powder.mesh = powder.mesh.duplicate()
		var light := ShaderMaterial.new()
		light.shader = FlakeShader
		light.render_priority = 2
		light.set_shader_parameter("much", 1.0)
		(powder.mesh as QuadMesh).material = light
		_powder.append(light)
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
	_copies.clear()
	_stands.clear()
	_hers.clear()
	_sisters.clear()
	_thins.clear()
	_dressed.clear()
	_state = {}
	_open = 0.0
	_front = 0.0
	_out = 0.0
	_landed = false
	_cradle = null
	_lies = 1.0
	_now = 0
	_turn = 0.0
	_turns = false
	_stays = 0.0
	_was_at = Vector3.INF
	_offers = 0.0
	_echo = INF
	_fills = 0.0
	_fills_from = Vector3.INF
	held = false
	_level = level
	_wants_left = 0.0
	_whole = 0.0
	_gleam = 0.0
	calls = 0.0
	_shown = 0.0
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
	var slides: bool = level["mirror"].has("stands")
	for index: int in 3 if slides else 1:
		_copies.append(Copy.new())
	var model := (load(path + "set.glb") as PackedScene).instantiate()
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var gold := part.name.begins_with("Ring")
		for side: int in 1 + _copies.size():
			var copy := MeshInstance3D.new()
			copy.mesh = part.mesh
			copy.layers = 1 | Ice.MIRRORED_LAYER
			copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var material := _material(GoldShader if gold else SetShader)
			material.set_shader_parameter("reflection", side > 0)
			if gold:
				material.set_shader_parameter("lone", slides)
				material.set_shader_parameter("shines", float(_set.get("ring_shines", 0.0)))
			if not gold:
				var name := "morning" if side > 0 else "dusk"
				material.set_shader_parameter("light", load(path + name + ".webp"))
				material.set_shader_parameter("scale", _set[name])
				material.set_shader_parameter("by_map", _set.has("snow_by_map"))
				material.set_shader_parameter("deep_map", load(path + "deep.png"))
				if side > 0:
					material.set_shader_parameter("dusk_light", load(path + "dusk.webp"))
					material.set_shader_parameter("dusk_scale", _set["dusk"])
				material.set_shader_parameter("water", height)
			copy.material_override = material
			_place.add_child(copy)
			(_there if side > 0 else _here).append(copy)
			if side > 0:
				_copies[side - 1].parts.append(copy)
			elif gold and slides:
				# The set has the half ring of the bridge. Here it is whole.
				var other := copy.duplicate() as MeshInstance3D
				other.transform = Meeting.reflection_by(Geometry.vector(level["meet"]), Geometry.vector(level["goal"]))
				_place.add_child(other)
				_here.append(other)
	model.free()
	_mirror = (load(MirrorScene) as PackedScene).instantiate() as Node3D
	for part: MeshInstance3D in _mirror.find_children("*", "MeshInstance3D", true, false):
		var glass := part.name.begins_with("Pane")
		part.material_override = _material(PaneShader if glass else SilverShader)
		if not glass:
			part.material_override.set_shader_parameter("in_water", float(_set.get("in_water", 1.0)))
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.layers = 1 if glass else 1 | Ice.MIRRORED_LAYER
		if glass:
			_beyond = part.duplicate()
			_beyond.material_override = _material(BeyondShader)
			_beyond.material_override.render_priority = -1
			_beyond.material_override.set_shader_parameter("water", height)
			part.add_sibling(_beyond)
	# Just behind the glass, so that it lies over what is seen in it as well.
	_aura = MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = GLASS * Vector2(2.0, 1.0) + Vector2.ONE * 1.5
	sheet.center_offset = Vector3(0.0, GLASS.y * 0.5, 0.0)
	_aura.mesh = sheet
	_aura.material_override = _material(AuraShader)
	_aura.material_override.render_priority = -1
	_aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mirror.add_child(_aura)
	_place.add_child(_mirror)
	_mirror.visible = false
	var box := BoxMesh.new()
	box.size = Vector3(60.0, 14.0, 60.0)
	_air.mesh = box
	_air.position = Vector3(0.0, 2.0, 0.0)
	_air.material_override = _material(AirShader)
	if slides:
		_cradle = MeshInstance3D.new()
		var mist := PlaneMesh.new()
		mist.size = Vector2.ONE * CRADLE
		_cradle.mesh = mist
		_cradle.material_override = _material(CradleShader)
		_cradle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_cradle.position = Geometry.vector(level["goal"]) + Vector3.UP * 0.01
		_place.add_child(_cradle)
		for at: Vector3 in Rules.stands(level["mirror"]):
			var offer := _aura.duplicate() as MeshInstance3D
			offer.material_override = _material(StandShader)
			offer.material_override.render_priority = 1
			var frame := Rules.frame(level["mirror"]).orthonormalized()
			offer.transform = Transform3D(frame.scaled(Vector3.ONE * float(_set.get("mirror_size", 1.0))), at)
			_place.add_child(offer)
			_stands.append(offer)
	_water = ice.material
	var stands := PackedVector4Array()
	for part: Rect2 in _set["stands"]:
		stands.append(Vector4(part.get_center().x, part.get_center().y, part.size.x * 0.5, part.size.y * 0.5))
	_water.set_shader_parameter("parts", stands.size())
	stands.resize(MOST_STANDS)
	_water.set_shader_parameter("stands", stands)
	_all.append(_water)
	_prints.show_place(_set["walk"], _set.get("dots", SnowPrints.DOTS), _set.get("steps_stay", SnowPrints.OPEN_SECONDS))
	_deep = (load(path + "deep.png") as Texture2D).get_image()
	_stood = [Vector3.INF, Vector3.INF]
	for index: int in 3:
		var flake := _material(FlakeShader)
		flake.set_shader_parameter("much", FALLS[index][2])
		flake.render_priority = 2
		var card := _falls[index].draw_pass_1 as QuadMesh
		card.material = flake
		card.size = Vector2.ONE * float(FALLS[index][1])
	for material: ShaderMaterial in _all:
		material.set_shader_parameter("prints", _prints.get_texture())
		material.set_shader_parameter("prints_at", Vector4(_prints.place.position.x, _prints.place.position.y, _prints.place.size.x, _prints.place.size.y))
		material.set_shader_parameter("glass", GLASS)
		material.set_shader_parameter("noises", load(NOISES))
		material.set_shader_parameter("curtain", slides)
		material.set_shader_parameter("open", 0.0)
		material.set_shader_parameter("front", 0.0)

func _material(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	_all.append(material)
	return material

const LOOK_SECONDS := 0.9
const CRADLE := 2.2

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

## Whether a ray from the eye meets the glass that stands, or its frame.
func on_glass(origin: Vector3, way: Vector3) -> bool:
	if _mirror == null or not _mirror.visible or _open < 1.0:
		return false
	var to := _mirror.global_transform.affine_inverse()
	var from := to * origin
	var going := to.basis * way
	if absf(going.z) < 0.0001 or -from.z / going.z < 0.0:
		return false
	var at := from - going * (from.z / going.z)
	return absf(at.x) < GLASS.x + 0.12 and at.y > -0.1 and at.y < GLASS.y + 0.15

## A tap on the ground answers with a ring of light on the snow.
func answer_tap(point: Vector3) -> void:
	_tap = Vector4(point.x, point.y + lift(point), point.z, 1.0)
	_wants_left = 0.0

## There is no way to `point`: she turns to it and stays.
func look_to(point: Vector3) -> void:
	_wants = point
	_wants_left = LOOK_SECONDS

## `shown` is the mirror as drawn. `meeting` has her sister, who is her
## reflection here.
## `there` is true while she stands where the mirror belongs and has not raised
## it: she lifts it, and the morning shows in it. `face` is the way to the glass;
## she turns a little to the right of the picture, so that the small glass is
## seen, and later her sister's face.
func follow(shown: Dictionary, her: CharacterVisual, meeting: Meeting, whole: bool, there: bool, face: Vector3, delta: float) -> void:
	if not active:
		return
	_time += delta
	if face != Vector3.ZERO:
		_face = face
	var enabled: bool = shown.get("enabled", false) and shown.has("pivot")
	if shown.has("pivot"):
		_state = shown.duplicate()
	# When she puts it away it comes back to the hand that she lifts for it.
	there = there or not enabled and _open > 0.0 and her != null and meeting.at_a_spot(her.global_position)
	if enabled:
		_open = move_toward(_open, 1.0, delta * Motion.speed / GROW_SECONDS)
		if _open >= SPILLS:
			_out = move_toward(_out, 1.0, delta * Motion.speed / DAWN_SECONDS)
	else:
		_out = move_toward(_out, 0.0, delta * Motion.speed / CLOSE_SECONDS)
		if _out < 0.5:
			_open = move_toward(_open, 0.0, delta * Motion.speed / CLOSE_SECONDS)
	# It starts softly and is quick at once; the end is long and soft.
	_grown = 1.0 - pow(1.0 - _open, 3.0) * (1.0 + 3.0 * _open)
	# The morning leaves the edge as fast as the edge was moving, then runs.
	_front = (_reach().z * 1.2 + 0.01) * lerpf(_out, _out * _out * (3.0 - 2.0 * _out), 0.60) if _out > 0.0 else 0.0
	_whole = move_toward(_whole, 1.0 if whole and _front > 0.6 else 0.0, delta * 1.6)
	if her != null:
		her.position.y = lift(her.global_position * Vector3(1, 0, 1)) - SINKS
		_welcome(her)
		if there or enabled and her.action in ["Raise", "Give", "Reach"]:
			# She turns as she gives it, so that she stands still once it stands.
			var look := face + (get_viewport().get_camera_3d().global_basis.x * (0.8 if enabled else 2.2))
			her.turn_to(atan2(look.x, look.z), delta, 0.10)
		elif _wants_left > 0.0:
			_wants_left -= delta
			var to := _wants - her.global_position
			her.turn_to(atan2(to.x, to.z), delta, 0.16)
		if her.motion != null:
			# She looks into the glass, and it grows around what she looks at.
			her.motion.look_at = _glass_at
			# The morning on her face makes her smile.
			her.motion.glad = smoothstep(0.05, 0.7, _out) * (0.75 if not whole else 1.0)
			her.motion.look_much = _held * (1.0 - smoothstep(0.30, 1.0, _open)) if there or _open > 0.0 else 0.0
		if there and not _lifted and her.action == "":
			her.play_action("Raise")
		elif _lifted and not there and not enabled and _open <= 0.0 and her.action == "Raise":
			her.play_action("Lower")
	_lifted = there
	if _copies.size() > 1:
		_slide(her, enabled, delta)
	_held = move_toward(_held, 1.0 if there or _open > 0.0 else 0.0, delta * Motion.speed / LIFT_SECONDS)
	_tap.w = maxf(_tap.w - delta / TAP_SECONDS, 0.0)
	_let_it_snow()
	_place_mirror(her, enabled)
	_tell(her, meeting, whole)
	_land(enabled)

## She takes the light of this place, and her steps are kept.
func _welcome(her: CharacterVisual) -> void:
	if _dressed.has(her):
		return
	_dress(her, _hers, false)
	if her.motion != null and not her.motion.stepped.is_connected(_step):
		her.motion.stepped.connect(_step)

## What is not in sight when the place opens, for `FirstLook`.
func comes_later(her: CharacterVisual) -> Array:
	_welcome(her)
	return [_mirror, _puff, _cloud, _kicks[0], _air, her] + _there + _stands + ([_cradle] if _cradle != null else [])

## The mirror slides from landing to landing, and the place that it makes changes
## with it, to and fro as the finger goes.
func _slide(her: CharacterVisual, enabled: bool, delta: float) -> void:
	delta *= Motion.speed
	var now := _copies[_now]
	var next := _copies[1 - _now]
	_offers = move_toward(_offers, 1.0 if enabled and held and _out >= 1.0 and _fills_from == Vector3.INF else 0.0, delta / OFFER_SECONDS)
	if _echo < ECHO_AGAIN:
		_echo += delta * ECHO_SPEED
	if her == null or not _state.has("pivot"):
		return
	var feet := her.global_position * Vector3(1, 0, 1)
	if _fills_from != Vector3.INF:
		_fills = move_toward(_fills, 1.0, delta / FILL_SECONDS)
		return
	var at: Vector3 = _state["pivot"]
	_speed = lerpf(_speed, at.distance_to(_was_at) / maxf(delta, 0.001) if _was_at != Vector3.INF else 0.0, 1.0 - exp(-delta * 18.0))
	_was_at = at
	if _open <= 0.0 or now.stand == Vector3.INF:
		_make(now, Rules.nearest_stand(_state, at), feet)
		_turns = false
		_turn = 0.0
	var goes := now.stand
	if enabled:
		goes = _goes_to(at, now.stand, next.stand if _turns else now.stand)
	if not _turns and goes != now.stand:
		_make(next, goes, feet)
		_under_her = _ground_at(now, feet)
		_stays = 0.0 if next.holds_her else 1.0
		_turns = true
	if _turns:
		var to := 0.0
		var quick := 1.0
		if goes == next.stand:
			to = smoothstep(TURN_FROM, TURN_TO, 1.0 - at.distance_to(next.stand) / minf(now.stand.distance_to(next.stand), _step_of(now.stand)))
			if to > _turn and _speed > RUSHES:
				# It only runs past here, or is still on its way.
				to = _turn
		else:
			# The finger is on the way to another one already.
			to = roundf(_turn)
			quick = 2.5
		_turn = move_toward(_turn, to, delta * quick / TURN_SECONDS)
		if not held:
			_stays = move_toward(_stays, 0.0, delta / CRUMBLE_SECONDS)
		if _turn >= 1.0 and _stays <= 0.0:
			_settle()
		elif _turn <= 0.0 and (goes != next.stand or at.distance_to(now.stand) < 0.001):
			_turns = false
		now = _copies[_now]
		next = _copies[1 - _now]
	elif not _ground_at(now, feet).has_area():
		# She is somewhere else than before, as after a fall.
		_make(now, now.stand, feet)
	# What is left behind pales at once, and what comes is solid where she can go.
	var there := enabled and _out >= 0.9
	now.sure = move_toward(now.sure, (1.0 - _turn if _turns else 1.0) if there else 0.0, delta / SURE_SECONDS)
	next.sure = _turn if _turns else 0.0
	_lies = lerpf(1.0 if now.holds_ring or not there else 0.0, 1.0 if next.holds_ring else 0.0, _turn) if _turns else move_toward(_lies, 1.0 if now.holds_ring or not there else 0.0, delta / SURE_SECONDS)
	if there and now.sure >= 1.0 and not _turns and _echo == INF or _echo >= ECHO_AGAIN and there and not held:
		_echo = 0.0

## The new place is there, all of it.
func _settle() -> void:
	_copies[1 - _now].sure = 1.0
	_now = 1 - _now
	_turn = 0.0
	_turns = false
	_echo = 0.0
	_prints.forget_beyond()

## The stand that the mirror goes to: `going`, while it is on the way there.
func _goes_to(at: Vector3, from: Vector3, going: Vector3) -> Vector3:
	var near := Rules.nearest_stand(_state, at)
	if at.distance_to(near) < 0.001:
		return going if near == from else near
	var least := INF
	for way: PackedVector3Array in Rules.ways(_state):
		var off := Geometry3D.get_closest_point_to_segment(at, way[0], way[1]).distance_to(at)
		if off < least - 0.001:
			least = off
			going = way[0] if way[0].distance_to(from) > way[1].distance_to(from) else way[1]
	return going

func _step_of(from: Vector3) -> float:
	var step := INF
	for at: Vector3 in Rules.stands(_state):
		if at != from:
			step = minf(step, at.distance_to(from))
	return step

## `copy` becomes what the mirror makes at `stand`, for her at `feet`.
func _make(copy: Copy, stand: Vector3, feet: Vector3) -> void:
	var n := Rules.normal(_state).normalized()
	copy.stand = stand
	copy.image = Meeting.reflection_by(n, stand)
	copy.plane = Vector4(n.x, n.y, n.z, n.dot(stand))
	copy.sure = 0.0
	copy.sures.clear()
	copy.holds_her = false
	copy.holds_ring = false
	var goal := Geometry.vector(_level["goal"])
	var state := _state.duplicate()
	state["pivot"] = stand
	for ground: Dictionary in Geometry.grounds(_level, state, feet):
		var rect: Rect2 = ground["rect"]
		copy.holds_her = copy.holds_her or rect.has_point(Vector2(feet.x, feet.z))
		copy.holds_ring = copy.holds_ring or rect.has_point(Vector2(goal.x, goal.z))
		if ground["image"] and ground["joined"] and copy.sures.size() < MOST_SURE:
			copy.sures.append(_as_vector(rect.grow(ROUND)))

func _as_vector(rect: Rect2) -> Vector4:
	return Vector4(rect.get_center().x, rect.get_center().y, rect.size.x * 0.5, rect.size.y * 0.5)

## The piece of ground under `feet` in a place, with its posts.
func _ground_at(copy: Copy, feet: Vector3) -> Rect2:
	var state := _state.duplicate()
	state["pivot"] = copy.stand
	for ground: Dictionary in Geometry.grounds(_level, state, feet):
		if (ground["rect"] as Rect2).grow(0.03).has_point(Vector2(feet.x, feet.z)):
			return (ground["rect"] as Rect2).grow(ROUND)
	return Rect2()

## She has reached the ring: from it the morning comes over everything, and the
## place is what it was in the mirror.
func fill(from: Vector3) -> void:
	if _copies.size() < 2 or _fills_from != Vector3.INF:
		return
	if _turns:
		_settle()
	_fills_from = from
	var all := _copies[1 - _now]
	all.image = Transform3D.IDENTITY
	all.plane = Vector4(0.0, 0.0, 0.0, -1.0)
	all.sures.clear()
	all.sure = 0.0
	_turns = true
	# She turns round to us, and to where she came from.
	look_to(get_viewport().get_camera_3d().global_position)
	_wants_left = FILL_SECONDS + 2.0

func _place_mirror(her: CharacterVisual, enabled: bool) -> void:
	_mirror.visible = _held > 0.0 and (her != null or _open > 0.0)
	if not _mirror.visible:
		return
	var full := Transform3D(Basis(Vector3.UP.cross(-_face), Vector3.UP, -_face), Vector3.ZERO)
	if _state.has("pivot") and (enabled or _open > 0.0):
		var foot: Vector3 = _state["pivot"]
		full = Transform3D(Rules.frame(_state).orthonormalized(), foot + Vector3.UP * lift(foot))
		if full.basis.z.dot(_face) > 0.0:
			# Its two faces are alike.
			full.basis = full.basis.rotated(full.basis.y, PI)
	var hand := _hand_of(her)
	var right := full.basis.x * signf(full.basis.x.dot(get_viewport().get_camera_3d().global_basis.x))
	# It leaves from where she let go of it.
	if hand != null and (_open <= LEAVES or not enabled):
		# She holds it by its near lower corner.
		_let_go = hand.global_position + full.basis.y * GRIP.y + right * GRIP.x - full.basis.z * GRIP.z
	var from := full.origin if hand == null else _let_go
	# It is upright and in its own plane from the start: placing it only makes it
	# larger, and what is in it stays where it is.
	var ahead := full.basis.z * full.basis.z.dot(full.origin - from)
	var foot_at := from + ahead * smoothstep(0.0, 0.40, _open) + (full.origin - from - ahead) * _grown if _open > 0.0 else from
	var size := lerpf(maxf(HAND_SIZE * smoothstep(0.0, 1.0, _held), 0.001), float(_set.get("mirror_size", 1.0)), _grown)
	_mirror.global_transform = Transform3D(full.basis.scaled(Vector3.ONE * size), foot_at)
	_glass_at = foot_at + full.basis.y * GLASS.y * 0.5 * size

## How far the morning goes from the glass: to its sides, up and down, and out.
func _reach() -> Vector3:
	if _state.get("whole", false):
		return _set["morning_reach"]
	return Vector3(float(_state.get("width", 3.0)) * 0.5, float(_state.get("height", 3.0)) * 0.5, Rules.depth(_state) if _state.has("pivot") else 3.0)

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

func _tell(her: CharacterVisual, meeting: Meeting, whole: bool) -> void:
	var pane := Transform3D.IDENTITY
	var turned := Basis.IDENTITY
	var image := Transform3D.IDENTITY
	if _state.has("pivot"):
		var frame := Rules.frame(_state)
		var n := Rules.normal(_state).normalized()
		pane = Transform3D(Basis(frame.y.cross(n), frame.y, n), _state["pivot"]).affine_inverse()
		turned = Basis(Vector3.RIGHT - n * 2.0 * n.x, Vector3.UP - n * 2.0 * n.y, Vector3.BACK - n * 2.0 * n.z)
		image = Transform3D(turned, n * 2.0 * n.dot(_state["pivot"] as Vector3))
	# Until it stands, the glass shows what a glass in its place shows, wherever
	# it is on its way.
	var in_glass := _mirror.visible and _out <= 0.0
	var glass_at := Transform3D.IDENTITY
	if _mirror.visible:
		var eye := get_viewport().get_camera_3d().global_position
		var plane := _mirror.global_transform
		_facing = plane.basis.z.normalized()
		if _facing.dot(eye - plane.origin) > 0.0:
			_facing = -_facing
		glass_at = Transform3D(Basis(plane.basis.x, plane.basis.y, _facing * plane.basis.get_scale().z), plane.origin).affine_inverse()
		if in_glass:
			image = Meeting.reflection_by(_facing, plane.origin)
			turned = image.basis
	_image = image
	var call := smoothstep(0.0, 1.0, calls) * breath
	_dawn = lerpf(GLEAM * smoothstep(0.0, 1.0, _gleam) * (1.0 + 0.16 * call), 1.0, _grown)
	_aura.visible = calls > 0.0
	_aura.material_override.set_shader_parameter("much", smoothstep(0.0, 1.0, calls) * breath)
	# The small glass shows her. The one that stands shows her only where she
	# meets her sister (see `Meeting`).
	var delta := get_process_delta_time() * Motion.speed
	_shown = 0.0 if meeting.alone else move_toward(_shown, 1.0 if _lifted or whole or _open > 0.0 and _open < 0.5 and _shown > 0.0 else 0.0, delta / 0.4)
	var calling := beckons and _lifted and _held >= 1.0 and _open <= 0.0
	calls = move_toward(calls, 1.0 if calling else 0.0, delta / (CALL_SECONDS if calling else ANSWERED_SECONDS))
	_gleam = move_toward(_gleam, 1.0, delta / GLEAM_SECONDS) if _lifted and _held >= 1.0 else (_gleam if _open > 0.0 else 0.0)
	var shows_her := her != null and _mirror.visible and _shown > 0.0
	# The two never part in a cut, and there are never two beyond the glass.
	var before := -(pane * her.global_position).z if her != null else INF
	var seen := _shown * (smoothstep(ONE, MEETS, before) if _front > 0.0 else 1.0)
	meeting.reflect(her if shows_her and seen > 0.0 else null, image)
	var sister := meeting.sister if shows_her else null
	if sister != null and not _dressed.has(sister):
		_dress(sister, _sisters, true)
	var reach := _reach()
	var sun: Vector3 = turned * (_set["sun"] as Vector3).normalized()
	var turns := _turns and not in_glass
	if _copies.size() > 1 and not in_glass and _copies[_now].stand != Vector3.INF:
		_image = _copies[_now].image
	for index: int in _copies.size():
		var copy := _copies[index]
		var there := (_front > 0.0 or in_glass) and (index == _now or turns and (index == TRUE_ONE and _fills_from == Vector3.INF or index != TRUE_ONE and _turn + _fills > 0.0))
		for part: MeshInstance3D in copy.parts:
			part.visible = there
			part.global_transform = _image if index == _now else (image if index == TRUE_ONE else copy.image)
	_air.visible = _front > 0.05
	var glint := Vector4(0.0, -100.0, 0.0, 0.0)
	if _mirror.visible:
		var small := _mirror.global_transform * Vector3(0.0, GLASS.y * 0.5, 0.0)
		glint = Vector4(small.x, small.y, small.z, _held * _dawn * (1.0 + 1.1 * call) * (1.0 - smoothstep(0.30, 0.90, _open)))
	# The drawn glass in the measure of the mirror's place.
	var mouth := Vector4(0.0, 0.0, GLASS.x, GLASS.y)
	if _mirror.visible and _state.has("pivot"):
		var foot := pane * (_mirror.global_position - Vector3.UP * lift(_state["pivot"]))
		var size := _mirror.global_basis.get_scale().x
		mouth = Vector4(foot.x, foot.y, GLASS.x * size, GLASS.y * size)
	for material: ShaderMaterial in _all + _hers + _sisters + _powder:
		material.set_shader_parameter("mouth", mouth)
		material.set_shader_parameter("glint", glint)
		material.set_shader_parameter("to_pane", Projection(pane))
		material.set_shader_parameter("pane_reach", reach)
		material.set_shader_parameter("front", _front)
		material.set_shader_parameter("open", _grown)
		material.set_shader_parameter("sun_way", sun)
		material.set_shader_parameter("to_glass", Projection(glass_at))
		material.set_shader_parameter("in_glass", in_glass)
		material.set_shader_parameter("dawn", _dawn)
		material.set_shader_parameter("firm", float(_set.get("firm", 0.0)))
		if her != null:
			material.set_shader_parameter("her_now", pane * her.global_position)
		material.set_shader_parameter("ice_time", _time)
		material.set_shader_parameter("whole", _whole)
		material.set_shader_parameter("tap", _tap)
	if _copies.size() > 1:
		_tell_copies(turns)
	var feet := Vector4(0.0, -100.0, 0.0, 0.8)
	if her != null:
		feet = Vector4(her.global_position.x, her.global_position.y, her.global_position.z, 0.8)
	for part: MeshInstance3D in _here:
		(part.material_override as ShaderMaterial).set_shader_parameter("figure", feet)
	for material: ShaderMaterial in _hers:
		material.set_shader_parameter("figure", feet)
	var theirs := Vector4(0.0, -100.0, 0.0, 0.8)
	if her != null and _front > 0.0 and (pane * her.global_position).z > 0.0:
		theirs = feet
	elif sister != null and sister.visible:
		theirs = Vector4(sister.global_position.x, sister.global_position.y, sister.global_position.z, 0.8)
	for part: MeshInstance3D in _there:
		(part.material_override as ShaderMaterial).set_shader_parameter("figure", theirs)
	for cloth: Array in _thins:
		(cloth[0] as MeshInstance3D).set_surface_override_material(cloth[1], cloth[2] if seen >= 1.0 else cloth[3])
	for material: ShaderMaterial in _sisters:
		material.set_shader_parameter("figure", theirs)
		material.set_shader_parameter("shown", seen)
		material.set_shader_parameter("dusk_way", turned * Vector3(-0.55, 0.78, -0.30))
	if _beyond != null:
		_beyond.material_override.set_shader_parameter("facing", _facing)
		_beyond.material_override.set_shader_parameter("cover", lerpf(1.0, WARM, smoothstep(0.10, 0.75, _out)))

## What the shaders have to know of the copies, and of the light that runs over them.
func _tell_copies(turns: bool) -> void:
	var now := _copies[_now]
	var next := _copies[1 - _now]
	var fills := _fills_from != Vector3.INF
	var echo := Vector4(now.stand.x, now.stand.z, _echo, smoothstep(0.0, 0.4, _echo) * (1.0 - smoothstep(ECHO_FAR * 0.55, ECHO_FAR, _echo))) if _echo < ECHO_FAR and not fills else Vector4.ZERO
	# It leaves the glass softly, and is slow in the end.
	var come := TURN_FAR * _turn * lerpf(_turn, 1.0, 0.45)
	if fills:
		come = 11.0 * _fills * lerpf(_fills, 1.0, 0.25)
	var light_from := Vector4(_fills_from.x, 0.0, _fills_from.z, 1.0) if fills else Vector4.ZERO
	for material: ShaderMaterial in _all + _hers + _powder:
		material.set_shader_parameter("turns", turns)
		material.set_shader_parameter("plane_was", now.plane)
		material.set_shader_parameter("plane_comes", next.plane if turns else now.plane)
		material.set_shader_parameter("come", come)
		material.set_shader_parameter("under_her", _as_vector(_under_her) if turns and not fills else Vector4(0.0, 0.0, -1.0, -1.0))
		material.set_shader_parameter("under_her_stays", _stays)
		material.set_shader_parameter("echo", echo)
		material.set_shader_parameter("light_from", light_from)
		_tell_sures(material, now)
	for index: int in _copies.size():
		var copy := _copies[index]
		for part: MeshInstance3D in copy.parts:
			var material := part.material_override as ShaderMaterial
			material.set_shader_parameter("is_now", 3 if index == TRUE_ONE else (1 if index == _now else 2))
			_tell_sures(material, copy)
			if fills and index == 1 - _now:
				# This is no memory: it is the place itself.
				material.set_shader_parameter("firm", 1.0)
	var holds := (1.0 - _lies) * _out * (1.0 - _fills)
	_cradle.visible = holds > 0.0
	_cradle.material_override.set_shader_parameter("much", 0.5 * holds)
	for index: int in _stands.size():
		var free := _stands[index].position.distance_to(_state["pivot"]) if _state.has("pivot") else 0.0
		var much := smoothstep(0.0, 1.0, _offers) * smoothstep(0.5, 1.6, free)
		_stands[index].visible = much > 0.0
		_stands[index].material_override.set_shader_parameter("much", much)

func _tell_sures(material: ShaderMaterial, copy: Copy) -> void:
	var sures := copy.sures.duplicate()
	var count := sures.size()
	sures.resize(MOST_SURE)
	material.set_shader_parameter("sures", sures)
	material.set_shader_parameter("sure_parts", count)
	material.set_shader_parameter("sure", SURE * smoothstep(0.0, 1.0, copy.sure))

## Where it stands down, the snow flies up a little, and a ring runs out over the
## water.
func _land(enabled: bool) -> void:
	if enabled and _open >= LANDS and not _landed and _state.has("pivot"):
		_landed = true
		var foot: Vector3 = _state["pivot"]
		_puff.global_transform = Transform3D(Rules.frame(_state).orthonormalized(), foot + Vector3.UP * (lift(foot) + 0.02))
		_puff.restart()
		_cloud.global_transform = _puff.global_transform
		_cloud.restart()
		landed.emit(foot)
	elif not enabled:
		_landed = false

## The snow falls through what the camera sees; the largest flakes near the eye.
func _let_it_snow() -> void:
	var pose := get_viewport().get_camera_3d().global_transform
	var sight := -pose.basis.z
	var middle := pose.origin + sight * (-pose.origin.y / minf(sight.y, -0.05))
	for index: int in 3:
		_falls[index].global_position = middle + Vector3(-0.6, 3.6, -0.2) - (sight * 4.0 if index == 2 else Vector3.ZERO)

## Her steps stay in the snow. The other side shows them as it shows everything;
## the steps that she makes over there are only there.
func _step(side: int, at: Vector3, way: Vector3) -> void:
	if not active:
		return
	var stood := at
	var side_of := side
	var beyond := false
	if _front > 0.0 and _state.has("pivot") and Rules.normal(_state).dot(at - (_state["pivot"] as Vector3)) > 0.0:
		beyond = true
		at = _image * at
		way = _image.basis * way
		side = 1 - side
	var deep := _deep_at(at)
	if deep >= POWDER_FROM and stood.distance_to(_stood[side_of]) > STRIDE:
		var kick := _kicks[side_of]
		kick.global_position = Vector3(stood.x, lift(stood) + 0.006, stood.z)
		kick.color.a = 0.75 * deep
		kick.restart()
	_stood[side_of] = stood
	_prints.press(Vector2(at.x, at.z), Vector2(way.x, way.z), side == 0, beyond)

## How deep the snow is at a point of this side: 0 on swept stone, 1 on snow.
func _deep_at(at: Vector3) -> float:
	var walk: Rect2 = _set["walk"]
	var on := (Vector2(at.x, at.z) - walk.position) / walk.size
	if _deep == null or on.x < 0.0 or on.y < 0.0 or on.x >= 1.0 or on.y >= 1.0:
		return 0.0
	return _deep.get_pixel(int(on.x * _deep.get_width()), int(on.y * _deep.get_height())).r

## The snow that flies up along the foot of the frame.
static func _snow_puff() -> CPUParticles3D:
	var puff := CPUParticles3D.new()
	puff.emitting = false
	puff.one_shot = true
	puff.amount = 90
	puff.lifetime = 1.2
	puff.explosiveness = 0.96
	puff.randomness = 0.5
	puff.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	puff.emission_box_extents = Vector3(0.68, 0.01, 0.07)
	puff.direction = Vector3.UP
	puff.spread = 62.0
	puff.initial_velocity_min = 0.15
	puff.initial_velocity_max = 0.85
	puff.gravity = Vector3(0.0, -1.1, 0.0)
	puff.damping_min = 0.5
	puff.damping_max = 1.4
	puff.scale_amount_min = 0.4
	puff.scale_amount_max = 1.5
	puff.color = Color(0.80, 0.86, 0.97, 0.75)
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	puff.color_ramp = fade
	var fleck := QuadMesh.new()
	fleck.size = Vector2.ONE * 0.022
	var soft := Gradient.new()
	soft.set_color(0, Color.WHITE)
	soft.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var round_ := GradientTexture2D.new()
	round_.gradient = soft
	round_.fill = GradientTexture2D.FILL_RADIAL
	round_.fill_from = Vector2(0.5, 0.5)
	round_.fill_to = Vector2(0.5, 0.0)
	round_.width = 32
	round_.height = 32
	var cloth := StandardMaterial3D.new()
	cloth.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cloth.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cloth.vertex_color_use_as_albedo = true
	cloth.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	cloth.albedo_texture = round_
	fleck.material = cloth
	puff.mesh = fleck
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return puff

## Gives a figure of her the cloth of this place, on this instance only.
func _dress(who: CharacterVisual, list: Array[ShaderMaterial], reflection: bool) -> void:
	_dressed[who] = true
	if DisplayServer.get_name() == "headless":
		return
	for mesh: MeshInstance3D in who.find_children("*", "MeshInstance3D", true, false):
		if not reflection and who.motion != null:
			who.motion.lids.append(mesh)
		for surface: int in mesh.mesh.get_surface_count():
			var made := _cloth(FigureShader, list, reflection)
			mesh.set_surface_override_material(surface, made)
			var veil := _cloth(VeilShader, _sisters, true)
			veil.next_pass = _cloth(ThinShader, _sisters, true)
			veil.next_pass.render_priority = 1
			if reflection:
				_thins.append([mesh, surface, made, veil])
			else:
				# Her reflection wears it later (`FirstLook`).
				made.set_meta("later", veil)

func _cloth(shader: Shader, list: Array[ShaderMaterial], reflection: bool) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = shader
	made.set_shader_parameter("colour", CharacterVisual.Colour)
	made.set_shader_parameter("relief", CharacterVisual.Relief)
	made.set_shader_parameter("noises", load(NOISES))
	made.set_shader_parameter("reflection", reflection)
	made.set_shader_parameter("glass", GLASS)
	list.append(made)
	return made

## Puts her own clothes back on when she leaves for a place without a set.
func undress(who: CharacterVisual) -> void:
	if who == null:
		return
	who.position.y = 0.0
	if who.motion != null:
		who.motion.lids.clear()
	for mesh: MeshInstance3D in who.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh == null:
			continue
		for surface: int in mesh.mesh.get_surface_count():
			mesh.set_surface_override_material(surface, null)
