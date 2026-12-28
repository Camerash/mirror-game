class_name MirrorSheet
extends Node3D

signal transition_finished
signal pose_changed

const TrialGlass := preload("res://world/trial_glass.gdshader")
const Ice := preload("res://world/ice.gd")
const Frame := preload("res://world/mirror_frame.gd")
const Rules := preload("res://core/mirror_state.gd")
const RibbonShader := preload("res://world/mirror_ribbon.gdshader")
const GuideShader := preload("res://world/mirror_guides.gdshader")
const MoteShader := preload("res://world/mirror_motes.gdshader")
const LightShader := preload("res://world/mirror_light.gdshader")
## Strength of the light that the frame puts on the water: at rest, and held.
const LIGHT_REST := 0.22
const LIGHT_HELD := 0.34
## The light plane lies this far above the water, to avoid z-fighting.
const LIGHT_LIFT := 0.03
## The light plane is this much larger than the pane, on each side.
const LIGHT_MARGIN := 3.0

var frame := Frame.new()
## True in a place that draws its own mirror (`world/two_lights.gd`).
var put_away := false
## Holds every visible part, so the whole pane can rise without touching the
## mirror's own pose.
var body := Node3D.new()
var panel_size := Vector2(3, 3)
var rotation_motion: Tween
var sheet := MeshInstance3D.new()
var edges := MeshInstance3D.new()
var ribbons := MeshInstance3D.new()
var guides := MeshInstance3D.new()
var motes := MeshInstance3D.new()
var sheet_material := ShaderMaterial.new()
var edge_material := StandardMaterial3D.new()
var ribbon_material := ShaderMaterial.new()
var guide_material := ShaderMaterial.new()
var mote_material := ShaderMaterial.new()
## The light of the frame on the water. It lies level and is not part of `body`.
var light := MeshInstance3D.new()
var light_material := ShaderMaterial.new()
## The height of the water. Glass and light both use it.
var water_level := -100.0:
	set(value):
		water_level = value
		sheet_material.set_shader_parameter("water_level", value)
		light_material.set_shader_parameter("water_level", value)
var state: Dictionary = {}
var editing := false
## A lowered direct mirror keeps its panel: a faint dashed outline shows where
## it comes back. The classic editor never produces this state.
var lowered := false
## The pointer rests on a standing mirror: its solid outline shows the grab area.
var hovered := false
var transitioning := false
## The glass is on its way down (`sink`).
var _sinking := false
var elapsed := 0.0
var settle_time := 0.0
var drawn_bounds := AABB()
var has_geometry := false
var _built := false

func _ready() -> void:
	sheet_material.shader = TrialGlass
	sheet_material.render_priority = 64
	sheet.material_override = sheet_material
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The water mirrors the pane, not its frame: two frames read as one tall pane.
	sheet.layers = 1 | Ice.MIRRORED_LAYER
	edges.material_override = edge_material
	edges.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ribbons.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	guides.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	edge_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	edge_material.render_priority = 80
	edge_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	edge_material.albedo_color = Color("c3f1f2")
	edge_material.emission_enabled = true
	edge_material.emission = Color("9ee9f2")
	edge_material.emission_energy_multiplier = 1.35
	ribbon_material.shader = RibbonShader
	ribbon_material.render_priority = 72
	ribbons.material_override = ribbon_material
	guide_material.shader = GuideShader
	guide_material.render_priority = 70
	guides.material_override = guide_material
	mote_material.shader = MoteShader
	mote_material.render_priority = 74
	motes.material_override = mote_material
	light_material.shader = LightShader
	light_material.render_priority = 1
	light_material.set_shader_parameter("tint", Color("9ee9f2"))
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	light.mesh = plane
	light.material_override = light_material
	light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light.top_level = true
	light.visible = false
	add_child(light)
	add_child(body)
	for part: Node3D in [frame, sheet, edges, ribbons, guides, motes]:
		body.add_child(part)

