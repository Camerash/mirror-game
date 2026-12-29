extends SceneTree

const Game := preload("res://game.gd")
const Display := preload("res://core/display_geometry.gd")
const Queries := preload("res://core/solid_queries.gd")
const Geometry := preload("res://core/world_geometry.gd")
const Frame := preload("res://world/mirror_frame.gd")
const WorldView := preload("res://world/world_view.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _find_solid(solids: Array[Dictionary], kind: String, id: String) -> Dictionary:
	for solid: Dictionary in solids:
		if solid.get("kind") == kind and solid.get("id") == id:
			return solid
	return {}

func _garden(game: Node) -> GardenBackdrop:
	for child: Node in game.props.get_children():
		if child is GardenBackdrop:
			return child
	return null

func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(message)

## The largest change of a joint's turning speed from one frame to the next, in
## degrees, while she stands, lifts the mirror, gives it away, walks and stops.
func _worst_jump(character: CharacterVisual) -> float:
	character.reset_motion()
	var skeleton: Skeleton3D = character.motion.skeleton
	var worst := 0.0
	var turns := {}
	var speeds := {}
	for tick: int in 260:
		if tick in [30, 110]:
			character.play_action("Raise" if tick == 30 else "Give")
			# A picture may be drawn before her next step.
			for name: String in turns:
				var now := skeleton.get_bone_global_pose(skeleton.find_bone(name)).basis.get_rotation_quaternion()
				worst = maxf(worst, rad_to_deg(now.angle_to(turns[name])))
		character.update_motion(1.0 / 60.0, Vector3(0, 0, 1.1) if tick in range(200, 235) else Vector3.ZERO, true, false)
		for name: String in ["Chest", "Head", "UpperArm.L", "LowerArm.L", "LowerArm.R", "Hand.L"]:
			var turn := skeleton.get_bone_global_pose(skeleton.find_bone(name)).basis.get_rotation_quaternion()
			var speed := HerMotion._way(turn * (turns[name] as Quaternion).inverse()) if turns.has(name) else Vector3.ZERO
			if tick > 2:
				worst = maxf(worst, rad_to_deg((speed - speeds[name]).length()))
			turns[name] = turn
			speeds[name] = speed
	character.reset_motion()
	return worst

## How far her left elbow stands out to her side, from the line between her
## shoulder and her wrist, while her hand comes down past her waist, and how far
## her hand swings forward again before the motion ends, in millimetres.
func _arm_down(character: CharacterVisual, action: String) -> Vector2:
	character.reset_motion()
	var skeleton: Skeleton3D = character.motion.skeleton
	var most := 0.0
	var back := INF
	var swing := 0.0
	for tick: int in 210:
		if tick in [5, 80]:
			character.play_action("Raise" if tick == 5 else action)
		character.update_motion(1.0 / 60.0, Vector3.ZERO, true, false)
		var joints: Array = ["UpperArm.L", "LowerArm.L", "Hand.L"].map(func(name: String) -> Vector3: return skeleton.get_bone_global_pose(skeleton.find_bone(name)).origin)
		if tick > 80 and joints[2].y < 0.30:
			most = maxf(most, joints[1].x - Geometry3D.get_closest_point_to_segment_uncapped(joints[1], joints[0], joints[2]).x)
			if character.player.current_animation == action:
				back = minf(back, joints[2].z)
				swing = maxf(swing, joints[2].z - back)
	character.reset_motion()
	return Vector2(most, swing) * 1000.0

func _run() -> void:
	var game := Game.new()
	root.add_child(game)
	await process_frame
	var collider: CapsuleShape3D = game.walker.get_child(0).shape
	check(is_equal_approx(collider.radius, Queries.RADIUS) and is_equal_approx(collider.height, Queries.HEIGHT), "Art does not change character collision")
	var character = game.walker.character_visual
	# She is the skinned girl: her walk and her story actions are keyed in
	# the asset, so the checks ask the asset.
	var box := AABB()
	var measured := false
	for node: Node in character.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var local: AABB = character.global_transform.affine_inverse() * mesh.global_transform * mesh.mesh.get_aabb()
		box = local if not measured else box.merge(local)
		measured = true
	check(measured and absf(box.size.y - Queries.HEIGHT) < 0.02, "She is scaled to the walker's capsule")
	for action: String in ["Idle", "Walk", "Wake", "Lift", "Raise", "Give", "Reach", "Lower", "Wave", "Fall", "Land"]:
		check(character.player != null and character.player.has_animation(action), "She carries the %s animation" % action)
	check(character.primary_mesh != null, "Her body is found as the primary mesh")
	for tick: int in 12:
		character.update_motion(0.016, Vector3(1, 0, 0), true, false)
	check(character.player.current_animation == "Walk", "Moving plays the walk")
	var walked: float = character.player.current_animation_position
	character.update_motion(1.0, Vector3.ZERO, true, true)
	check(is_equal_approx(character.player.current_animation_position, walked), "A short stop holds her in her step")
	for tick: int in 4:
		character.update_motion(0.05, Vector3.ZERO, true, true)
	check(character.player.current_animation == "Idle", "When the game holds her longer, she stands")
	character.reset_motion()
	for tick: int in 30:
		character.update_motion(0.016, Vector3.ZERO, true, false)
	check(character.player.current_animation == "Idle", "Standing plays the idle")
	check(_worst_jump(character) < 3.0, "No motion that joins another moves her for a single frame (%.1f degrees)" % _worst_jump(character))
	for action: String in ["Give", "Lower"]:
		var down := _arm_down(character, action)
		check(down.x < 20.0, "Her elbow does not stand out when her arm comes down in %s (%.0f mm)" % [action, down.x])
		check(down.y < 4.0, "Her hand does not swing back when she lowers it in %s (%.1f mm)" % [action, down.y])
	var bounds := AABB(Vector3(-0.5,-0.5,-0.5), Vector3.ONE)
	var faces := Display.clip(Display.box_faces(bounds), Plane(Vector3(1,1,0).normalized(), 0.1))
	var solid := {"source_bounds": bounds, "material_to_world":Transform3D.IDENTITY}
	check(faces.any(func(face: PackedVector3Array) -> bool: return game.world._is_cut_face(face, solid)), "Angled cap is identified for opaque cross-section shading")
	check(not Display.box_faces(bounds).any(func(face: PackedVector3Array) -> bool: return game.world._is_cut_face(face, solid)), "Outer faces are not taken for cut faces")
	# A corner cut off on a slant: the centre of its bounds lies on the cut.
	# The drawing must keep the corner and drop the rest of the stone.
	var corner := Display.clip(Display.box_faces(bounds), Plane(Vector3(1, 1, 0).normalized(), -0.4))
	var corner_bounds := AABB(corner[0][0], Vector3.ZERO)
	for face: PackedVector3Array in corner:
		for point: Vector3 in face:
			corner_bounds = corner_bounds.expand(point)
	var corner_solid := {"faces": corner, "bounds": corner_bounds, "source_bounds": bounds, "material_to_world": Transform3D.IDENTITY}
	var kept := func(point: Vector3) -> bool:
		for cut: Vector4 in game.world._cuts(corner_solid):
			if cut != Vector4() and Vector3(cut.x, cut.y, cut.z).dot(point) > cut.w:
				return false
		return true
	check(kept.call(Vector3(-0.45, -0.45, 0.2)) and not kept.call(Vector3(0.3, 0.3, 0.0)) and not kept.call(Vector3(-0.2, -0.2, 0.0)),
		"A stone cut on a slant draws the part the mirror keeps, not the rest")
	var clip_view := WorldView.new()
	root.add_child(clip_view)
	clip_view.position = Vector3(5, 0, 0)
	var clip_bounds := AABB(Vector3(-0.5, -0.5, -0.5), Vector3.ONE)
	var clip_mapping := Transform3D(Basis.IDENTITY, Vector3.ZERO)
	var clip_solid := {"kind": "original", "id": "clip_test", "bounds": clip_bounds, "source_bounds": clip_bounds, "material_to_world": clip_mapping}
	clip_view.draw_world([clip_solid])
	var clip_material: ShaderMaterial = (clip_view.visual_slots.values()[0] as Dictionary)["material"]
	var expected_mapping: Transform3D = (clip_view.transform * clip_mapping).affine_inverse()
	check(Transform3D(clip_material.get_shader_parameter("world_to_material") as Projection).is_equal_approx(expected_mapping),
		"A moved MirrorWorldView maps world_to_material through its own transform")
	check((clip_material.get_shader_parameter("clip_plane") as Vector4).is_equal_approx(Vector4.ZERO), "Default clip is zero")
	clip_view.set_clip(Plane(Vector3(1, 0, 0), 2.0))
	check((clip_material.get_shader_parameter("clip_plane") as Vector4).is_equal_approx(Vector4(1, 0, 0, 2.0)), "set_clip reaches the slot material")
	clip_view.reveal_along(Vector3.UP, -1.0, 1.0, false, Plane(Vector3.RIGHT, 0.0))
	clip_view.draw_world([])
	var leaving := clip_view.ghost_root.get_child(0) as MeshInstance3D if clip_view.ghost_root.get_child_count() > 0 else null
	check(leaving != null and Transform3D((leaving.material_override as ShaderMaterial).get_shader_parameter("world_to_material") as Projection).is_equal_approx(expected_mapping),
		"A fragment that leaves with the pane keeps the mapping to its source")
	check(is_zero_approx(float((clip_view.shadow_root.material_override as ShaderMaterial).get_shader_parameter("shown"))),
		"The drop shadows start hidden when the pane changes the place")
	clip_view.queue_free()
	var frame := Frame.new()
	root.add_child(frame)
	frame.update_frame(Vector2.ONE, false, true)
	var depth := frame.mesh.get_aabb().size.z
	frame.update_frame(Vector2(6, 4), false, true)
	check(is_equal_approx(frame.mesh.get_aabb().size.z, depth), "Mirror frame thickness stays fixed during resize")
	check(frame.get_child_count() == 0, "Frame adds no collision nodes")
	game.preview_view.show_result({"status":"failure", "path":PackedVector3Array([Vector3.ZERO, Vector3.DOWN]), "seconds":1.0}, game.world)
	check(game.preview_view._mesh_children(game.preview_view.ghost).any(func(part: MeshInstance3D) -> bool: return part.name == "Her"), "Fall ghost uses the character silhouette")
	for index: int in Game.LEVEL_PATHS.size():
		var path: String = Game.LEVEL_PATHS[index]
		check(game.load_level(index), "Level loads: %s" % path)
		check(game.walker.character_visual != null, "She shows on every stage: %s" % path)
		var garden := _garden(game)
		check((garden != null) != (game.level.has("story") or game.level.has("set")), "The garden stands round every place but the story's and a modelled set: %s" % path)
		if garden != null:
			# The swing is the nearest thing: it hangs 1.8 units over the water.
			var low: Array = game.level["limits"]["min"]
			var high: Array = game.level["limits"]["max"]
			var pond := AABB(Vector3(low[0], -100.0, low[2]), Vector3(float(high[0]) - float(low[0]), 200.0, float(high[2]) - float(low[2])))
			pond = pond.merge(Geometry.total_bounds(game.world.drawn_solids)).grow(GardenBackdrop.CLEAR - 2.5)
			check(not garden._sides.any(func(side: MeshInstance3D) -> bool: return pond.intersects(side.global_transform * side.mesh.get_aabb())),
				"Open water lies between the place and the garden: %s" % path)
	game.load_level(Game.LEVEL_PATHS.find("res://levels/12_block_gallery.json"))
	var whole_original := _find_solid(game.solids, "original", "whole")
	check(whole_original.has("bounds") and (whole_original["bounds"] as AABB).size.is_equal_approx((whole_original["source_bounds"] as AABB).size),
		"Block gallery: an original block keeps its full source size")
	var cut_original := _find_solid(game.solids, "original", "straddle")
	check(cut_original.has("bounds") and not (cut_original["bounds"] as AABB).size.is_equal_approx((cut_original["source_bounds"] as AABB).size),
		"Block gallery: the mirror plane cuts an original down from its source size")
	var whole_reflected := _find_solid(game.solids, "reflected", "copy")
	check(whole_reflected.has("bounds") and (whole_reflected["bounds"] as AABB).size.is_equal_approx((whole_reflected["source_bounds"] as AABB).size),
		"Block gallery: a reflected block appears whole, at its full source size")
	var cut_reflected := _find_solid(game.solids, "reflected", "edge")
	check(cut_reflected.has("bounds") and not (cut_reflected["bounds"] as AABB).size.is_equal_approx((cut_reflected["source_bounds"] as AABB).size),
		"Block gallery: a reflected block is cut smaller than its source size at the aperture edge")
	var absolute_solid := _find_solid(game.solids, "absolute", "goal")
	check(absolute_solid.has("bounds"), "Block gallery: the jade goal platform is present")
	# In a tall frame the place sits toward the middle of the frame, and
	# stays inside the play area.
	root.size = Vector2i(390, 844)
	for tick: int in 4:
		await process_frame
	game.camera.refresh()
	var area: Rect2 = game.camera.play_rect
	var lowest := -INF
	var highest := INF
	for point: Vector3 in game.camera._shown(game.camera.bounds, game.camera.points):
		var seen: Vector2 = game.camera.unproject_position(point)
		lowest = maxf(lowest, seen.y)
		highest = minf(highest, seen.y)
	var middle := (lowest + highest) * 0.5
	check(lowest <= area.end.y + 0.5 and middle >= area.get_center().y - 0.5 and middle <= 422.5,
		"In a tall frame the place sits between the middle of the play area and the middle of the frame, and inside the area")
	# The first view looks from +x and +z: the house (-z) and the gate wall
	# (-x) stand behind the place, and the other two sides would cover it.
	var garden := _garden(game)
	var shown := garden._sides.map(func(side: MeshInstance3D) -> bool: return side.visible)
	check(shown == [true, true, false, false] and is_equal_approx(game.ice.lamp.w, 1.0), "Only the sides of the garden behind the place show, and the window lights the water")
	game.camera.yaw += PI
	game.camera.refresh()
	shown = garden._sides.map(func(side: MeshInstance3D) -> bool: return side.visible)
	check(shown == [false, false, true, true] and is_zero_approx(game.ice.lamp.w), "The garden follows the view, and a hidden window gives no light")
	game.camera.yaw -= PI
	game.camera.refresh()
	frame.queue_free()
	game.queue_free()
	await process_frame
	print("Gameplay art: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
