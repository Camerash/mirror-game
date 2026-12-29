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
## `haze` is how much of the morning hangs in the air, beside the bridge's.
## `ends` is where the bridges end (`ends` in the set's shader).
## `closes` is how many seconds the morning takes to go back into the glass.
## `steps_stay` is how many seconds her steps lie open.
## `snow_by_map`: where the snow takes a step is read from the picture `deep.png`.
## `in_water` is how bright the frame's image in the water is.
## `mirror_size` is the size of the mirror that stands, beside the bridge's.
## `land` is where the files are of the ground that no mirror changes (`absolutes` in
## the level), with a middle and the way to the shore for each piece (`lands`: x, z).
const SETS := {
	"bridge": {"path": "res://assets/sets/bridge/", "drop": 0.9, "length": 4.6, "water": -1.7,
		"walk": Rect2(-0.8, -0.2, 1.6, 4.8), "dusk": 0.75, "morning": 3.0, "sun": Vector3(0.80, 0.47, 0.62),
		"stands": [Rect2(-0.95, 0.0, 1.9, 10.0)]},
	"isles": {"path": "res://assets/sets/isles/", "land": "res://assets/sets/isles/land/", "drop": 0.0, "length": 1.0, "water": -0.66,
		"walk": Rect2(-6.0, -6.0, 7.0, 7.0), "dots": 140.0, "dusk": 0.75, "morning": 3.0, "sun": Vector3(0.714, 0.47, -0.714),
		"morning_reach": Vector3(5.2, 4.0, 7.5), "mirror_size": 0.88, "firm": 0.30, "haze": 0.38, "ring_shines": 1.0, "steps_stay": 1200.0, "snow_by_map": true, "in_water": 0.10, "ends": Vector4(2.5, 0.63, 0.72, 0.40), "closes": 0.85,
		"stands": [Rect2(-2.0, -0.45, 1.5, 0.9), Rect2(-2.0, -2.95, 1.5, 0.9), Rect2(-4.5, -5.45, 1.5, 0.9)],
		"lands": [Vector2(0.0, 0.0), Vector2(-2.5, 0.0), Vector2(0.0, -2.5), Vector2(-2.5, -2.5), Vector2(-2.5, -5.0), Vector2(-5.0, -2.5), Vector2(-5.0, -5.0)]},
}
## The most parts that the water knows (`stands`).
const MOST_STANDS := 8
## The way from the middle of an island to its shore.
const SHORE := 0.67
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
## Every part in the morning (`_there`) is one of three things: an image that the
## mirror makes, ground that no mirror changes, or, at the end of a place, what the
## mirror did not reach.
var _images: Array[MeshInstance3D] = []
var _lands: Array[MeshInstance3D] = []
var _ends: Array[MeshInstance3D] = []
## The images that she can walk to, from above (x, z), and how solid they are. The
## rest stays a memory, and while the mirror moves all of them are.
var _sures := PackedVector4Array()
var _sure := 0.0
var _found := false
const MOST_SURE := 6
const SURE := 0.94
const SURE_SECONDS := 0.7
const UNSURE_SECONDS := 0.3
## How far the mirror is on its way between two places, and how far the bridges on its
## other side have drawn back into the land.
var _glides := 0.0
var _leaves := 0.0
const GLIDE_SECONDS := 0.2
const ARRIVE_SECONDS := 0.5
const LEAVE_SECONDS := 1.4
const LEAVE_AFTER := 0.40
## Posts and snow stand out this far round the ground of the rules.
const ROUND := 0.26
var _level := {}
## True while she still moves the mirror. The game sets it.
var held := false
## True while the view still draws back from the ring to her. The game sets it.
var opens := false
## Breaths of light where the mirror could stand, while she moves it.
var _stands: Array[MeshInstance3D] = []
## How much each of them shows, and where she was a frame ago.
var _offers: Array[float] = []
var _her_place := Vector3.INF
const OFFER_SECONDS := 0.35
const OFFER_BY_DUSK := 0.6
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
const FILL_FAR := 11.0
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
var _deep_land: Image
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
	_images.clear()
	_lands.clear()
	_ends.clear()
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
	_sures.clear()
	_sure = 0.0
	_glides = 0.0
	_leaves = 0.0
	_found = false
	_offers.clear()
	_her_place = Vector3.INF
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
	_add_model(path, false, slides)
	if _set.has("land"):
		_add_model(_set["land"], true, slides)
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
	_air.material_override.set_shader_parameter("strength", float(_set.get("haze", 1.0)))
	if slides:
		for at: Vector3 in Rules.stands(level["mirror"]):
			var offer := _aura.duplicate() as MeshInstance3D
			offer.material_override = _material(StandShader)
			offer.material_override.render_priority = 1
			var frame := Rules.frame(level["mirror"]).orthonormalized()
			offer.transform = Transform3D(frame.scaled(Vector3.ONE * float(_set.get("mirror_size", 1.0)) * 1.06), at)
			_place.add_child(offer)
			_stands.append(offer)
	_water = ice.material
	var stands := PackedVector4Array()
	for part: Rect2 in _set["stands"]:
		stands.append(Vector4(part.get_center().x, part.get_center().y, part.size.x * 0.5, part.size.y * 0.5))
	_water.set_shader_parameter("parts", stands.size())
	stands.resize(MOST_STANDS)
	_water.set_shader_parameter("stands", stands)
	var lands := PackedVector4Array()
	for middle: Vector2 in _set.get("lands", []):
		lands.append(Vector4(middle.x, middle.y, SHORE, 0.0))
	var land_parts := lands.size()
	lands.resize(MOST_STANDS)
	_all.append(_water)
	_prints.show_place(_set["walk"], _set.get("dots", SnowPrints.DOTS), _set.get("steps_stay", SnowPrints.OPEN_SECONDS))
	_deep = (load(path + "deep.png") as Texture2D).get_image()
	_deep_land = (load(_set["land"] + "deep.png") as Texture2D).get_image() if _set.has("land") else null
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
		material.set_shader_parameter("lands", lands)
		material.set_shader_parameter("land_parts", land_parts)
		# The water is the same all through the game: it forgets the last place.
		material.set_shader_parameter("light_from", Vector4.ZERO)
		material.set_shader_parameter("echo", Vector4.ZERO)
		material.set_shader_parameter("open", 0.0)
		material.set_shader_parameter("front", 0.0)