func set_state(next_state: Dictionary, bounds: AABB, is_editing: bool) -> void:
	if next_state == state and bounds == drawn_bounds and editing == is_editing and _built != put_away:
		return
	var dimensions := Vector2(clampf(float(next_state.get("width", 3.0)), 1.0, 6.0), clampf(float(next_state.get("height", 3.0)), 1.0, 6.0))
	var next_lowered := not bool(next_state.get("enabled", false)) and not is_editing
	var rebuild := editing != is_editing or lowered != next_lowered or not _built or dimensions != panel_size
	panel_size = dimensions
	state = next_state.duplicate(true)
	editing = is_editing
	lowered = next_lowered
	drawn_bounds = bounds
	has_geometry = state.has("axis")
	visible = has_geometry and not put_away
	if not has_geometry:
		cancel_transition()
		return
	global_position = state["pivot"]
	global_basis = Rules.frame(state)
	# What is put away is not built: its shaders would be made for nothing.
	_built = not put_away
	if put_away:
		return
	if rebuild:
		var quad := QuadMesh.new()
		quad.size = panel_size
		sheet.mesh = quad
		_draw_edges(panel_size.x, panel_size.y)
		_draw_ribbons(panel_size.x, panel_size.y)
		_draw_guides(panel_size.x, panel_size.y)
		_draw_motes(panel_size.x, panel_size.y)
	var enabled: bool = state.get("enabled", false)
	frame.update_frame(panel_size, editing and not hovered, enabled)
	sheet.visible = enabled or _sinking
	ribbons.visible = enabled
	guides.visible = enabled or editing
	motes.visible = enabled
	edges.visible = editing or lowered or (hovered and enabled)
	sheet_material.set_shader_parameter("panel_size", panel_size)
	sheet_material.set_shader_parameter("removal", not enabled)
	var source_sign := float(state.get("source_sign", 1.0))
	ribbon_material.set_shader_parameter("source_sign", source_sign)
	guide_material.set_shader_parameter("source_sign", source_sign)
	guide_material.set_shader_parameter("guide_alpha", 0.35 if not enabled else 1.0)
	mote_material.set_shader_parameter("source_sign", source_sign)
	settle_time = 0.18 if not editing else 0.0

## The pane forms up out of the ground like ice: it grows from its lower edge
## to its full height. Presentation only; the mirror is already in place.
func rise() -> void:
	var half := panel_size.y * 0.5
	var grow := func(weight: float) -> void:
		var height := maxf(weight, 0.02)
		body.scale = Vector3(1, height, 1)
		body.position = Vector3(0, -half * (1.0 - height), 0)
	grow.call(0.0)
	Motion.blend(self, grow, "reveal").tween_callback(func() -> void:
		body.scale = Vector3.ONE
		body.position = Vector3.ZERO)

## The pane sinks back into the ground, from its upper edge down. The glass
## stays in view until it is down.
func sink() -> void:
	var half := panel_size.y * 0.5
	_sinking = true
	sheet.visible = true
	var shrink := func(weight: float) -> void:
		var height := maxf(1.0 - weight, 0.02)
		body.scale = Vector3(1, height, 1)
		body.position = Vector3(0, -half * (1.0 - height), 0)
	shrink.call(0.0)
	Motion.blend(self, shrink, "reveal").tween_callback(func() -> void:
		_sinking = false
		sheet.visible = bool(state.get("enabled", false))
		body.scale = Vector3.ONE
		body.position = Vector3.ZERO)

func set_hover(value: bool) -> void:
	if value == hovered:
		return
	hovered = value
	frame.set_glow(value)
	if has_geometry:
		# A held pane is the mirror itself: its frame is the metal, and glows.
		frame.material_override = frame.ghost if editing and not hovered else frame.metal
		edges.visible = editing or lowered or (hovered and sheet.visible)

## `margin` widens the panel, in world units, for a forgiving grab.
func contains_visible_point(point: Vector3, selected: Dictionary, margin := 0.0) -> bool:
	var pivot: Vector3 = selected["pivot"]
	var local := Rules.frame(selected).inverse() * (point - pivot)
	var width := clampf(float(selected.get("width", 3.0)), 1.0, 6.0)
	var height := clampf(float(selected.get("height", 3.0)), 1.0, 6.0)
	return absf(local.x) <= width * 0.5 + margin and absf(local.y) <= height * 0.5 + margin

func animate_to(next_state: Dictionary, bounds: AABB) -> void:
	var previous := global_basis
	set_state(next_state, bounds, true)
	var target := global_basis
	global_basis = previous
	transitioning = true
	rotation_motion = Motion.blend(self, func(weight: float) -> void:
		global_basis = previous.slerp(target, weight)
		pose_changed.emit(), "swing")
	rotation_motion.tween_callback(func() -> void:
		global_basis = target
		transitioning = false
		transition_finished.emit())

