class_name CharacterVisual
extends Node3D
## Her: which motion she is in. Presentation only.
##
## The model (`assets/character/her.glb`, built by `art_sources/her/`) has every
## motion by name. This script picks between them: Walk while she moves, at the
## speed she is moving; Idle while she stands; Fall while there is no ground; and
## the ones the game asks for with `play_action`. `HerMotion` makes one body of
## them. The player is advanced by hand from `update_motion`.

signal action_finished(name: String)

const Geometry := preload("res://core/world_geometry.gd")
const HerMotion := preload("res://world/her_motion.gd")
const HerScene := preload("res://assets/character/her.glb")
const Colour := preload("res://assets/character/her_colour.webp")
const Relief := preload("res://assets/character/her_normal.webp")
const BODY := "Her"
const IDLE := "Idle"
const WALK := "Walk"
const FALL := "Fall"
const LAND := "Land"
const WAKE := "Wake"
## One-shots that end in a pose she keeps, with the loop in which she breathes
## there, until another action or until she walks.
const HOLDS := {"Raise": "RaiseHold", "Lift": "LiftHold", "Reach": "ReachHold"}
## Motions of her left arm that start from where the arm is.
const ARM_MOTIONS: Array[String] = ["Raise", "Lower", "Give", "Reach"]
## The ground speed the Walk is authored for: `MirrorWalker.SPEED`. At this
## speed her planted foot moves with the ground, so it does not slide.
const WALK_SPEED := 1.1
## The slowest the Walk plays: her last frame before a route point can be
## shorter than a full step of her pace.
const WALK_SCALE_MIN := 0.2
## Below this the character is standing, not walking.
const MOVING_SPEED := 0.05
## Seconds in which half of the motion before is gone.
const TO_WALK := 0.08
const TO_STAND := 0.085
const TO_ACTION := 0.085
## Her arms take so much longer to come into the Walk or into Idle.
const LOOSE := 1.9
## Seconds in which half of a turn is done; and in which her will to turn gets half
## way, so that she neither starts nor ends a turn with a jerk.
const TURN := 0.062
const TURN_WILL := 0.038
## The Walk's two passing poses, as parts of its length: her feet are side by
## side, so these are its poses nearest to standing. The Walk starts on one,
## and she arrives on one, so no leg slides to or from a full stride.
const PASSING := 0.25
const PASSING_EVERY := 0.5
## Over this last distance of a route the Walk plays a little faster or
## slower, within these limits, so that she arrives on a passing pose. The
## limits are wide for a walk of less than one step; a longer walk uses a
## small part of them.
const ARRIVE_DISTANCE := 0.5
const ARRIVE_RATE_MIN := 0.35
const ARRIVE_RATE_MAX := 2.0
## `MirrorWalker` calls a point reached at this distance.
const ARRIVES_WITHIN := 0.025
## The game may stop her on the way. After this time she comes to a stand.
const HALT_SECONDS := 0.12
## Without ground for this long she falls; after so long a fall she lands.
const FALL_AFTER := 0.10
const LAND_AFTER := 0.26
## The part of Wake that she sleeps through, and when both feet stand.
const SLEEPS_UNTIL := 0.62
const AWAKE_AT := 1.05
const UP_AT := 2.42
## The longest step the animation is advanced by. A long frame gap is cut
## rather than paid back as one lurch.
const MAX_STEP := 0.1
## Her colours are relit for the stages without a set: matte, soft-wrapped
## shading, and a little of each colour given back as emission so it holds on the
## shadow side.
const TONE_LIFT := 0.07
## Her colours are taken down by this much, so that her cream hat and pale
## coat stand out from the snow she walks on.
const TONE_DEEPEN := 0.36
const TONE_ROUGHNESS := 0.9
const TONE_SPECULAR := 0.2
const TONE_RIM := 0.25
## The model measures this tall with its feet at the origin. The walker's
## capsule is the authority on size, so the model is scaled to match it.
const MODEL_HEIGHT := 0.8

var primary_mesh: MeshInstance3D
var player: AnimationPlayer
var motion: HerMotion
var turn_rate := 0.0
## How large she is drawn; her legs keep to it.
var size := 1.0
## The one-shot playing or holding, or "" while she idles or walks.
var action := ""
var holding := false
var frozen := false
## A figure no walker drives (her sister in the glass) runs its own clock.
var self_driven := false
var _turning := 0.0
var _heading := 0.0
## Steps in which nobody has turned her count down to 0; then a turn starts anew.
var _heads := 0
var _halted := 0.0
var _air := 0.0
var _air_before := 0.0
var _left_first := false
## Her mesh and material, tuned once for the game's light and shared by every
## figure of her.
static var _lit_meshes := {}
static var _tuned_material: StandardMaterial3D


