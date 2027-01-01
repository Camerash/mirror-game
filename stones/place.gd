class_name StonePlace
extends Node3D
## All that is seen of a stage: the snowy land and its image, the mirror of ice, the
## water, the snow and her. It follows what `StonePlay` tells it and decides nothing.
##
## The image is not made and unmade. The whole land has one all the time, turned over by
## the mirror as it stands now, and the shader shows the part that the mirror sees. So
## it is right at every moment of a slide or a turn.

const Ice := preload("res://world/ice.gd")
const Snowfall := preload("res://world/snowfall.gd")
const TwoLights := preload("res://world/two_lights.gd")
const CharacterVisual := preload("res://world/character_visual.gd")
const LookShader := preload("res://stones/set.gdshader")
const WaterShader := preload("res://stones/water.gdshader")
const ImageShader := preload("res://stones/image.gdshader")
const RingShader := preload("res://stones/ring.gdshader")
const LandShader := preload("res://stones/land.gdshader")
const LandImageShader := preload("res://stones/land_image.gdshader")
const IceShader := preload("res://stones/ice.gdshader")
const IceClearShader := preload("res://stones/ice_clear.gdshader")
const IceInnerShader := preload("res://stones/ice_inner.gdshader")
const IceLowShader := preload("res://stones/ice_low.gdshader")
const IceClearLowShader := preload("res://stones/ice_clear_low.gdshader")
const DoorShader := preload("res://stones/door.gdshader")
const DoorLightShader := preload("res://stones/door_light.gdshader")
const FlakeShader := preload("res://world/two_lights_flake.gdshader")
const FigureShader := preload("res://stones/her.gdshader")
const BehindShader := preload("res://stones/her_behind.gdshader")
const FOLDER := "res://assets/sets/stones/"
const NOISES := preload("res://assets/sets/noise.png")

const WATER := -0.24
## Half the width and the height of the sheet of ice (`art_sources/stones/ice.py`).
const GLASS := Vector2(0.985, 2.80)
## She is larger than at the bridge, as the mirror is.
const HER := 1.45
## The scales of the pictures (`art_sources/stones/make.py`).
const DUSK := 0.75
const MORNING := 3.0
## How high black and white are in a `landN_map.png` (`art_sources/stones/land.py`).
const HIGH := Vector2(-0.05, 0.20)
## How much wider a `landN_far.exr` is than its map, on each side.
const FAR := 3.0
## The room round a stage where images can come.
const ROUND := 4
const SUN := Vector3(0.92, 0.50, -0.10)
## The branches of a fir reach over its place by this much.
const FIR_WIDE := 0.07
## So deep the image of land goes, as `set.gdshaderinc` has it.
const LAND_SINKS := 0.44
const SINKS := 0.016
## The height of the stone door, and the room in its doorway.
const DOOR_HIGH := 2.25
const DOORWAY := Vector2(0.64, 1.50)
const MOST_PIECES := 16
const PRINT_DOTS := 150.0
const FALLS := [[100, 0.030, 0.60, 0.55, 8.0], [80, 0.038, 0.70, 0.80, 7.0], [9, 0.052, 0.30, 1.15, 4.0]]
const WAVE_SPEED := 4.2
const WAVE_FAR := 10.0
const TAP_SECONDS := 0.8
const SHAKE_SECONDS := 0.75
const PASS_SECONDS := 1.1

var eye := StoneEye.new()
var her := CharacterVisual.new()
var ice := Ice.new()
var rule: StoneRule
## How far the ring, or the door, is lit by her.
var reached := 0.0
## 0 to 1: how much what is behind the back of the mirror shows through it.
var clear := 0.0

## Whether the glass is laid over the picture, and does not look at the finished picture behind it.
## On a phone this is much quicker; the cut sides of the ice then bend nothing. Proposed: the owner
## has to see it first.
var ice_blends := false:
	set(value):
		ice_blends = value
		_glass.shader = IceLowShader if value else IceShader
		_glass_clear.shader = IceClearLowShader if value else IceClearShader
		_land_real.set_shader_parameter("blends", value)
		_hear.clear()
		_told.clear()

var _set: Node3D = Node3D.new()
var _mirror := Node3D.new()
var _pane: MeshInstance3D
var _meshes := {}
## For each place its cell, whether it has a tree, and what stands on it and on its image.
var _stones: Array[Dictionary] = []
var _real := _material(LookShader)
var _image := _material(ImageShader)
var _door := _material(DoorShader)
var _door_light := _material(DoorLightShader)
var _door_image := _material(ImageShader)
var _ring := _material(RingShader)
var _ring_image := _material(RingShader)
var _land_real := _material(LandShader)
var _land_image := _material(LandImageShader)
var _land_over: MeshInstance3D
var _map: Image
var _map_at := Rect2()
var _inner := _material(IceInnerShader)
var _glass := _material(IceShader)
var _glass_clear := _material(IceClearShader)
## The same three for the view of the lake.
var _inner_low := _material(IceInnerShader)
var _glass_low := _material(IceLowShader)
var _glass_clear_low := _material(IceClearLowShader)
var _sheets: Array[ShaderMaterial] = [_glass, _glass_clear, _glass_low, _glass_clear_low]
var _cloth: Array[ShaderMaterial] = []
var _flakes: Array[ShaderMaterial] = []
var _falls: Array[GPUParticles3D] = []
var _kicks: Array[CPUParticles3D] = []
var _drops: CPUParticles3D
var _prints := SnowPrints.new()
var _glass_at := Vector3.ZERO
var _time := 0.0
var _wave := Vector4.ZERO
var _tap := Vector4.ZERO
var _shakes := {}
var _lit := 0.0
var _takes := false
## Whether her steps leave something in the snow.
var treads := true
## How far the water is behind the mirror (x, z and its turn).
var _drag := Vector3.ZERO
var _drag_goes := Vector3.ZERO
var _was := Vector3.INF
## 1 while the mirror is on its way, and 0 when it has come to rest.
var _apart := 0.0
## How long the mirror has been at rest.
var _rested := 99.0
## The pieces of land. Of each: its cells, and how far its image lies under the lake, now and soon.
var _pieces: Array[Dictionary] = []
## The piece that each place belongs to.
var _piece_of := {}
var _sank_for := Vector4.INF
## The last value of each uniform that `follow` tells, and the materials that know it.
var _told := {}
var _hear := {}
## The materials that show the water of the lake.
var _shows_lake: Array[ShaderMaterial] = []
var _sinks_go := false
## For how many pictures nothing has moved that the lake shows, and what it showed.
var _calm := 0
var _lake_saw := []
var _sank_on := Vector2i.ZERO
var _ring_at := Vector3.ZERO
var _trees_at: Array[Vector3] = []
## A ring on the glass where she went through it, and on which side of it she was.
var _passes := Vector4.ZERO
var _before := 0.0