func cancel_transition() -> void:
	if rotation_motion and rotation_motion.is_valid():
		rotation_motion.kill()
	transitioning = false
	# Force the next state refresh to restore its exact pose.
	state = {}

func get_corners() -> PackedVector3Array:
	var result := PackedVector3Array()
	if not has_geometry:
		return result
	for point: Vector2 in [Vector2(-1,-1), Vector2(1,-1), Vector2(1,1), Vector2(-1,1)]:
		result.append(to_global(Vector3(point.x * panel_size.x, point.y * panel_size.y, 0) * 0.5))
	return result

func is_transitioning() -> bool:
	return transitioning

func _draw_edges(width: float, height: float) -> void:
	var points := PackedVector3Array()
	var corners_2d := [Vector2(-width, -height), Vector2(width, -height), Vector2(width, height), Vector2(-width, height)]
	for side: int in 4:
		var start: Vector2 = corners_2d[side] * 0.5
		var finish: Vector2 = corners_2d[(side + 1) % 4] * 0.5
		var dashed := editing or lowered
		var steps := maxi(1, ceili(start.distance_to(finish) / 0.16)) if dashed else 1
		for step: int in range(0, steps, 2 if dashed else 1):
			points.append(Vector3(start.x, start.y, 0.01).lerp(Vector3(finish.x, finish.y, 0.01), float(step) / steps))
			points.append(Vector3(start.x, start.y, 0.01).lerp(Vector3(finish.x, finish.y, 0.01), float(step + 1) / steps))
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for point: Vector3 in points:
		mesh.surface_add_vertex(point)
	mesh.surface_end()
	edges.mesh = mesh

func _draw_ribbons(width: float, height: float) -> void:
	const RIBBON_LENGTH := 0.25
	var corners_2d := [Vector2(-width, -height), Vector2(width, -height), Vector2(width, height), Vector2(-width, height)]
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: int in 4:
		var start: Vector2 = corners_2d[side] * 0.5
		var finish: Vector2 = corners_2d[(side + 1) % 4] * 0.5
		var plane_start := Vector3(start.x, start.y, 0.0)
		var plane_finish := Vector3(finish.x, finish.y, 0.0)
		var far_start := plane_start + Vector3.BACK * RIBBON_LENGTH
		var far_finish := plane_finish + Vector3.BACK * RIBBON_LENGTH
		mesh.surface_set_uv(Vector2(0.0, 0.0))
		mesh.surface_add_vertex(plane_start)
		mesh.surface_set_uv(Vector2(0.0, 1.0))
		mesh.surface_add_vertex(plane_finish)
		mesh.surface_set_uv(Vector2(1.0, 1.0))
		mesh.surface_add_vertex(far_finish)
		mesh.surface_set_uv(Vector2(0.0, 0.0))
		mesh.surface_add_vertex(plane_start)
		mesh.surface_set_uv(Vector2(1.0, 1.0))
		mesh.surface_add_vertex(far_finish)
		mesh.surface_set_uv(Vector2(1.0, 0.0))
		mesh.surface_add_vertex(far_start)
	mesh.surface_end()
	ribbons.mesh = mesh

func _draw_guides(width: float, height: float) -> void:
	const GUIDE_LENGTH := 6.0
	const GUIDE_WIDTH := 0.025
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for corner: Vector2 in [Vector2(-width, -height), Vector2(width, -height), Vector2(width, height), Vector2(-width, height)]:
		var centre := Vector3(corner.x, corner.y, 0.0) * 0.5
		for vertex: Vector2 in [Vector2(-1,0), Vector2(1,0), Vector2(1,1), Vector2(-1,0), Vector2(1,1), Vector2(-1,1)]:
			mesh.surface_set_uv(Vector2(vertex.x * 0.5 + 0.5, vertex.y))
			mesh.surface_add_vertex(centre + Vector3(vertex.x * GUIDE_WIDTH * 0.5, 0.0, vertex.y * GUIDE_LENGTH))
	mesh.surface_end()
	guides.mesh = mesh
	guides.custom_aabb = AABB(Vector3(-width * 0.5 - GUIDE_WIDTH, -height * 0.5 - GUIDE_WIDTH, -GUIDE_LENGTH - GUIDE_WIDTH), Vector3(width + GUIDE_WIDTH * 2.0, height + GUIDE_WIDTH * 2.0, (GUIDE_LENGTH + GUIDE_WIDTH) * 2.0))