func _ready() -> void:
	var her := HerScene.instantiate() as Node3D
	her.scale = Vector3.ONE * (Geometry.HEIGHT / MODEL_HEIGHT)
	add_child(her)
	primary_mesh = her.find_child(BODY, true, false) as MeshInstance3D
	_relight(her)
	for node: Node in her.find_children("*", "AnimationPlayer", true, false):
		player = node as AnimationPlayer
		break
	if player != null:
		# glTF carries no loop flag, so the cycles are closed here.
		for name: String in [IDLE, WALK, FALL] + HOLDS.values():
			if player.has_animation(name):
				player.get_animation(name).loop_mode = Animation.LOOP_LINEAR
		player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		player.animation_finished.connect(_on_animation_finished)
		for node: Node in her.find_children("*", "Skeleton3D", true, false):
			motion = HerMotion.new(node as Skeleton3D, player)
			break
	_stand()


func _process(delta: float) -> void:
	if self_driven:
		update_motion(delta, Vector3.ZERO, true, false)


## `remaining` is the ground distance left on her route, when she has one.
func update_motion(delta: float, movement: Vector3, is_grounded: bool, is_paused: bool, remaining := INF) -> void:
	var step := minf(maxf(delta, 0.0), MAX_STEP)
	if player == null or frozen and (is_paused or Vector2(movement.x, movement.z).length() <= MOVING_SPEED):
		return
	if is_paused:
		# The game holds her still while it edits or tells a story beat. An action
		# plays on; a walk waits a moment, then she stands.
		movement = Vector3.ZERO
		_halted += step
		if action == "" and player.current_animation == WALK and _halted < HALT_SECONDS:
			if motion != null:
				motion.halt()
			return
	else:
		_halted = 0.0
	var speed := Vector2(movement.x, movement.z).length()
	var moving := speed > MOVING_SPEED
	_turning = 0.0
	if moving:
		_turning = turn_to(atan2(movement.x, movement.z), step)
		# Walking ends any action or held pose.
		frozen = false
		action = ""
		holding = false
	elif _heads == 0:
		turn_rate *= exp(-step * 14.0)
	_heads = maxi(_heads - 1, 0)
	_air = 0.0 if is_grounded else _air + step
	if not is_grounded and _air > FALL_AFTER and action in ["", LAND]:
		action = ""
		if player.current_animation != FALL:
			_go(FALL, 0.0, 0.11)
	elif is_grounded and player.current_animation == FALL and _air_before > LAND_AFTER and not moving:
		play_action(LAND)
	elif action == "" and (is_grounded or player.current_animation != FALL):
		if moving and player.current_animation != WALK:
			# The foot on the side of the turn goes first.
			_left_first = _turning > 0.0 if absf(_turning) > 0.3 else not _left_first
			_go(WALK, (PASSING + (PASSING_EVERY if _left_first else 0.0)) * player.get_animation(WALK).length, TO_WALK, LOOSE)
			if motion != null:
				motion.first_foot = 1 if _left_first else 0
		elif not moving and player.current_animation != IDLE:
			_go(IDLE, 0.0, TO_STAND, LOOSE)
	_air_before = _air
	player.speed_scale = clampf(speed / size / WALK_SPEED, WALK_SCALE_MIN, 2.0) * _arrival_rate(remaining) if player.current_animation == WALK else 1.0
	player.advance(step)
	if motion != null:
		motion.stops_in = -1.0
		if moving and player.current_animation == WALK and remaining < 1.0:
			# The walker stops on the first tick that is this near to the end.
			var ticks := maxi(ceili((remaining - ARRIVES_WITHIN) / (speed * step)), 0)
			motion.stops_in = ticks * step
			motion.stops_at = Transform3D(Basis(Vector3.UP, atan2(movement.x, movement.z)) * motion.skeleton.global_basis.get_scale().x,
				global_position + movement * ticks * step)
	_finish(step, movement, is_grounded)


## Turns her towards `yaw`, softly from the start to the end, and returns the
## angle that is left.
func turn_to(yaw: float, delta: float, half_life := TURN) -> float:
	if _heads == 0 and absf(turn_rate) < 0.5:
		_heading = rotation.y
	_heads = 2
	_heading += angle_difference(_heading, yaw) * (1.0 - exp(-HerMotion.LN2 * delta / TURN_WILL))
	var off := angle_difference(_heading, rotation.y)
	var y := 2.0 * HerMotion.LN2 / half_life
	var j := turn_rate + off * y
	var fade := exp(-y * delta)
	rotation.y = _heading + (off + j * delta) * fade
	turn_rate = (turn_rate - j * y * delta) * fade
	return angle_difference(rotation.y, yaw)