## Adds the parts of a model, each in the dusk and in the morning. `stays` is ground
## that no mirror changes. Where there is such ground the ring lies on it, whole.
func _add_model(path: String, stays: bool, slides: bool) -> void:
	var model := (load(path + "set.glb") as PackedScene).instantiate()
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var gold := part.name.begins_with("Ring")
		if gold and slides and not stays:
			continue
		# 0 as it is, 1 its image, 2 the place itself in the morning.
		for kind: int in ([0] if gold else [0, 2]) if stays else ([0, 1, 2] if slides else [0, 1]):
			var copy := MeshInstance3D.new()
			copy.mesh = part.mesh
			copy.layers = 1 | Ice.MIRRORED_LAYER
			copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var material := _material(GoldShader if gold else SetShader)
			material.set_shader_parameter("reflection", kind > 0)
			if gold:
				material.set_shader_parameter("lone", slides)
				material.set_shader_parameter("shines", float(_set.get("ring_shines", 0.0)))
			else:
				var name := "morning" if kind > 0 else "dusk"
				material.set_shader_parameter("light", load(path + name + ".webp"))
				material.set_shader_parameter("scale", _set[name])
				material.set_shader_parameter("by_map", _set.has("snow_by_map"))
				material.set_shader_parameter("deep_map", load(path + "deep.png"))
				material.set_shader_parameter("stays", 1 if stays else (2 if kind == 2 else 0))
				if kind > 0:
					material.set_shader_parameter("dusk_light", load(path + "dusk.webp"))
					material.set_shader_parameter("dusk_scale", _set["dusk"])
				material.set_shader_parameter("ends", _set.get("ends", Vector4.ZERO))
				material.set_shader_parameter("rock", stays)
				material.set_shader_parameter("water", height)
			copy.material_override = material
			_place.add_child(copy)
			(_there if kind > 0 else _here).append(copy)
			if kind > 0:
				(_images if kind == 1 else (_lands if stays else _ends)).append(copy)
			elif gold and slides:
				# The set has the half ring of the bridge. Here it is whole.
				var other := copy.duplicate() as MeshInstance3D
				other.transform = Meeting.reflection_by(Geometry.vector(_level["meet"]), Geometry.vector(_level["goal"]))
				_place.add_child(other)
				_here.append(other)
	model.free()