func _draw_motes(width: float, height: float) -> void:
	const MOTE_COUNT := 28
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in MOTE_COUNT:
		var side := index % 4
		var fraction := fmod(float(index) * 0.61803398875 + 0.13, 1.0)
		var size := 0.014 + fmod(float(index) * 0.173, 1.0) * 0.012
		var point := Vector2.ZERO
		if side < 2:
			point = Vector2((-0.5 if side == 0 else 0.5) * width, (fraction - 0.5) * height)
		else:
			point = Vector2((fraction - 0.5) * width, (-0.5 if side == 2 else 0.5) * height)
		var phase := fmod(float(index) * 0.371, 1.0)
		for vertex: Vector2 in [Vector2(-1,-1), Vector2(1,-1), Vector2(1,1), Vector2(-1,-1), Vector2(1,1), Vector2(-1,1)]:
			mesh.surface_set_color(Color(phase, size / 0.03, 0.0, 1.0))
			mesh.surface_set_uv(vertex * 0.5 + Vector2(0.5, 0.5))
			mesh.surface_add_vertex(Vector3(point.x + vertex.x * size, point.y + vertex.y * size, 0.006))
	mesh.surface_end()
	motes.mesh = mesh

func _process(delta: float) -> void:
	elapsed += delta
	var camera := get_viewport().get_camera_3d()
	if camera and not camera.is_position_behind(global_position):
		# The world size of one point at the mirror: through a lens it changes
		# with the distance.
		var point_scale := camera.unproject_position(global_position + camera.global_basis.x).distance_to(camera.unproject_position(global_position))
		mote_material.set_shader_parameter("pixel_world_size", 1.1 / maxf(point_scale, 0.001))
	settle_time = maxf(0.0, settle_time - delta)
	sheet_material.set_shader_parameter("sheet_time", elapsed)
	var pulse := 0.70 + sin(elapsed * 2.2) * 0.20 if editing else 1.0
	edge_material.albedo_color = Color(0.76, 0.95, 0.95, 0.3 if lowered else pulse)
	edge_material.emission_energy_multiplier = 0.4 if lowered else (1.35 if not editing else 0.75 + pulse * 0.45)
	sheet_material.set_shader_parameter("sheet_alpha", 0.07 if editing else 0.11 + settle_time * 0.12 + (0.08 if hovered else 0.0))
	ribbon_material.set_shader_parameter("ribbon_time", elapsed)
	ribbon_material.set_shader_parameter("ribbon_alpha", 0.85 if editing else 1.0)
	mote_material.set_shader_parameter("mote_time", elapsed)
	mote_material.set_shader_parameter("mote_alpha", 0.85 if editing else 1.0)
	_update_light()

## Gives the light the corners of the pane as drawn, and puts its plane level
## on the water below them.
func _update_light() -> void:
	# The light shows while the glass shows. `state` is not used here: it is
	# empty for a time after a transition stops.
	light.visible = has_geometry and water_level > -99.0 and sheet.visible
	# The light comes and goes with the pane, as the pane rises and sinks.
	light_material.set_shader_parameter("strength", (LIGHT_HELD if hovered else LIGHT_REST) * body.scale.y)
	if not light.visible:
		return
	var corners := PackedVector3Array()
	for point: Vector2 in [Vector2(-1,-1), Vector2(1,-1), Vector2(1,1), Vector2(-1,1)]:
		corners.append(body.to_global(Vector3(point.x * panel_size.x, point.y * panel_size.y, 0) * 0.5))
	var low := Vector2(corners[0].x, corners[0].z)
	var high := low
	for corner: Vector3 in corners:
		low = low.min(Vector2(corner.x, corner.z))
		high = high.max(Vector2(corner.x, corner.z))
	low -= Vector2.ONE * LIGHT_MARGIN
	high += Vector2.ONE * LIGHT_MARGIN
	light.global_transform = Transform3D(Basis.from_scale(Vector3(high.x - low.x, 1.0, high.y - low.y)), Vector3((low.x + high.x) * 0.5, water_level + LIGHT_LIFT, (low.y + high.y) * 0.5))
	light_material.set_shader_parameter("corners", corners)