func _finish(step: float, movement: Vector3, is_grounded: bool) -> void:
	if motion == null:
		return
	var name := String(player.current_animation)
	var at := player.current_animation_position
	motion.asleep = 0.0
	if name == WAKE:
		# Her eyes open once, close again, and then stay open.
		motion.asleep = 1.0 - smoothstep(SLEEPS_UNTIL, SLEEPS_UNTIL + 0.12, at) * (0.55 + 0.45 * smoothstep(AWAKE_AT - 0.08, AWAKE_AT + 0.05, at)) \
			+ 0.45 * smoothstep(0.80, 0.86, at) * (1.0 - smoothstep(0.92, 1.02, at))
		motion.asleep = clampf(motion.asleep, 0.0, 1.0)
	var stands := is_grounded and not name in [WALK, FALL] and (name != WAKE or at > UP_AT)
	motion.finish(name, at, step, stands, movement, _turning)


## Starts a motion. She goes into it from the pose and the speed she has.
func _go(name: String, at: float, half_life: float, loose := 1.0) -> void:
	player.speed_scale = 1.0
	player.play(name, 0.0)
	player.seek(at, true)
	if motion != null:
		# What she does now stays on her until her next step.
		motion.put()
		motion.join(half_life, loose)


## How much faster or slower the Walk plays so that she arrives on a passing
## pose. The correction is spread over the distance left.
func _arrival_rate(remaining: float) -> float:
	if remaining <= 0.001 or remaining > ARRIVE_DISTANCE or player.current_animation != WALK:
		return 1.0
	var length := player.current_animation_length
	var cycles := remaining / (WALK_SPEED * length)
	var arrival := player.current_animation_position / length + cycles
	var miss := PASSING - fposmod(arrival, PASSING_EVERY)
	return clampf(1.0 + miss / cycles, ARRIVE_RATE_MIN, ARRIVE_RATE_MAX)


func reset_motion() -> void:
	turn_rate = 0.0
	action = ""
	holding = false
	frozen = false
	_air = 0.0
	_stand()


## Plays an action: Wake, Lift, Raise, Give, Reach, Lower or Wave. The ones in
## `HOLDS` end in a pose she keeps; the others return to Idle (or Walk).
## `action_finished` is emitted when the animation reaches its end.
func play_action(name: String) -> void:
	if player == null or not player.has_animation(name):
		push_warning("CharacterVisual: no animation %s" % name)
		return
	frozen = false
	holding = false
	action = name
	_go(name, motion.entry(name) if motion != null and name in ARM_MOTIONS else 0.0, TO_ACTION)


## Freeze on one frame of an animation, for example lying before Wake. She
## stays there until `play_action`, `reset_motion`, or she walks.
func hold_pose(name: String, at := 0.0) -> void:
	if player == null or not player.has_animation(name):
		push_warning("CharacterVisual: no animation %s" % name)
		return
	action = name
	holding = true
	frozen = true
	_show_at(name, at)


func _relight(root: Node) -> void:
	# Headless runs (the tests) have no lighting to tune for, and the dummy
	# renderer rejects these materials with an error per surface.
	if DisplayServer.get_name() == "headless":
		return
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		# The tuned material lives on a shared copy of the mesh, not as a
		# per-instance surface override, so a `material_override` (the fall
		# ghost, her sister in the glass) sits on top cleanly; overrides of
		# both kinds on one instance make the renderer error when it is freed.
		if not _lit_meshes.has(mesh.mesh):
			var lit := mesh.mesh.duplicate() as Mesh
			for surface: int in lit.get_surface_count():
				lit.surface_set_material(surface, _tuned())
			_lit_meshes[mesh.mesh] = lit
		mesh.mesh = _lit_meshes[mesh.mesh]


static func _tuned() -> StandardMaterial3D:
	if _tuned_material != null:
		return _tuned_material
	var material := StandardMaterial3D.new()
	material.resource_name = BODY
	material.albedo_color = Color.WHITE.darkened(TONE_DEEPEN)
	material.albedo_texture = Colour
	material.normal_enabled = true
	material.normal_texture = Relief
	material.metallic = 0.0
	material.metallic_specular = TONE_SPECULAR
	material.roughness = TONE_ROUGHNESS
	material.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	material.emission_enabled = true
	material.emission = Color.WHITE
	material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	material.emission_texture = Colour
	material.emission_energy_multiplier = TONE_LIFT
	material.rim_enabled = true
	material.rim = TONE_RIM
	material.rim_tint = 0.6
	_tuned_material = material
	return material


func _stand() -> void:
	if player != null and player.has_animation(IDLE):
		_show_at(IDLE, 0.0)


## Shows one frame of a motion at once, with nothing left of the one before.
func _show_at(name: String, at: float) -> void:
	player.speed_scale = 1.0
	player.play(name, 0.0)
	player.seek(at, true)
	if motion != null:
		motion.forget()
		_finish(1.0 / 60.0, Vector3.ZERO, true)


func _on_animation_finished(anim_name: StringName) -> void:
	var name := String(anim_name)
	if name != action:
		return
	if HOLDS.has(name):
		holding = true
		_go(HOLDS[name], 0.0, 0.12)
	else:
		action = ""
		holding = false
		_go(IDLE, 0.0, 0.12)
	action_finished.emit(name)