func _material(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	_all.append(material)
	return material

const LOOK_SECONDS := 0.9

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
		_out = move_toward(_out, 0.0, delta * Motion.speed / float(_set.get("closes", CLOSE_SECONDS)))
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
	if not _lands.is_empty():
		_join(her, enabled, delta)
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
	return [_mirror, _puff, _cloud, _kicks[0], _air, her] + _there + _stands

## The bridges in the mirror go with it while it slides. Where it stops, those that
## she can walk to become solid, and a wave of light runs over them and over what
## they are images of.
func _join(her: CharacterVisual, enabled: bool, delta: float) -> void:
	delta *= Motion.speed
	if _fills_from != Vector3.INF:
		_fills = move_toward(_fills, 1.0, delta / FILL_SECONDS)
	if _echo < ECHO_AGAIN:
		_echo += delta * ECHO_SPEED
	var on_way := enabled and not Rules.stands(_level["mirror"]).any(func(at: Vector3) -> bool: return Vector2(at.x - _state["pivot"].x, at.z - _state["pivot"].z).length() < 0.02)
	_glides = move_toward(_glides, 1.0 if on_way else 0.0, delta / (GLIDE_SECONDS if on_way else ARRIVE_SECONDS))
	# They go once the light has come over them, and are back when it is gone.
	_leaves = move_toward(_leaves, 1.0, delta / LEAVE_SECONDS) if enabled and _out > LEAVE_AFTER else minf(_leaves, _out * _out)
	if her == null:
		return
	_offer(her.global_position * Vector3(1, 0, 1), enabled, delta)
	if not _state.has("pivot"):
		return
	var still := enabled and _out >= 0.9 and not held
	if not still:
		_found = false
		_sure = move_toward(_sure, 0.0, delta / UNSURE_SECONDS)
		return
	if not _found and _sure <= 0.0:
		_found = true
		_sures.clear()
		for ground: Dictionary in Geometry.grounds(_level, _state, her.global_position * Vector3(1, 0, 1)):
			if ground["image"] and ground["joined"] and _sures.size() < MOST_SURE:
				var rect: Rect2 = (ground["rect"] as Rect2).grow(ROUND)
				_sures.append(Vector4(rect.get_center().x, rect.get_center().y, rect.size.x * 0.5, rect.size.y * 0.5))
		_echo = 0.0
	elif _echo >= ECHO_AGAIN:
		_echo = 0.0
	_sure = move_toward(_sure, 1.0 if _found else 0.0, delta / (SURE_SECONDS if _found else UNSURE_SECONDS))

## Light in the shape of the glass, where the mirror could go: while she moves it, at
## the places that are free; while she has it with her and stands still, at the one
## where it would stand now, also when that is not where she is.
func _offer(feet: Vector3, enabled: bool, delta: float) -> void:
	var rests := feet.distance_to(_her_place) < 0.001 and _open <= 0.0 and not opens
	_her_place = feet
	var next := Rules.nearest_stand(_level["mirror"], feet)
	for index: int in _stands.size():
		var at := Rules.stands(_level["mirror"])[index]
		var much := 0.0
		if enabled:
			much = smoothstep(0.5, 1.6, at.distance_to(_state["pivot"])) if held and _out >= 1.0 else 0.0
		elif rests:
			much = OFFER_BY_DUSK if at.is_equal_approx(next) else 0.0
		if _offers.size() <= index:
			_offers.append(0.0)
		_offers[index] = move_toward(_offers[index], much, delta / OFFER_SECONDS)

## She has reached the ring: from it the morning comes over everything, and the
## place is what it was in the mirror.
func fill(from: Vector3) -> void:
	if _lands.is_empty() or _fills_from != Vector3.INF:
		return
	_fills_from = from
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
	for part: MeshInstance3D in _there:
		part.visible = _front > 0.0 or in_glass or _fills > 0.0 and not part in _images
	for part: MeshInstance3D in _images:
		part.global_transform = image
	for part: MeshInstance3D in _ends:
		part.visible = _fills > 0.0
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
	if not _lands.is_empty():
		_tell_join()
	var feet := Vector4(0.0, -100.0, 0.0, 0.8)
	if her != null:
		feet = Vector4(her.global_position.x, her.global_position.y, her.global_position.z, 0.8)
	for part: MeshInstance3D in _here:
		(part.material_override as ShaderMaterial).set_shader_parameter("figure", feet)
	for material: ShaderMaterial in _hers:
		material.set_shader_parameter("figure", feet)
	var theirs := Vector4(0.0, -100.0, 0.0, 0.8)
	if her != null and (_fills > 0.0 or _front > 0.0 and (pane * her.global_position).z > 0.0):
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

## What the shaders have to know of what she can walk to, of the light that runs over
## it, and of the end.
func _tell_join() -> void:
	var foot: Vector3 = _state.get("pivot", Vector3.ZERO)
	var echo := Vector4(foot.x, foot.z, _echo, smoothstep(0.0, 0.4, _echo) * (1.0 - smoothstep(ECHO_FAR * 0.55, ECHO_FAR, _echo))) if _echo < ECHO_FAR and _fills <= 0.0 else Vector4.ZERO
	var sures := _sures.duplicate()
	sures.resize(MOST_SURE)
	for material: ShaderMaterial in _all + _hers + _powder:
		material.set_shader_parameter("sures", sures)
		material.set_shader_parameter("sure_parts", _sures.size())
		material.set_shader_parameter("sure", SURE * smoothstep(0.0, 1.0, _sure))
		material.set_shader_parameter("echo", echo)
		material.set_shader_parameter("glides", smoothstep(0.0, 1.0, _glides))
		material.set_shader_parameter("leaves", smoothstep(0.0, 1.0, _leaves))
		material.set_shader_parameter("light_from", Vector4(_fills_from.x, 0.0, _fills_from.z, 1.0) if _fills > 0.0 else Vector4.ZERO)
		material.set_shader_parameter("come", FILL_FAR * _fills * lerpf(_fills, 1.0, 0.25))
	for index: int in _offers.size():
		_stands[index].visible = _offers[index] > 0.0
		_stands[index].material_override.set_shader_parameter("much", smoothstep(0.0, 1.0, _offers[index]))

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
	var on_land := _on_land(at)
	if not on_land and _front > 0.0 and _state.has("pivot") and Rules.normal(_state).dot(at - (_state["pivot"] as Vector3)) > 0.0:
		# Where some ground stays, a bridge and its image are one: they keep the same steps.
		beyond = _lands.is_empty()
		at = _image * at
		way = _image.basis * way
		side = 1 - side
	var deep := _deep_at(at, _deep_land if on_land else _deep)
	if deep >= POWDER_FROM and stood.distance_to(_stood[side_of]) > STRIDE:
		var kick := _kicks[side_of]
		kick.global_position = Vector3(stood.x, lift(stood) + 0.006, stood.z)
		kick.color.a = 0.75 * deep
		kick.restart()
	_stood[side_of] = stood
	_prints.press(Vector2(at.x, at.z), Vector2(way.x, way.z), side == 0, beyond)

## How deep the snow is at a point of this side: 0 on swept stone, 1 on snow.
func _deep_at(at: Vector3, deep: Image) -> float:
	var walk: Rect2 = _set["walk"]
	var on := (Vector2(at.x, at.z) - walk.position) / walk.size
	if deep == null or on.x < 0.0 or on.y < 0.0 or on.x >= 1.0 or on.y >= 1.0:
		return 0.0
	return deep.get_pixel(int(on.x * deep.get_width()), int(on.y * deep.get_height())).r

## Whether a point is on ground that no mirror changes.
func _on_land(at: Vector3) -> bool:
	return (_set.get("lands", []) as Array).any(func(middle: Vector2) -> bool: return pow(pow(absf(at.x - middle.x), 2.7) + pow(absf(at.z - middle.y), 2.7), 1.0 / 2.7) < SHORE)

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
	made.set_shader_parameter("curtain", not _lands.is_empty())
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
