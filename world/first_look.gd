class_name FirstLook
extends Node3D
## The first time that a thing is drawn, the graphics chip has to make its
## shader ready, and the picture stands still for a moment. So each thing that
## comes later (the mirror, its light, her reflection) is drawn here for a few
## frames while a place opens, much smaller than a pixel.

const FRAMES := 3
const SIZE := 0.0003

var _left := FRAMES

## Draws every mesh under `sources`, as it is and mirrored, before `camera`.
static func meet(parent: Node3D, sources: Array, camera: Camera3D) -> FirstLook:
	var look := FirstLook.new()
	parent.add_child(look)
	look.global_transform = Transform3D(Basis.IDENTITY, camera.global_position - camera.global_basis.z * (camera.near + 1.0))
	for source: Node in sources:
		var parts := source.find_children("*", "MeshInstance3D", true, false)
		if source is MeshInstance3D:
			parts.append(source)
		if source is CPUParticles3D:
			var few := source.duplicate() as CPUParticles3D
			few.scale = Vector3.ONE * SIZE
			few.emission_box_extents *= SIZE
			few.initial_velocity_min *= SIZE
			few.initial_velocity_max *= SIZE
			few.gravity *= SIZE
			look.add_child(few)
			few.emitting = true
		for part: MeshInstance3D in parts:
			if part.mesh == null or part.mesh.get_surface_count() == 0:
				continue
			var worn: Array[Material] = []
			for index: int in part.get_surface_override_material_count():
				worn.append(part.get_surface_override_material(index))
			var later := worn.map(func(cloth: Material) -> Material: return cloth.get_meta("later", cloth) if cloth != null else null)
			for way: Array in [[1.0, worn], [-1.0, worn], [-1.0, later]] if later != worn else [[1.0, worn], [-1.0, worn]]:
				var side: float = way[0]
				var twin := MeshInstance3D.new()
				twin.mesh = part.mesh
				twin.layers = part.layers
				twin.cast_shadow = part.cast_shadow
				twin.material_override = part.material_override
				for index: int in worn.size():
					twin.set_surface_override_material(index, way[1][index])
				twin.scale = Vector3(side, 1.0, 1.0) * SIZE
				look.add_child(twin)
				# What moves with bones is drawn in its own way.
				if part.skin != null and part.has_node(part.skeleton):
					twin.skin = part.skin
					twin.skeleton = twin.get_path_to(part.get_node(part.skeleton))
	return look

func _process(_delta: float) -> void:
	_left -= 1
	if _left < 0:
		queue_free()