func _ready() -> void:
	# The mirror is thin and always moves: its edges must not crawl.
	get_viewport().msaa_3d = Viewport.MSAA_4X
	_light()
	add_child(eye)
	eye.current = true
	# What only the lake sees is not in the stage's own view.
	eye.cull_mask &= ~Ice.MIRRORED_LAYER
	ice.camera = eye
	ice.height = WATER
	add_child(ice)
	ice.material.shader = WaterShader
	add_child(_set)
	add_child(_prints)
	add_child(her)
	var made := (load(FOLDER + "firs.glb") as PackedScene).instantiate()
	for part: MeshInstance3D in made.find_children("*", "MeshInstance3D", true, false):
		_meshes[String(part.name)] = part.mesh
	made.free()
	made = (load(FOLDER + "door.glb") as PackedScene).instantiate()
	_meshes["door"] = (made.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	made.free()
	her.scale = Vector3.ONE * HER
	her.size = HER
	_prints.larger = HER
	_prints.keeps = true
	var torus := TorusMesh.new()
	torus.inner_radius = 0.318
	torus.outer_radius = 0.352
	torus.rings = 72
	torus.ring_segments = 8
	_meshes["band"] = torus
	_real.set_shader_parameter("light", load(FOLDER + "firs_dusk.webp"))
	_real.set_shader_parameter("scale", DUSK)
	_image.set_shader_parameter("light", load(FOLDER + "firs_morning_z.webp"))
	_image.set_shader_parameter("light_x", load(FOLDER + "firs_morning_x.webp"))
	_image.set_shader_parameter("scale", MORNING)
	_door.set_shader_parameter("light", load(FOLDER + "door_dusk.webp"))
	_door.set_shader_parameter("scale", DUSK)
	_door.set_shader_parameter("cut_lines", load(FOLDER + "door_lines.png"))
	_door_image.set_shader_parameter("light", load(FOLDER + "door_morning_z.webp"))
	_door_image.set_shader_parameter("light_x", load(FOLDER + "door_morning_x.webp"))
	_door_image.set_shader_parameter("scale", MORNING)
	_ring_image.set_shader_parameter("image", true)
	# It lies on its stone, which has said already that the glass leaves it clear.
	_ring_image.render_priority = 3
	# What is real, then the lake, then the images: most of them lies under the lake.
	ice.material.render_priority = 1
	for material: ShaderMaterial in [_land_image, _image, _door_image]:
		material.render_priority = 2
	_shows_lake.append(ice.material)
	_shows_lake.append_array(_sheets)
	_make_mirror()
	_make_snow()
	_dress()
	for material: ShaderMaterial in _all():
		material.set_shader_parameter("noises", NOISES)
		material.set_shader_parameter("glass", GLASS)
		material.set_shader_parameter("open", 1.0)
		material.set_shader_parameter("water", WATER)
		material.set_shader_parameter("deep", StoneRule.DEEP)
		material.set_shader_parameter("sun_way", SUN.normalized())
	# The glass warms her less than at the bridge: before it she is on the blue side.
	for material: ShaderMaterial in _cloth:
		material.set_shader_parameter("open", 0.18)


func _light() -> void:
	var around := WorldEnvironment.new()
	var settings := Environment.new()
	settings.background_mode = Environment.BG_COLOR
	settings.background_color = Color(0.16, 0.21, 0.29)
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	settings.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	settings.glow_enabled = true
	settings.glow_intensity = 0.55
	settings.glow_bloom = 0.0
	settings.glow_hdr_threshold = 0.92
	around.environment = settings
	add_child(around)
	# The lake is too dark to show a glow, so its own view has none.
	var still := settings.duplicate() as Environment
	still.glow_enabled = false
	ice.eye.environment = still


func _material(shader: Shader) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = shader
	return made


## Everything that has to know where the mirror is.
func _all() -> Array[ShaderMaterial]:
	var all: Array[ShaderMaterial] = [_real, _image, _land_real, _land_image, _ring, _ring_image, _door, _door_light, _door_image, _inner, _inner_low, ice.material]
	all.append_array(_sheets)
	all.append_array(_cloth)
	all.append_array(_flakes)
	return all


func _make_mirror() -> void:
	var made := (load(FOLDER + "ice.glb") as PackedScene).instantiate() as Node3D
	for part: MeshInstance3D in made.find_children("*", "MeshInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_pane = part
		part.material_override = _inner
		_inner.next_pass = _glass
		_glass.next_pass = _glass_clear
		# The lake sees it in plainer layers.
		var low := part.duplicate() as MeshInstance3D
		low.layers = Ice.MIRRORED_LAYER
		low.material_override = _inner_low
		_inner_low.next_pass = _glass_low
		_glass_low.next_pass = _glass_clear_low
		part.get_parent().add_child(low)
	for material: ShaderMaterial in _sheets + [_inner, _inner_low]:
		material.set_shader_parameter("frost", load(FOLDER + "frost.png"))
	_mirror.add_child(made)
	add_child(_mirror)


func _make_snow() -> void:
	for fall: Array in FALLS:
		var layer := GPUParticles3D.new()
		Snowfall.fall(layer, fall[0], fall[1], fall[2], fall[3])
		var way := layer.process_material as ParticleProcessMaterial
		way.emission_box_extents = Vector3(fall[4], 0.5, fall[4])
		way.turbulence_influence_min = 0.0
		way.turbulence_influence_max = 0.025
		layer.lifetime = 9.0 / fall[3]
		layer.preprocess = 9.0 / fall[3]
		var flake := _flake(fall[2])
		var card := layer.draw_pass_1 as QuadMesh
		card.material = flake
		card.size = Vector2.ONE * float(fall[1])
		_falls.append(layer)
		add_child(layer)
	for index: int in 3:
		var puff := TwoLights._snow_puff()
		puff.mesh = puff.mesh.duplicate()
		(puff.mesh as QuadMesh).material = _flake(1.0)
		add_child(puff)
		if index == 2:
			_drops = puff
			puff.amount = 46
			puff.lifetime = 0.9
			puff.explosiveness = 0.8
			puff.emission_box_extents = Vector3(0.26, 0.30, 0.26)
			puff.initial_velocity_max = 0.22
			puff.gravity = Vector3(0.0, -2.2, 0.0)
			continue
		_kicks.append(puff)
		puff.amount = 18
		puff.lifetime = 0.42
		puff.emission_box_extents = Vector3(0.034, 0.002, 0.042)
		puff.initial_velocity_min = 0.12
		puff.initial_velocity_max = 0.46
		puff.damping_min = 1.0
		puff.damping_max = 2.6
		puff.scale_amount_min = 0.2
		puff.scale_amount_max = 0.7


func _flake(much: float) -> ShaderMaterial:
	var made := _material(FlakeShader)
	made.set_shader_parameter("much", much)
	# An image is only as wide as the mirror; the flakes over it take its light.
	made.set_shader_parameter("pane_reach", Vector3(1.0, 9.0, StoneRule.DEEP))
	made.set_shader_parameter("front", StoneRule.DEEP * 1.1)
	made.render_priority = 2
	_flakes.append(made)
	return made


func _dress() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for mesh: MeshInstance3D in her.find_children("*", "MeshInstance3D", true, false):
		if her.motion != null:
			her.motion.lids.append(mesh)
		for surface: int in mesh.mesh.get_surface_count():
			var made := _material(FigureShader)
			made.set_shader_parameter("colour", CharacterVisual.Colour)
			made.set_shader_parameter("relief", CharacterVisual.Relief)
			mesh.set_surface_override_material(surface, made)
			var behind := made.duplicate() as ShaderMaterial
			behind.shader = BehindShader
			behind.render_priority = 1
			made.next_pass = behind
			_cloth.append_array([made, behind] as Array[ShaderMaterial])
	if her.motion != null:
		her.motion.stepped.connect(_step)


## Puts up a stage.
func show_stage(stage: StoneRule) -> void:
	rule = stage
	for child: Node in _set.get_children():
		child.queue_free()
	_stones.clear()
	_shakes.clear()
	_trees_at.clear()
	reached = 0.0
	_wave = Vector4.ZERO
	var picture := Image.create(stage.size.x + ROUND * 2, stage.size.y + ROUND * 2, false, Image.FORMAT_R8)
	for cell: Vector2i in stage.stones:
		var tree: bool = stage.stones[cell]
		var is_door := stage.door.is_finite() and cell == Vector2i(roundi(stage.door.x), roundi(stage.door.y))
		tree = tree and not is_door
		var one := {"cell": cell, "tree": tree, "door": is_door, "real": Node3D.new(), "image": Node3D.new()}
		_set.add_child(one["real"])
		_set.add_child(one["image"])
		(one["real"] as Node3D).position = Vector3(cell.x, 0.0, cell.y)
		if tree:
			_trees_at.append(Vector3(cell.x, 0.5, cell.y))
			for side: Array in [["real", "fir", _real], ["image", "fir_image", _image]]:
				var fir := _put(_meshes["fir%d" % posmod(cell.x + cell.y, 2)], side[2])
				fir.reparent(one[side[0]], false)
				fir.transform = Transform3D.IDENTITY
				fir.position.y = 0.03
				one[side[1]] = fir
		if cell == stage.ring and not stage.door.is_finite():
			_ring_at = Vector3(cell.x, 0.03, cell.y)
			for side: Array in [["real", _ring], ["image", _ring_image]]:
				var band := _put(_meshes["band"], side[1])
				band.reparent(one[side[0]], false)
				band.position.y = 0.014
				band.scale.y = 0.7
		if is_door:
			_ring_at = Vector3(stage.door.x, 0.7, stage.door.y)
			var stands := Transform3D(Basis(Vector3.UP, stage.door.z - PI * 0.5), Vector3.UP * 0.02)
			for side: Array in [["real", "stands", _door], ["image", "stands_image", _door_image]]:
				var stone := _put(_meshes["door"], side[2])
				stone.reparent(one[side[0]], false)
				stone.transform = stands
				one[side[1]] = stone
			var mist := QuadMesh.new()
			mist.size = DOORWAY
			mist.center_offset.y = DOORWAY.y * 0.5
			var light := _put(mist, _door_light)
			light.reparent(one["real"], false)
			light.transform = stands * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)
		_stones.append(one)
		picture.set_pixel(cell.x + ROUND, cell.y + ROUND, Color.WHITE)
	_show_land(stage)
	var way := StoneRule.out_of(stage.door.z) if stage.door.is_finite() else Vector2.ZERO
	_land_real.set_shader_parameter("door_at", Vector4(stage.door.x, stage.door.y, way.x, way.y) if way != Vector2.ZERO else Vector4.ZERO)
	take_her(false)
	var cells := ImageTexture.create_from_image(picture)
	var pieces := _find_pieces(stage, picture.get_size())
	var ground := Rect2(-0.6, -0.6, stage.size.x + 0.2, stage.size.y + 0.2)
	_prints.show_place(ground, PRINT_DOTS)
	for material: ShaderMaterial in [_real, _image, _land_real, _land_image, _ring_image, _door, _door_image, ice.material] + _sheets:
		material.set_shader_parameter("cells", cells)
		material.set_shader_parameter("pieces", pieces)
		material.set_shader_parameter("cells_at", Vector4(-0.5 - ROUND, -0.5 - ROUND, picture.get_width(), picture.get_height()))
		material.set_shader_parameter("prints", _prints.get_texture())
		material.set_shader_parameter("prints_at", Vector4(ground.position.x, ground.position.y, ground.size.x, ground.size.y))
	follow(stage.mirror, 0.0, 0.0, 0.0)


## What comes later is drawn once, tiny, while the stage opens, in both views, so that nothing
## waits for it then. The eye has to stand where the stage wants it.
func meet() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var later: Array = _stones.filter(func(one: Dictionary) -> bool: return one["tree"] or one["door"] or one["cell"] == rule.ring).map(func(one: Dictionary) -> Node: return one["image"])
	FirstLook.meet(self, later + [_mirror, _kicks[0], _drops], eye)
	ice.follow()
	FirstLook.meet(self, later + [_mirror, _land_over], ice.eye)


## The land of a stage is one mesh with its own light. It is there twice: as it is, and
## turned over by the mirror.
func _show_land(stage: StoneRule) -> void:
	var name_ := FOLDER + "land%d" % stage.number
	var made := (load(name_ + ".glb") as PackedScene).instantiate()
	var mesh := (made.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	made.free()
	_put(mesh, _land_real)
	_land_over = _put(mesh, _land_image)
	var map: Texture2D = load(name_ + "_map.png")
	_map = map.get_image()
	_map_at = Rect2(-1.5, -1.5, stage.size.x + 2.0, stage.size.y + 2.0)
	var far: Texture2D = load(name_ + "_far.exr")
	for material: ShaderMaterial in _sheets:
		material.set_shader_parameter("land", map)
		material.set_shader_parameter("land_at", Vector4(_map_at.position.x, _map_at.position.y, _map_at.size.x, _map_at.size.y))
		material.set_shader_parameter("far_land", far)
		material.set_shader_parameter("far_at", Vector4(_map_at.position.x - FAR, _map_at.position.y - FAR, _map_at.size.x + FAR * 2.0, _map_at.size.y + FAR * 2.0))
	ice.material.set_shader_parameter("far_land", far)
	ice.material.set_shader_parameter("far_at", Vector4(_map_at.position.x - FAR, _map_at.position.y - FAR, _map_at.size.x + FAR * 2.0, _map_at.size.y + FAR * 2.0))
	_land_real.set_shader_parameter("light", load(name_ + "_dusk.webp"))
	_land_real.set_shader_parameter("scale", DUSK)
	_land_image.set_shader_parameter("light", load(name_ + "_morning_z.webp"))
	_land_image.set_shader_parameter("light_x", load(name_ + "_morning_x.webp"))
	_land_image.set_shader_parameter("scale", MORNING)
	_land_image.set_shader_parameter("far_land", far)
	_land_image.set_shader_parameter("far_at", Vector4(_map_at.position.x - FAR, _map_at.position.y - FAR, _map_at.size.x + FAR * 2.0, _map_at.size.y + FAR * 2.0))
	for material: ShaderMaterial in [_land_real, _land_image]:
		material.set_shader_parameter("land", map)
		material.set_shader_parameter("land_at", Vector4(_map_at.position.x, _map_at.position.y, _map_at.size.x, _map_at.size.y))


func _put(mesh: Mesh, material: ShaderMaterial) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.mesh = mesh
	made.material_override = material
	made.layers = 1 | Ice.MIRRORED_LAYER
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_set.add_child(made)
	return made


## What the view must show: the stones with what stands on them, the mirror and its images.
func corners(glass: Vector3) -> PackedVector3Array:
	var points := PackedVector3Array()
	for one: Dictionary in _stones:
		var cell: Vector2i = one["cell"]
		for off: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
			points.append(Vector3(cell.x + off.x, WATER, cell.y + off.y))
		points.append(Vector3(cell.x, 1.10 if one["tree"] else (DOOR_HIGH if one["door"] else 0.8 * HER + 0.05), cell.y))
	# The images come and go all over the stage.
	for corner: Vector2 in [Vector2(-0.5, -0.5), Vector2(rule.size.x - 0.5, -0.5), Vector2(rule.size) - Vector2(0.5, 0.5), Vector2(-0.5, rule.size.y - 0.5)]:
		points.append(Vector3(corner.x, WATER, corner.y))
	for cell: Vector2i in rule.gold(glass):
		for off: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
			points.append(Vector3(cell.x + off.x, WATER, cell.y + off.y))
	for side: float in [-1.1, 1.1]:
		var post := Vector2(glass.x, glass.y) + StoneRule.along(glass.z) * side
		points.append(Vector3(post.x, 0.0, post.y))
		points.append(Vector3(post.x, 2.7, post.y))
	return points


## The mirror as it stands now. `lift` is how far it hangs over the water, and `held`
## (0 to 1) how much the light of the glass shows where it reaches.
func follow(glass: Vector3, lift: float, held: float, delta: float) -> void:
	_pass(glass, delta)
	_glass_at = glass
	_time += delta
	var out := Vector3(sin(glass.z), 0.0, cos(glass.z))
	var foot := Vector3(glass.x, 0.0, glass.y)
	_mirror.transform = Transform3D(Basis(Vector3.UP, glass.z), foot + Vector3.UP * lift)
	var pane := Transform3D(Basis(Vector3.UP.cross(-out), Vector3.UP, -out), foot).affine_inverse()
	var over := Basis(Vector3.RIGHT - out * 2.0 * out.x, Vector3.UP, Vector3.BACK - out * 2.0 * out.z)
	var turned := StoneRule.image_of(glass, Vector2.ZERO)
	_land_over.transform = Transform3D(over, Vector3(turned.x, 0.0, turned.y))
	var bare := PackedFloat32Array()
	bare.resize(maxi(_pieces.size(), MOST_PIECES))
	for one: Dictionary in _stones:
		var cell: Vector2i = one["cell"]
		var seen := StoneRule.local(glass, cell)
		var image: Node3D = one["image"]
		image.visible = absf(seen.x) < 1.6 and seen.y > -0.7 and seen.y < StoneRule.DEEP + 0.7
		if image.visible:
			var at := StoneRule.image_of(glass, cell)
			image.transform = Transform3D(over, Vector3(at.x, 0.0, at.y))
			if one["tree"] or one["door"]:
				# What is real comes first, and so does she: near it the image of a fir or a door is
				# small, and grows again as a whole when it has passed.
				var off := at.distance_to(Vector2(her.position.x, her.position.z)) if her.position.y > -0.3 else 1.0
				for real: Vector2i in rule.stones:
					off = minf(off, at.distance_to(real))
				var grown := smoothstep(0.50, 0.96, off)
				var stands: MeshInstance3D = one["fir_image" if one["tree"] else "stands_image"]
				# It goes into the lake with its land and comes out of it, in its full size. A fir stays on
				# its land as long as that shows; the door is high, and takes the whole way for it.
				var left: float = _piece_of[cell]["sunk"]
				var sunk := smoothstep(0.0, 1.0, left)
				var drowned := smoothstep(0.55, 1.0, sunk) if one["tree"] else smoothstep(0.0, 0.92, left)
				image.position.y = -LAND_SINKS * sunk - stands.get_aabb().end.y * drowned
				stands.visible = grown > 0.02 and drowned < 0.999 and absf(seen.x) < 1.42
				image.transform.basis = over * Basis.from_scale(Vector3.ONE * maxf(grown, 0.01))
				var number: int = _piece_of[cell]["number"]
				bare[number] = maxf(bare[number], 1.0 - grown * (1.0 - drowned))
				stands.set_instance_shader_parameter("wide", FIR_WIDE * clampf(minf(off * 2.0, seen.y * 4.0), 0.0, 1.0))
	_tell("bare", bare, [_land_image])
	_shake(delta)
	_tap.w = maxf(_tap.w - delta / TAP_SECONDS, 0.0)
	if _wave.w > 0.0:
		_wave.z += delta * WAVE_SPEED
		_wave.w = maxf(smoothstep(0.0, 0.14 * WAVE_SPEED, _wave.z), 0.001) * (1.0 - smoothstep(WAVE_FAR * 0.35, WAVE_FAR, _wave.z))
	_trail(glass, delta)
	_sink(glass, delta)
	var late := glass + _drag
	var late_out := Vector3(sin(late.z), 0.0, cos(late.z))
	var pane_late := Transform3D(Basis(Vector3.UP.cross(-late_out), Vector3.UP, -late_out), Vector3(late.x, 0.0, late.y)).affine_inverse()
	var from_pane := Projection(pane.affine_inverse())
	var from_late := Projection(pane_late.affine_inverse())
	var feet := her.position
	# Her shade goes with her.
	feet.y += 2.0 * (1.0 - smoothstep(0.0, 0.30, _left(feet)))
	if _takes:
		take_her(true)
	var on_gold: bool = rule.stones.get(cell_of(feet), true) != false and carried(feet)
	_lit = move_toward(_lit, 1.0 if on_gold else 0.0, delta / 0.28)
	_tell("to_pane", Projection(pane))
	_tell("from_pane", from_pane)
	_tell("ice_time", _time)
	_tell("held", held)
	_tell("apart", smoothstep(0.0, 1.0, _apart))
	_tell("wave", _wave)
	_tell("tap", _tap)
	_tell("figure", Vector4(feet.x, feet.y, feet.z, 0.8 * HER))
	_tell("lit", _lit)
	_tell("to_pane_late", Projection(pane_late), _shows_lake)
	_tell("from_pane_late", from_late, _shows_lake)
	# What is long at rest stays so.
	_tell("rested", minf(_rested, 99.0), _shows_lake)
	_tell("over_x", sin(glass.z) * sin(glass.z), [_image, _door_image, _land_image])
	_tell("reached", reached, [_ring])
	_tell("breath", 0.5 + 0.5 * sin(_time * 1.6), [_ring])
	_tell("woken", reached, [_door, _door_light, _land_real])
	_tell("door_time", _time, [_door, _door_light, _land_real])
	var tree := Vector3.ZERO
	for at: Vector3 in _trees_at:
		var on := _on_glass(at)
		if on.z > tree.z and absf(on.x) < 1.5:
			tree = on
	_tell("clear", clear, _sheets)
	_tell("her_on", _on_glass(feet + Vector3.UP * 0.40 * HER), _sheets)
	_tell("ring_on", _on_glass(_ring_at), _sheets)
	_tell("tree_on", tree, _sheets)
	_tell("passes", _passes, _sheets)
	var sight := -eye.global_basis.z
	var middle := eye.global_position + sight * (-eye.global_position.y / minf(sight.y, -0.05))
	for index: int in _falls.size():
		_falls[index].global_position = middle + Vector3(-0.6, 5.0, -0.2) - (sight * 4.0 if index == 2 else Vector3.ZERO)
	# The lake shows only blurred, pale images. While none of them moves it needs them anew only in
	# every second picture.
	var now := [eye.global_transform, glass, feet, lift, held, reached, ice.view.size]
	_calm = _calm + 1 if now == _lake_saw and _apart == 0.0 and _wave.w <= 0.0 and _tap.w <= 0.0 and _passes.w <= 0.0 and _shakes.is_empty() and not _sinks_go else 0
	_lake_saw = now
	ice.view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if _calm < 4 else SubViewport.UPDATE_ONCE if _calm % 2 == 0 else SubViewport.UPDATE_DISABLED


## Tells a value to all materials that know it, and only when it has changed: each one told is sent
## to the graphics chip anew.
func _tell(what: StringName, value: Variant, only: Array[ShaderMaterial] = []) -> void:
	if _told.has(what) and _told[what] == value:
		return
	_told[what] = value
	if not _hear.has(what):
		_hear[what] = (only if not only.is_empty() else _all()).filter(func(material: ShaderMaterial) -> bool:
			return material.shader.get_shader_uniform_list().any(func(one: Dictionary) -> bool: return one["name"] == what))
	for material: ShaderMaterial in _hear[what]:
		material.set_shader_parameter(what, value)


## How far the image of each piece of land lies under the lake. Real land comes first: an image that
## has almost no room beside it goes down as a whole, and never pops. What carries her stays up.
func _sink(glass: Vector3, delta: float) -> void:
	var moves := smoothstep(0.0, 1.0, _apart)
	var new := Vector4(glass.x, glass.y, glass.z, moves)
	var feet := Vector2(her.position.x, her.position.z)
	var on := Vector2i(StoneRule.image_of(glass, feet).round()) if rule.stones.get(Vector2i(feet.round()), true) and rule.carries(glass, feet) else Vector2i(-99, -99)
	if new != _sank_for or on != _sank_on:
		_sank_for = new
		_sank_on = on
		for piece: Dictionary in _pieces:
			piece["goal"] = 0.0 if (piece["cells"] as Dictionary).has(on) else 1.0 - _room(piece, glass, moves)
	var changed := false
	for piece: Dictionary in _pieces:
		# It goes down at once, and comes up no faster than an eye can follow. Where the mirror rests
		# and makes no image, one that comes will come from under the lake.
		var sunk := maxf(piece["goal"], piece["sunk"] - delta / 0.55)
		changed = changed or sunk != piece["sunk"]
		piece["sunk"] = sunk
	_sinks_go = changed
	if changed:
		_tell_sinks()


func _tell_sinks() -> void:
	var sinks := PackedFloat32Array()
	sinks.resize(MOST_PIECES)
	for index: int in mini(_pieces.size(), MOST_PIECES):
		sinks[index] = smoothstep(0.0, 1.0, _pieces[index]["sunk"])
	for material: ShaderMaterial in _sheets + [_land_image, ice.material]:
		material.set_shader_parameter("sinks", sinks)


## Every image is where it belongs at once: nobody saw it come.
func rise() -> void:
	for piece: Dictionary in _pieces:
		piece["sunk"] = 1.0 - _room(piece, _glass_at, 0.0)
	_sank_for = Vector4.INF
	_tell_sinks()


## Finds the pieces of land of a stage. Returns a picture with the nearest of them for every place.
func _find_pieces(stage: StoneRule, size: Vector2i) -> ImageTexture:
	_pieces.clear()
	_piece_of.clear()
	var left := stage.stones.keys()
	while not left.is_empty():
		var open: Array = [left.pop_back()]
		var cells := {}
		while not open.is_empty():
			var cell: Vector2i = open.pop_back()
			cells[cell] = true
			for way: Vector2i in StoneRule.WAYS:
				if left.has(cell + way):
					left.erase(cell + way)
					open.append(cell + way)
		_pieces.append({"cells": cells, "goal": 0.0, "sunk": 1.0, "number": _pieces.size()})
		for cell: Vector2i in cells:
			_piece_of[cell] = _pieces.back()
	var nearest := Image.create(size.x, size.y, false, Image.FORMAT_R8)
	for z: int in size.y:
		for x: int in size.x:
			var best := INF
			var of := 0
			for index: int in _pieces.size():
				for cell: Vector2i in _pieces[index]["cells"]:
					var far := Vector2(cell).distance_squared_to(Vector2(x - ROUND, z - ROUND))
					if far < best:
						best = far
						of = index
			nearest.set_pixel(x, z, Color8(of, 0, 0))
	_sank_for = Vector4.INF
	_tell_sinks()
	return ImageTexture.create_from_image(nearest)


## How well the image of a piece of land has room beside the real land, from 0 to 1. While the mirror
## moves (`moves`) it also counts how much of it the land takes.
func _room(piece: Dictionary, glass: Vector3, moves: float) -> float:
	if piece.get("for", Vector3.INF) != glass:
		piece["for"] = glass
		piece["has"] = _count_room(piece["cells"], glass)
	var has: Vector2 = piece["has"]
	return smoothstep(0.0, 0.5, has.x) * lerpf(1.0, smoothstep(0.08, 0.70, has.x / maxf(has.y, 0.01)), moves)


## How many places of its image have room (x), of how many that the glass shows (y). This runs in every
## picture while the mirror moves, so it looks only at what can count.
func _count_room(cells: Dictionary, glass: Vector3) -> Vector2:
	const STEPS := 5
	const SHARE := 1.0 / (STEPS * STEPS)
	# No point of a place is farther from its middle.
	const REACH := 0.567
	var room := 0.0
	var all := 0.0
	var foot := Vector2(glass.x, glass.y)
	var along := StoneRule.along(glass.z)
	var out := StoneRule.out_of(glass.z)
	for cell: Vector2i in cells:
		var middle := Vector2(cell) - foot
		if middle.dot(out) < -REACH or absf(middle.dot(along)) > 1.0 + REACH:
			continue
		for n: int in STEPS * STEPS:
			var off := middle + (Vector2(n % STEPS, n / STEPS) + Vector2(0.5, 0.5)) / STEPS - Vector2(0.5, 0.5)
			var before := off.dot(out)
			if not StoneRule.reflects(Vector2(off.dot(along), before)):
				continue
			all += SHARE
			var image := foot + off - out * 2.0 * before
			var by := Vector2i(image.round())
			var free := true
			for near: int in 9:
				var real := by + Vector2i(near % 3 - 1, near / 3 - 1)
				if rule.stones.has(real) and ((image - Vector2(real)).abs() - Vector2(0.32, 0.32)).max(Vector2.ZERO).length() <= 0.25:
					free = false
					break
			if free:
				room += SHARE
	return Vector2(room, all)


## The water does not follow the mirror at once: it comes after it, goes a little too far, and rests.
func _trail(glass: Vector3, delta: float) -> void:
	if _was == Vector3.INF:
		_was = glass
	var moved := Vector3(glass.x - _was.x, glass.y - _was.y, wrapf(glass.z - _was.z, -PI, PI))
	var rests := glass.distance_to(Vector3(floorf(glass.x) + 0.5, floorf(glass.y) + 0.5, snappedf(glass.z, StoneRule.QUARTER))) < 0.004
	_apart = move_toward(_apart, 0.0 if rests and glass.distance_to(_was) < 0.004 else 1.0, delta / (0.34 if rests else 0.20))
	_was = glass
	_rested = _rested + delta if rests and moved.length() < 0.004 else 0.0
	_drag -= moved
	var step := minf(delta, 0.05)
	_drag_goes += (-_drag * 24.0 - _drag_goes * 6.4) * step
	_drag = (_drag + _drag_goes * step).clamp(Vector3(-0.9, -0.9, -0.6), Vector3(0.9, 0.9, 0.6))


## Whether the door takes her: what of her is past it is gone.
func take_her(takes: bool) -> void:
	_takes = takes
	var way := StoneRule.out_of(rule.door.z) if takes else Vector2.ZERO
	# Once most of her is in, the light reaches out for the foot that she still has outside.
	var after := 0.24 * smoothstep(0.12, -0.10, _left(her.position))
	for material: ShaderMaterial in _cloth:
		material.set_shader_parameter("leaves", Vector3(way.x, way.y, way.dot(Vector2(rule.door.x, rule.door.y)) + after if takes else -1000.0))


## How far she is out of the door, while it takes her: 0 or less, and she is gone.
func _left(at: Vector3) -> float:
	return (Vector2(at.x, at.z) - Vector2(rule.door.x, rule.door.y)).dot(StoneRule.out_of(rule.door.z)) if _takes else 1.0


## Where the eye sees a point through the mirror: along the glass, and up; and 1 when the
## ice stands between them.
func _on_glass(at: Vector3) -> Vector3:
	var from := _mirror.global_transform.affine_inverse() * eye.global_position
	var to := _mirror.global_transform.affine_inverse() * at
	if is_zero_approx(from.z - to.z):
		return Vector3(9.0, 9.0, 0.0)
	var on := from.lerp(to, from.z / (from.z - to.z))
	return Vector3(on.x, on.y, clampf(-to.z * signf(from.z) * 6.0, 0.0, 1.0))


## She goes through the glass as through water, and it answers.
func _pass(glass: Vector3, delta: float) -> void:
	var side := StoneRule.local(glass, Vector2(her.position.x, her.position.z))
	if glass.is_equal_approx(_glass_at) and side.y * _before < 0.0 and absf(side.x) < 1.0 and absf(side.y - _before) < 0.3:
		_passes = Vector4(side.x, 0.42, 0.0, 1.0)
		ice.ring(Vector3(her.position.x, WATER, her.position.z))
	_before = side.y
	_passes.z += delta * 1.5
	_passes.w = maxf(_passes.w - delta / PASS_SECONDS, 0.0)


static func cell_of(at: Vector3) -> Vector2i:
	return Vector2i(roundi(at.x), roundi(at.z))


func carried(at: Vector3) -> bool:
	return rule.carries(_glass_at, Vector2(at.x, at.z))


## How high the snow is at a place, on the land or on its image.
func height(at: Vector2, glass: Vector3) -> float:
	var on := _land(at)
	if on.r < 0.52:
		var other := _land(StoneRule.image_of(glass, at))
		if other.r > on.r:
			on = other
	return lerpf(HIGH.x, HIGH.y, on.g) - SINKS * 0.6


func _land(at: Vector2) -> Color:
	var dot := ((at - _map_at.position) / _map_at.size * Vector2(_map.get_size())).clamp(Vector2.ZERO, Vector2(_map.get_size()) - Vector2.ONE)
	return _map.get_pixelv(Vector2i(dot))


## Lights what she can walk to with a wave that starts at `from`, warm, or `pale` as a door.
func light_way(cells: Dictionary, from: Vector2, pale := false) -> void:
	mark(cells)
	_wave = Vector4(from.x, from.y, 0.0, 0.001)
	for material: ShaderMaterial in _all():
		material.set_shader_parameter("wave_pale", 1.0 if pale else 0.0)


func mark(cells: Dictionary) -> void:
	var dots := Image.create(rule.size.x + ROUND * 2, rule.size.y + ROUND * 2, false, Image.FORMAT_R8)
	for cell: Vector2i in cells:
		# Gold very far from the stage is out of this picture, and out of sight.
		if Rect2i(Vector2i.ZERO, dots.get_size()).has_point(cell + Vector2i(ROUND, ROUND)):
			dots.set_pixel(cell.x + ROUND, cell.y + ROUND, Color.WHITE)
	var shown_ := ImageTexture.create_from_image(dots)
	_land_real.set_shader_parameter("reaches", shown_)
	_land_image.set_shader_parameter("reaches", shown_)


func answer_tap(at: Vector2) -> void:
	_tap = Vector4(at.x, 0.03, at.y, 1.0)


## A fir shakes and drops some snow: this one is full. `at` is where it was touched, the
## fir itself or its image; both move.
func shake(cell: Vector2i, at: Vector2) -> void:
	_shakes[cell] = 0.0
	_drops.global_position = Vector3(at.x, 0.62, at.y)
	_drops.restart()


func _shake(delta: float) -> void:
	for cell: Vector2i in _shakes.keys():
		_shakes[cell] += delta
		var t: float = _shakes[cell]
		var bend := Vector2.ZERO if t > SHAKE_SECONDS else Vector2(sin(t * 27.0), sin(t * 23.0) * 0.6) * 0.10 * pow(1.0 - t / SHAKE_SECONDS, 1.5)
		for one: Dictionary in _stones:
			if one["cell"] == cell:
				(one["fir"] as MeshInstance3D).set_instance_shader_parameter("sway", bend)
				(one["fir_image"] as MeshInstance3D).set_instance_shader_parameter("sway", bend)
		if t > SHAKE_SECONDS:
			_shakes.erase(cell)


func splash(at: Vector3) -> void:
	ice.ring(Vector3(at.x, WATER, at.z))


## Her steps stay in the snow as long as the stage lasts. Those on real land are in its image too.
## Those that she makes on an image are a history of their own: they belong to the land that it
## shows and go with it wherever the mirror puts it, but real land never has them.
func _step(side: int, at: Vector3, way: Vector3) -> void:
	if not treads or at.y > her.position.y + 0.05 or _left(at) < 0.1:
		return
	var kick := _kicks[side]
	kick.global_position = Vector3(at.x, her.position.y + SINKS + 0.006, at.z)
	kick.color.a = 0.6
	kick.restart()
	var flat := Vector2(at.x, at.z)
	var ahead := Vector2(way.x, way.z)
	var beyond: bool = rule.stones.get(Vector2i(flat.round()), true) != false
	if beyond:
		ahead = StoneRule.image_of(_glass_at, flat + ahead) - StoneRule.image_of(_glass_at, flat)
		flat = StoneRule.image_of(_glass_at, flat)
		side = 1 - side
	_prints.press(flat, ahead, side == 0, beyond)


func forget_steps() -> void:
	_prints.forget()


## The outline of the mirror on the screen.
func outline(wider := 0.0) -> PackedVector2Array:
	var points := PackedVector2Array()
	for side: float in [-1.05, 1.05]:
		points.append(eye.unproject_position(_mirror.global_transform * Vector3(side, 2.86, 0.0)))
		points.append(eye.unproject_position(_mirror.global_transform * Vector3(side, -0.06, 0.0)))
	if wider > 0.0:
		var grown := Geometry2D.offset_polygon(Geometry2D.convex_hull(points), wider)
		if not grown.is_empty():
			return grown[0]
	return points
