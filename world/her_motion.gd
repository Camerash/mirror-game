class_name HerMotion
extends RefCounted
## Makes one body out of her many motions (`art_sources/her/motion.py`).
##
## `CharacterVisual` says which motion plays. Every frame this takes the pose of
## that motion and finishes it:
## - A new motion never cuts and never cross-fades. She keeps the pose, the speed
##   and the push that she has, and what is left dies away inside the new motion.
## - Her last step ends where she will stand, just after she stops.
## - While she stands, each foot stays where it is on the ground until she has
##   turned or moved away from it. Then it takes a step.
## - Her back leans with a start, a stop and a turn, and her head turns first.
## - Her hair, the pompom, the hood and the hem of her coat hang on springs.
## - She blinks. Her eyes go to a thing before her head does, and her eyebrows
##   and the corners of her mouth say how it is.

## A foot has come down: 0 left, 1 right, its place and the way it points.
signal stepped(side: int, at: Vector3, way: Vector3)

const LN2 := 0.69314718
## Her left hand goes up to what she moves from afar: whether it does, where that is, and how far
## it is turned. Her eyes go first, then her shoulder, her forearm, and last her hand, and all of
## her follows a little. While she holds it nothing of her is ever quite still.
var reaches := false
var reach_at := Vector3.ZERO
var reach_turn := 0.0
## How far up her arm goes, from 0 to 1, and how much of a turn her body still has before it.
var reach_much := 1.0
var reach_turns := 0.0
## How much one sees her from behind, from 0 to 1. Then her arm goes out more to her side, or her
## own body would hide it. Else she reaches straight to the thing.
var reach_aside := 1.0
var _aside := 1.0
## How far up her upper arm (x), her forearm (y) and her hand (z) are, from 0 to 1.
var _up := Vector3.ZERO
var _up_speed := Vector3.ZERO
var _will := 0.0
var _reach_way := Vector3.ZERO
var _reach_speed := Vector3.ZERO
var _reach_was := Vector3.INF
## How fast what she moves goes, as she sees it.
var _pull := Vector3.ZERO
var _pull_speed := Vector3.ZERO
## How far the thing has come since she took it. It is slowly forgotten.
var _stroke := Vector3.ZERO
var _roll := 0.0
var _push_out := 0.0
## What is left of a motion is (1 + yt + y²t²/2) e^-yt; half of it after 1 / y
## times this.
const HALF := 2.6740603
## Bones that hang: length, swings in a second, damping, air, furthest angle.
const HANGS := {
	"Hair.B": [0.11, 2.4, 0.30, 1.2, 14.0], "Hair.L": [0.11, 2.6, 0.30, 1.2, 11.0], "Hair.R": [0.11, 2.6, 0.30, 1.2, 11.0],
	"Pompom": [0.062, 3.4, 0.16, 0.6, 26.0], "Hood": [0.08, 3.0, 0.40, 0.4, 6.0],
	"Hem.FL": [0.13, 2.1, 0.34, 1.5, 13.0], "Hem.FR": [0.13, 2.1, 0.34, 1.5, 13.0],
	"Hem.BL": [0.13, 1.9, 0.34, 1.5, 16.0], "Hem.BR": [0.13, 1.9, 0.34, 1.5, 16.0],
}
const LEGS := [["UpperLeg.L", "LowerLeg.L", "Foot.L"], ["UpperLeg.R", "LowerLeg.R", "Foot.R"]]
const ARM := ["UpperArm.L", "LowerArm.L", "Hand.L"]
## A foot takes a step when it is this far from its place; a turn of one radian
## counts as so much distance.
const STEP_FROM := 0.026
const STEP_TURN := 0.11
const STEP_SECONDS := 0.23
const LAND_SECONDS := 0.09
## Her last step begins this long before she stops, and ends so long after.
const CLOSE_SECONDS := 0.16
const CLOSE_AFTER := 0.09
## In her first step the foot under her stays on its place this long.
const FIRST_SECONDS := 0.16
## Degrees that her back leans for each unit of speed that she gains or loses.
const LEAN := 5.0
## Her pace changes at once (`MirrorWalker.SPEED`); her body over her feet
## follows, half of it in this time. It is never more than two centimetres off.
const FOLLOWS := 0.05
## Where she is about to stop is known, so there her body slows down evenly: from
## this long before her place stops until as long after it.
const SLOWS := 0.13
const BLINK_SECONDS := 0.32
## What a motion does to her face: her eyebrows go up, her mouth smiles.
const FACES := {
	"Raise": [0.55, 0.15], "RaiseHold": [0.55, 0.20], "Lift": [0.50, 0.10], "LiftHold": [0.45, 0.20],
	"Give": [0.90, 0.35], "Reach": [0.35, 1.0], "ReachHold": [0.25, 1.0], "Wave": [0.40, 1.0], "Fall": [1.0, -0.4],
}
## How far her eyes go to a side and up, and how much further back her face is
## for each unit to the side there.
const GAZE := Vector2(0.0036, 0.0026)
const EYE_SLOPE := 0.46
## Half of an eye, across and up.
const EYE_SIZE := Vector2(0.00687, 0.01052)
## How far an eye stands out of her face.
const EYE_OUT := 0.0030

var skeleton: Skeleton3D
## Where she looks, as a point in the world, and how much she does.
var look_at := Vector3.ZERO
var look_much := 0.0
## What draws her where the shader has eyelids
## (`two_lights_figure.gdshaderinc`). Elsewhere an eye that shuts gets flat.
var lids: Array[GeometryInstance3D] = []
## The foot that is under her when she starts to walk: 0 left, 1 right, -1 none.
var first_foot := -1
## Seconds until she stops, or -1; and where she will stand then.
var stops_in := -1.0
var stops_at := Transform3D()
## 1 while she sleeps.
var asleep := 0.0
## How glad she is of what is before her, whatever she does.
var glad := 0.0

var _clips := {}
var _count := 0
var _id := {}
var _parent := PackedInt32Array()
var _rest_at := PackedVector3Array()
var _rest_turn: Array[Quaternion] = []
var _rest_whole: Array[Quaternion] = []
## Her pose without what leans, looks and hangs: this is what motions join.
var _turn: Array[Quaternion] = []
var _was: Array[Quaternion] = []
var _speed := PackedVector3Array()
var _push := PackedVector3Array()
var _hips := Vector3.ZERO
var _hips_speed := Vector3.ZERO
var _hips_push := Vector3.ZERO
var _known := false
var _left := PackedVector3Array()
var _left_speed := PackedVector3Array()
var _left_push := PackedVector3Array()
var _hips_left := Vector3.ZERO
var _hips_left_speed := Vector3.ZERO
var _hips_left_push := Vector3.ZERO
var _half_life := 0.1
var _loose := 1.0
## How much of `_loose` a bone has: her arms all of it, her legs nothing.
var _slack := PackedFloat32Array()
var _joins := false
## The whole pose, in the skeleton's space.
var _at := PackedVector3Array()
var _whole: Array[Quaternion] = []
var _standing := false
var _ankle: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _ankle_speed: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _ankle_turn: Array[Quaternion] = [Quaternion(), Quaternion()]
var _from: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _from_speed: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _from_turn: Array[Quaternion] = [Quaternion(), Quaternion()]
var _ankle_spin: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _from_spin: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _step: Array[float] = [1.0, 1.0]
## How far her weight goes over the other foot in this step.
var _sway: Array[float] = [1.0, 1.0]
var _down: Array[bool] = [true, true]
var _step_seconds := STEP_SECONDS
## Her last step: the foot that closes it.
var _closes := -1
## Her first step: the foot that stays on the ground, and how firmly.
var _stays := -1
var _firm := 0.0
var _carried := Vector3.ZERO
var _moved := Vector3.ZERO
var _behind := Vector3.ZERO
var _behind_speed := Vector3.ZERO
var _behind_push := Vector3.ZERO
## Seconds to her stop, or since it; and how far her body is behind it.
var _slowing := INF
var _slow := Vector3.ZERO
var _way_out := Vector3.ZERO
var _lean := Vector3.ZERO
var _lean_speed := Vector3.ZERO
var _look := Vector3.ZERO
var _look_speed := Vector3.ZERO
var _tips := {}
var _time := 0.0
var _blink := 0.0
var _eyes_open := 1.0
var _sunk := 0.0
var _next_blink := 2.0
## Her gaze (across, up) and what her face does (eyebrows, mouth), with speeds.
var _gaze := Vector3.ZERO
var _gaze_speed := Vector3.ZERO
var _glance := Vector2.ZERO
var _next_glance := 1.5
var _aim := Vector3.ZERO
var _face := Vector3.ZERO
var _face_speed := Vector3.ZERO


func _init(of: Skeleton3D, player: AnimationPlayer) -> void:
	skeleton = of
	_count = of.get_bone_count()
	for bone: int in _count:
		_id[of.get_bone_name(bone)] = bone
		_parent.append(of.get_bone_parent(bone))
		var rest := of.get_bone_rest(bone)
		_rest_at.append(rest.origin)
		_rest_turn.append(rest.basis.get_rotation_quaternion())
		_rest_whole.append(of.get_bone_global_rest(bone).basis.get_rotation_quaternion())
		var bone_name := of.get_bone_name(bone)
		_slack.append(1.0 if bone_name.contains("Arm") or bone_name.begins_with("Hand") else (0.5 if bone_name in ["Spine", "Chest", "Neck", "Head"] else 0.0))
	_turn = _rest_turn.duplicate()
	_whole = _rest_whole.duplicate()
	_was = _turn.duplicate()
	_speed.resize(_count)
	_push.resize(_count)
	_left.resize(_count)
	_left_speed.resize(_count)
	_left_push.resize(_count)
	_at.resize(_count)
	for name: StringName in player.get_animation_list():
		var clip := player.get_animation(name)
		var turns := PackedInt32Array()
		turns.resize(_count)
		turns.fill(-1)
		var hips := -1
		for track: int in clip.get_track_count():
			var bone: int = _id.get(String(clip.track_get_path(track).get_concatenated_subnames()), -1)
			if bone < 0:
				continue
			if clip.track_get_type(track) == Animation.TYPE_ROTATION_3D:
				turns[bone] = track
			elif clip.track_get_type(track) == Animation.TYPE_POSITION_3D and bone == _id["Hips"]:
				hips = track
		_clips[String(name)] = {"clip": clip, "turns": turns, "hips": hips}


## The next motion takes over what she does now. What is left of it halves in
## `half_life` seconds; in her arms that takes `loose` times as long.
func join(half_life: float, loose := 1.0) -> void:
	_joins = _known
	_half_life = half_life
	_loose = loose


## The game holds her where she is: she has no speed to lose.
func halt() -> void:
	_moved = Vector3.ZERO


## Forgets what she did: the next pose is there at once.
func forget() -> void:
	_known = false
	_joins = false
	_standing = false
	_step = [1.0, 1.0]
	_stays = -1
	_closes = -1
	for list: PackedVector3Array in [_speed, _push, _left, _left_speed, _left_push]:
		list.fill(Vector3.ZERO)
	_hips_speed = Vector3.ZERO
	_hips_push = Vector3.ZERO
	_hips_left = Vector3.ZERO
	_hips_left_speed = Vector3.ZERO
	_hips_left_push = Vector3.ZERO
	_carried = Vector3.ZERO
	halt()
	_behind = Vector3.ZERO
	_behind_speed = Vector3.ZERO
	_behind_push = Vector3.ZERO
	_slowing = INF
	_slow = Vector3.ZERO
	_lean = Vector3.ZERO
	_lean_speed = Vector3.ZERO
	_look = Vector3.ZERO
	_look_speed = Vector3.ZERO
	_will = 0.0
	_up = Vector3.ZERO
	_up_speed = Vector3.ZERO
	_pull = Vector3.ZERO
	_pull_speed = Vector3.ZERO
	_stroke = Vector3.ZERO
	_tips.clear()


## The time in the first part of `name` where her left arm is nearest to where it
## is now, so that an arm that is already up does not go down first.
func entry(name: String) -> float:
	if not _known or not _clips.has(name):
		return 0.0
	var clip: Animation = _clips[name]["clip"]
	var best := 0.0
	var least := INF
	for index: int in 13:
		var time := clip.length * 0.6 * index / 12.0
		var cost := 0.012 * index
		for bone_name: String in ARM:
			var bone: int = _id[bone_name]
			var angle := _turn[bone].angle_to(_clip_turn(name, bone, time))
			cost += angle * angle
		if cost < least:
			least = cost
			best = time
	return best


## `stands` is true while both her feet belong on the ground. `movement` is her
## speed over the ground. `turning` is the angle that she still has to turn.
func finish(name: String, time: float, delta: float, stands: bool, movement: Vector3, turning: float) -> void:
	if not _clips.has(name) or delta <= 0.0:
		return
	_time += delta
	var place := skeleton.global_transform
	_pose(name, time, delta)
	_set_lean(delta, movement, place)
	_raise(delta, place)
	_feet_first(delta, stands, place)
	_stack(delta, turning, place)
	if stands:
		_plant(place)
	elif _closes >= 0:
		_close(place)
	elif _stays >= 0:
		_hold_foot(delta, place)
	_remember_turns(delta)
	_remember_feet(delta, place)
	_reach(delta, place)
	_standing = stands
	_hang(delta, place)
	_blink_eyes(delta)
	_move_face(name, delta)
	put()


## Puts her whole pose on the skeleton. The player writes the bare pose of a
## motion when it starts one, and a picture may be drawn before her next step.
func put() -> void:
	if not _known:
		return
	for bone: int in _count:
		var parent := _parent[bone]
		skeleton.set_bone_pose_rotation(bone, _whole[bone] if parent < 0 else (_whole[parent].inverse() * _whole[bone]).normalized())
	skeleton.set_bone_pose_position(_id["Hips"], _at[_id["Hips"]] - (_at[_parent[_id["Hips"]]] if _parent[_id["Hips"]] >= 0 else Vector3.ZERO))


## The motion's pose and what is left of the motion before. What is left is
## measured one frame back, where both motions are known, so that her place, her
## speed and her push all go on.
func _pose(name: String, time: float, delta: float) -> void:
	var clip: Animation = _clips[name]["clip"]
	var before := _clip_time(clip, time - delta)
	var hips := _clip_hips(name, time)
	if _joins:
		# From a crouch it takes longer.
		_half_life += minf(maxf((_hips - hips).length() - 0.02, 0.0) * 0.7, 0.07)
	for bone: int in _count:
		var y := HALF / (_half_life * (1.0 + (_loose - 1.0) * _slack[bone]))
		var goal := _clip_turn(name, bone, time)
		if _joins:
			var last := _clip_turn(name, bone, before)
			var own := _way(goal * last.inverse()) / delta
			var own_push := (_way(_clip_turn(name, bone, _clip_time(clip, time + delta)) * goal.inverse()) / delta - own) / delta
			_left[bone] = _way(_turn[bone] * last.inverse())
			_left_speed[bone] = (_speed[bone] - own).limit_length(22.0)
			_left_push[bone] = (_push[bone] - own_push).limit_length(160.0)
		if _left[bone] != Vector3.ZERO or _left_speed[bone] != Vector3.ZERO:
			var next := _fade(_left[bone], _left_speed[bone], _left_push[bone], y, delta)
			_left[bone] = next[0]
			_left_speed[bone] = next[1]
			_left_push[bone] = next[2]
			if _left[bone].length_squared() < 1e-9 and _left_speed[bone].length_squared() < 1e-7:
				_left[bone] = Vector3.ZERO
				_left_speed[bone] = Vector3.ZERO
				_left_push[bone] = Vector3.ZERO
			goal = (_turned(_left[bone]) * goal).normalized()
		_was[bone] = _turn[bone]
		_turn[bone] = goal
	if _joins:
		var last := _clip_hips(name, before)
		var own := (hips - last) / delta
		_hips_left = _hips - last
		_hips_left_speed = (_hips_speed - own).limit_length(1.5)
		_hips_left_push = (_hips_push - ((_clip_hips(name, _clip_time(clip, time + delta)) - hips) / delta - own) / delta).limit_length(12.0)
	var next := _fade(_hips_left, _hips_left_speed, _hips_left_push, HALF / _half_life, delta)
	_hips_left = next[0]
	_hips_left_speed = next[1]
	_hips_left_push = next[2]
	hips += _hips_left
	var speed := (hips - _hips) / delta if _known else Vector3.ZERO
	_hips_push = (speed - _hips_speed) / delta if _known else Vector3.ZERO
	_hips_speed = speed
	_hips = hips
	_joins = false


## How fast each bone turns, after her feet have had their say.
func _remember_turns(delta: float) -> void:
	for bone: int in _count:
		var speed := _way(_turn[bone] * _was[bone].inverse()) / delta if _known else Vector3.ZERO
		_push[bone] = (speed - _speed[bone]) / delta if _known else Vector3.ZERO
		_speed[bone] = speed
	_known = true


func _clip_time(clip: Animation, time: float) -> float:
	return fposmod(time, clip.length) if clip.loop_mode != Animation.LOOP_NONE else clampf(time, 0.0, clip.length)


## One frame of what is left: its value, its speed and its push die together.
static func _fade(value: Vector3, speed: Vector3, push: Vector3, y: float, delta: float) -> Array[Vector3]:
	var b := speed + value * y
	var c := (push + speed * 2.0 * y + value * y * y) * 0.5
	var e := exp(-y * delta)
	var now := (value + b * delta + c * delta * delta) * e
	var fast := (b + c * 2.0 * delta) * e - now * y
	return [now, fast, (c * 2.0) * e - (b + c * 2.0 * delta) * y * e - fast * y]


func _clip_turn(name: String, bone: int, time: float) -> Quaternion:
	var track: int = _clips[name]["turns"][bone]
	return _rest_turn[bone] if track < 0 else (_clips[name]["clip"] as Animation).rotation_track_interpolate(track, time)


func _clip_hips(name: String, time: float) -> Vector3:
	var track: int = _clips[name]["hips"]
	return _rest_at[_id["Hips"]] if track < 0 else (_clips[name]["clip"] as Animation).position_track_interpolate(track, time)


## Her weight: it goes before her when she starts, runs on when she stops, and
## leans into a turn.
func _set_lean(delta: float, movement: Vector3, place: Transform3D) -> void:
	movement.y = 0.0
	var moving := movement.length_squared() > 0.0025
	var slow := Vector3.ZERO
	if moving and stops_in >= 0.0 and stops_in < SLOWS:
		_slowing = -stops_in
		slow = -movement * pow(SLOWS + _slowing, 2.0) / (4.0 * SLOWS)
	elif not moving and _slowing < SLOWS:
		_slowing = minf(_slowing + delta, SLOWS)
		slow = -_way_out * pow(SLOWS - _slowing, 2.0) / (4.0 * SLOWS)
	elif moving:
		# She walks on after all.
		_behind += _slow
		_slowing = INF
	if _slowing == INF or moving and _slow == Vector3.ZERO:
		_behind_speed -= movement - _moved
	if moving:
		_way_out = movement
	_slow = slow
	_moved = movement
	var next := _fade(_behind, _behind_speed, _behind_push, HALF / FOLLOWS, delta)
	_behind = next[0]
	_behind_speed = next[1]
	_behind_push = next[2]
	_carried = _carried.lerp(movement, 1.0 - exp(-LN2 * delta / 0.13))
	var push := movement - _carried if movement.length_squared() > 0.0025 else _carried * 0.75
	var goal := (place.basis.inverse() * push) * deg_to_rad(LEAN)
	var pair := _spring(_lean, _lean_speed, goal, 0.075, delta)
	_lean = pair[0]
	_lean_speed = pair[1]


## Starts the steps, so that her weight can go over the foot that stays.
func _feet_first(delta: float, stands: bool, place: Transform3D) -> void:
	if not stands:
		if _standing:
			_closes = -1
			_step = [1.0, 1.0]
			if first_foot >= 0:
				_stays = first_foot
				_firm = 1.0
		_begin_to_close(delta, place)
		return
	_stays = -1
	_closes = -1
	var flat := _flat(place)
	var need: Array[float] = [0.0, 0.0]
	for side: int in 2:
		if _step[side] < 1.0:
			_step[side] = minf(_step[side] + delta / _step_seconds, 1.0)
			continue
		var rest := _foot_rest(side, flat)
		var off := _ankle[side] - rest.origin
		need[side] = Vector2(off.x, off.z).length() + absf(off.y) * 2.0 + _ankle_turn[side].angle_to(rest.basis.get_rotation_quaternion()) * STEP_TURN
	var side := 0 if need[0] >= need[1] else 1
	var fresh := not _standing
	if fresh:
		_step_seconds = STEP_SECONDS
	if fresh and minf(_ankle[0].y - _foot_rest(0, flat).origin.y, _ankle[1].y - _foot_rest(1, flat).origin.y) > 0.012:
		# She comes down on both.
		_step_seconds = LAND_SECONDS
		for foot: int in 2:
			_lift_foot(foot, fresh, delta)
		return
	if need[side] > (0.012 if fresh else STEP_FROM) and _step[1 - side] >= 0.62:
		if not fresh and _step[1 - side] >= 1.0:
			_step_seconds = STEP_SECONDS
		# For a shuffle of a finger's breadth her body hardly moves.
		_lift_foot(side, fresh, delta, clampf(need[side] / 0.09, 0.15, 1.0))


## Just before she stops, the foot in the air goes to where she will stand.
func _begin_to_close(delta: float, place: Transform3D) -> void:
	if _closes >= 0:
		if stops_in >= 0.0:
			_step[_closes] = minf(_step[_closes] + delta / _step_seconds, 1.0)
			return
		# She walks on after all, from the pose that she has.
		_closes = -1
		_step = [1.0, 1.0]
		join(0.08)
	if stops_in < 0.0 or stops_in > CLOSE_SECONDS or not _known:
		return
	var goal := _flat(stops_at)
	var flat := _flat(place)
	var best := 0.012
	for side: int in 2:
		var rest := _foot_rest(side, goal).origin
		var off := _ankle[side] - rest
		# The foot that carries her moves with the ground.
		var much := Vector2(off.x, off.z).length() + maxf(_ankle[side].y - _foot_rest(side, flat).origin.y, 0.0) * 3.0
		if much > best:
			best = much
			_closes = side
	if _closes >= 0:
		_stays = -1
		_step_seconds = stops_in + CLOSE_AFTER
		_lift_foot(_closes, true, delta)


## The foot leaves the pose of the last frame, so it has moved in this one.
func _lift_foot(side: int, moving: bool, delta: float, sway := 1.0) -> void:
	_sway[side] = sway
	_step[side] = minf(delta / _step_seconds, 1.0)
	_from[side] = _ankle[side]
	_from_turn[side] = _ankle_turn[side]
	_from_speed[side] = _ankle_speed[side].limit_length(3.5) if moving else Vector3.ZERO
	_from_spin[side] = _ankle_spin[side].limit_length(9.0) if moving else Vector3.ZERO


## The bones from her hips out, with her lean and her look on top.
func _stack(delta: float, turning: float, place: Transform3D) -> void:
	var shift := Vector3.ZERO
	for side: int in 2:
		if _step[side] < 1.0:
			# Her weight is on the other foot.
			var rise := pow(sin(PI * _step[side]), 2.0) * _sway[side]
			shift += Vector3(-0.009 if side == 0 else 0.009, -0.004, 0.0) * rise
	shift += place.basis.inverse() * (_behind + _slow)
	# While her left hand is up, her weight is on her right leg and her left shoulder comes forward.
	# She leans a little to where the thing goes.
	shift += Vector3(-0.007, -0.0015, 0.0) * _up.x
	var works := Vector3(0.020 + clampf(_pull.z * 0.06, -0.08, 0.10), -0.13 + clampf(_pull.x * 0.10, -0.15, 0.15), 0.025 - clampf(_pull.x * 0.05, -0.08, 0.08)) * _up.x
	var lean := Vector3(_lean.z, 0.0, -_lean.x)
	var goal := Vector3(clampf(turning * 0.65, -0.75, 0.75), 0.0, 0.0)
	var head: int = _id["Head"]
	for bone: int in _count:
		var parent := _parent[bone]
		var bone_name := skeleton.get_bone_name(bone)
		var turn := _turn[bone]
		var at := _hips + shift if bone == _id["Hips"] else _rest_at[bone]
		_at[bone] = at if parent < 0 else _at[parent] + _whole[parent] * at
		_whole[bone] = turn if parent < 0 else _whole[parent] * turn
		match bone_name:
			"Spine":
				_whole[bone] = _turned(lean * 0.6 + works * 0.4) * _whole[bone]
			"Chest":
				_whole[bone] = _turned(lean * 0.5 + works * 0.6) * _whole[bone]
			"UpperArm.R":
				_whole[bone] = _turned(Vector3(0.10, 0.0, -0.03) * _up.x) * _whole[bone]
			"Neck":
				_whole[bone] = _turned(-lean * 0.5 - works * 0.7 + Vector3(_look.y, _look.x, _look.z) * 0.35) * _whole[bone]
			"Head":
				_whole[bone] = _turned(Vector3(0.0, _look.x, _look.z) * 0.65) * _turned(_whole[bone] * _rest_whole[bone].inverse() * Vector3(_look.y * 0.65, 0.0, 0.0)) * _whole[bone]
	# Where her look has to go from here, for the next frame.
	if look_much > 0.0:
		var ahead := _whole[head] * _rest_whole[head].inverse() * Vector3.BACK
		var to := place.affine_inverse() * look_at - (_at[head] + _whole[head] * _rest_whole[head].inverse() * Vector3(0.0, 0.085, 0.05))
		var yaw := angle_difference(atan2(ahead.x, ahead.z), clampf(atan2(to.x, to.z), -1.0, 1.0)) + _look.x
		var pitch := asin(clampf(ahead.y, -1.0, 1.0)) - clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.45, 0.45) + _look.y
		goal = goal.lerp(Vector3(clampf(yaw, -1.0, 1.0), clampf(pitch, -0.4, 0.4), 0.0), look_much)
	_aim = Vector3(goal.x - _look.x, goal.y - _look.y, 0.0)
	# Her head goes the last bit only in part: her eyes do the rest. It is a little to the side then.
	goal = goal - Vector3(clampf(goal.x - _look.x, -0.10, 0.10), clampf(goal.y - _look.y, -0.07, 0.07), 0.0) * 0.5 * _up.x
	goal += Vector3(_glance.x * 0.07, -_glance.y * 0.05, 0.0) * look_much * _up.x
	goal.z = -0.07 * _up.x
	var pair := _spring(_look, _look_speed, goal, lerpf(0.085, lerpf(0.15, 0.10, smoothstep(0.10, 0.35, absf(goal.x - _look.x))), _up.x), delta)
	_look = pair[0]
	_look_speed = pair[1]


## How far her arm is up. Each part of it starts softly and a little after the one before it.
func _raise(delta: float, place: Transform3D) -> void:
	if reaches and _will < 0.02 and _up.x < 0.02:
		# Eyes that go to another thing often blink on the way.
		_next_blink = minf(_next_blink, 0.18)
	_will = lerpf(_will, reach_much if reaches else 0.0, 1.0 - exp(-LN2 * delta / (0.06 if reaches else 0.09)))
	var after := 0.10 if _will > _up.x else 0.17
	for part: int in 3:
		var pair := _spring(Vector3(_up[part], 0.0, 0.0), Vector3(_up_speed[part], 0.0, 0.0), Vector3(_will if part == 0 else _up[part - 1], 0.0, 0.0), [after, 0.065, 0.075][part], delta)
		_up[part] = pair[0].x
		_up_speed[part] = pair[1].x
	var speed := Vector3.ZERO
	if reaches and _reach_was != Vector3.INF:
		speed = (place.basis.inverse() * (reach_at - _reach_was) / delta).limit_length(4.0)
		_stroke += reach_at - _reach_was
	_stroke *= exp(-delta * (0.5 if reaches else 4.0))
	_reach_was = reach_at if reaches else Vector3.INF
	var pulls := _spring(_pull, _pull_speed, speed, 0.11, delta)
	_pull = pulls[0]
	_pull_speed = pulls[1]


func _reach(delta: float, place: Transform3D) -> void:
	if _up.x <= 0.001 and _up.z <= 0.001:
		_reach_way = Vector3.ZERO
		return
	var up: int = _id[ARM[0]]
	var low: int = _id[ARM[1]]
	var end: int = _id[ARM[2]]
	var upper := _rest_at[low].length()
	var fore := _rest_at[end].length()
	# Where the thing is from her shoulder, and where it will be in a moment: her hand leads it.
	var to := place.affine_inverse() * reach_at - _at[up] + Vector3(_pull.x, 0.0, _pull.z) * 0.16
	# Out beside her, or before her, and never through her. Her hand gives more than the thing does.
	_aside = lerpf(_aside, reach_aside, 1.0 - exp(-delta * 4.0))
	# Seen from behind it stays clear of her hat. It goes along with the whole stroke, not only with its speed.
	var stroke := place.basis.inverse() * _stroke
	var yaw := clampf(lerpf(0.42, 1.25, _aside) + atan2(to.x, to.z) * 0.85 + clampf(_pull.x * 0.14, -0.30, 0.30) + clampf(stroke.x * 0.25, -0.45, 0.45), lerpf(0.05, 1.05, _aside), lerpf(1.80, 1.20, reach_turns))
	# When the thing turns her hand sweeps the way its near side goes, and comes back.
	yaw = maxf(yaw + _roll * 0.85, lerpf(0.05, 0.95, _aside))
	var pitch := clampf(atan2(to.y, Vector2(to.x, to.z).length()) - 0.02, lerpf(0.02, -0.04, _aside), lerpf(0.50, 0.10, _aside)) + clampf(_pull.z * 0.05, -0.10, 0.10)
	# A hand that is held out is never still: her breath moves it, and it searches a little.
	yaw += (0.034 * sin(_time * 1.27) + 0.016 * sin(_time * 2.71 + 1.3)) * _up.z
	pitch += (0.030 * sin(_time * 1.63 + 0.7) + 0.013 * sin(_time * 3.30)) * _up.z
	var goal := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	if _reach_way == Vector3.ZERO:
		_reach_way = goal
		_reach_speed = Vector3.ZERO
	var pair := _spring(_reach_way, _reach_speed, goal, 0.12, delta)
	_reach_way = pair[0]
	_reach_speed = pair[1]
	_roll = lerpf(_roll, reach_turn, 1.0 - exp(-delta * 7.0))
	var way := _reach_way.normalized()
	# What goes away from her she pushes, and what comes to her she draws, with her elbow.
	_push_out = lerpf(_push_out, clampf(_pull.dot(way) * 0.085, -0.20, 0.12), 1.0 - exp(-delta * 10.0))
	# Up in a bow before her, with the elbow first. Her arm stays bent: she holds nothing, and
	# reaches for nothing.
	var hangs := (_at[end] - _at[up]).normalized()
	var bow := (hangs.slerp(way, _up.x) + Vector3(0.0, 0.0, 0.30) * sin(PI * clampf(_up.x, 0.0, 1.0))).normalized()
	var far := lerpf((_at[end] - _at[up]).length(), (upper + fore) * (lerpf(0.88, 0.935, _aside) + 0.012 * sin(_time * 1.63) + (_push_out + clampf(stroke.z * 0.04, -0.08, 0.05)) * lerpf(1.0, 0.6, _aside)), _up.y) * (1.0 - 0.16 * sin(PI * clampf(_up.y, 0.0, 1.0)))
	far = clampf(far, absf(upper - fore) + 0.001, (upper + fore) * 0.998)
	var pole := (Vector3(0.42, -1.0, -0.20) - bow * Vector3(0.42, -1.0, -0.20).dot(bow)).normalized()
	var was_pole := _at[low] - _at[up]
	was_pole = was_pole - bow * was_pole.dot(bow)
	if was_pole.length() > 0.002:
		pole = was_pole.normalized().slerp(pole, _up.x).normalized()
	var k := clampf((upper * upper + far * far - fore * fore) / (2.0 * upper * far), -1.0, 1.0)
	var elbow := _at[up] + bow * upper * k + pole * upper * sqrt(1.0 - k * k)
	var end_at := _at[up] + bow * far
	var hand := (_whole[low].inverse() * _whole[end]).normalized()
	_whole[up] = (Quaternion((_whole[up] * _rest_at[low]).normalized(), (elbow - _at[up]).normalized()) * _whole[up]).normalized()
	_at[low] = elbow
	_whole[low] = (Quaternion((_whole[low] * _rest_at[end]).normalized(), (end_at - elbow).normalized()) * _whole[low]).normalized()
	_at[end] = end_at
	_whole[end] = (_whole[low] * hand).normalized()
	# Its fingers up, its palm to the thing.
	var fingers := _rest_whole[end] * Vector3.UP
	var palm := (Vector3.LEFT - fingers * Vector3.LEFT.dot(fingers)).normalized()
	var fore_way := (end_at - elbow).normalized()
	# Her hand is loose: on the way up it hangs, on the way down it floats, and it trails what it moves.
	var trails := clampf(_up_speed.y * 0.30, -0.9, 1.1)
	var fingers_to := (Vector3.UP * (lerpf(0.62, 0.46, _aside) - trails) + fore_way * 0.66 - Vector3(_pull.x, _pull.y, _pull.z).limit_length(2.0) * 0.16).normalized()
	fingers_to = Quaternion(way, _roll) * fingers_to
	var thing := (to.normalized() + way * 0.5).normalized()
	var palm_to := (thing - fingers_to * thing.dot(fingers_to)).normalized()
	var was := Basis(palm, fingers, palm.cross(fingers))
	var goes := Basis(palm_to, fingers_to, palm_to.cross(fingers_to))
	var open_ := ((goes * was.inverse()).get_rotation_quaternion() * _rest_whole[end]).normalized()
	_whole[end] = _whole[end].slerp(open_, smoothstep(0.10, 0.95, _up.z)).normalized()


## Puts each foot on its place on the ground and bends the leg to it.
func _plant(place: Transform3D) -> void:
	var flat := _flat(place)
	var back := flat.affine_inverse()
	var back_turn := back.basis.get_rotation_quaternion()
	for side: int in 2:
		var at := _ankle[side]
		var turn := _ankle_turn[side]
		if _step[side] < 1.0:
			var on := _stepping(side, flat)
			at = on.origin
			turn = on.basis.get_rotation_quaternion()
		elif not _standing:
			at.y = _rest_ankle(side).y
		_bend(side, back * at, (back_turn * turn).normalized())
		_keep_leg(side)


## Her last step, while she still walks.
func _close(place: Transform3D) -> void:
	var on := _flat(place).affine_inverse() * _stepping(_closes, _flat(stops_at))
	_bend(_closes, on.origin, on.basis.get_rotation_quaternion())
	_keep_leg(_closes)
	# The foot that carries her stays on the ground while her body slows down.
	var carries := 1 - _closes
	var foot: int = _id[LEGS[carries][2]]
	_bend(carries, _at[foot] - place.basis.inverse() * _slow, _whole[foot])
	_keep_leg(carries)


## A foot on its way to where it stands when she is at `flat`: from where it was
## and as fast as it was, to rest.
func _stepping(side: int, flat: Transform3D) -> Transform3D:
	var rest := _foot_rest(side, flat)
	var t := _step[side]
	var way := rest.origin - _from[side]
	var far := Vector2(way.x, way.z).length()
	var s := t * t * t * (10.0 - 15.0 * t + 6.0 * t * t)
	var runs := _step_seconds * (t - t * t * t * (6.0 - 8.0 * t + 3.0 * t * t))
	var soft := sin(PI * t)
	var at := _from[side].lerp(rest.origin, s) + _from_speed[side] * runs
	at.y += (0.013 + minf(far * 0.12, 0.022)) * soft * soft * clampf(1.0 - (_from[side].y - rest.origin.y) / 0.04, 0.0, 1.0)
	at.y = maxf(at.y, rest.origin.y)
	var turn := _turned(_from_spin[side] * runs) * _from_turn[side].slerp(rest.basis.get_rotation_quaternion(), s)
	var tip := (flat.basis * Vector3.RIGHT).normalized()
	turn = Quaternion(tip, 0.20 * sin(TAU * t) * soft * minf(far * 14.0, 1.0)) * turn
	return Transform3D(Basis(turn.normalized()), at)


## The next motion joins the leg as it is.
func _keep_leg(side: int) -> void:
	for bone_name: String in LEGS[side]:
		var bone: int = _id[bone_name]
		_turn[bone] = (_whole[_parent[bone]].inverse() * _whole[bone]).normalized()


## When she starts to walk, the foot under her does not slip.
func _hold_foot(delta: float, place: Transform3D) -> void:
	_firm -= delta / FIRST_SECONDS
	if _firm <= 0.0:
		_stays = -1
		return
	var back := _flat(place).affine_inverse()
	var foot: int = _id[LEGS[_stays][2]]
	var much := smoothstep(0.0, 0.7, _firm)
	_bend(_stays, _at[foot].lerp(back * _ankle[_stays], much), _whole[foot].slerp((back.basis.get_rotation_quaternion() * _ankle_turn[_stays]).normalized(), much))


func _bend(side: int, ankle: Vector3, foot: Quaternion) -> void:
	var up: int = _id[LEGS[side][0]]
	var low: int = _id[LEGS[side][1]]
	var end: int = _id[LEGS[side][2]]
	var thigh := _rest_at[low].length()
	var shin := _rest_at[end].length()
	var way := ankle - _at[up]
	var far := minf(way.length(), (thigh + shin) * 0.9994)
	var along := way.normalized()
	var ahead := foot * _rest_whole[end].inverse() * Vector3.BACK
	ahead = (ahead + Vector3.BACK).normalized()
	var pole := (ahead - along * ahead.dot(along)).normalized()
	var k := clampf((thigh * thigh + far * far - shin * shin) / (2.0 * thigh * far), -1.0, 1.0)
	var knee := _at[up] + along * thigh * k + pole * thigh * sqrt(1.0 - k * k)
	var end_at := _at[up] + along * far
	_whole[up] = (Quaternion((_whole[up] * _rest_at[low]).normalized(), (knee - _at[up]).normalized()) * _whole[up]).normalized()
	_at[low] = knee
	_whole[low] = _whole[up] * _turn[low]
	_whole[low] = (Quaternion((_whole[low] * _rest_at[end]).normalized(), (end_at - knee).normalized()) * _whole[low]).normalized()
	_at[end] = end_at
	_whole[end] = foot


func _remember_feet(delta: float, place: Transform3D) -> void:
	var flat := _flat(place)
	var turn := flat.basis.get_rotation_quaternion()
	for side: int in 2:
		var foot: int = _id[LEGS[side][2]]
		var at := flat * _at[foot]
		_ankle_speed[side] = (at - _ankle[side]) / delta
		_ankle[side] = at
		var now := (turn * _whole[foot]).normalized()
		_ankle_spin[side] = _way(now * _ankle_turn[side].inverse()) / delta
		_ankle_turn[side] = now
		var high := _at[foot].y - _rest_ankle(side).y
		if high > 0.005:
			_down[side] = false
		elif high < 0.003 and not _down[side]:
			_down[side] = true
			stepped.emit(side, at, turn * (_whole[foot] * _rest_whole[foot].inverse() * Vector3.BACK))


func _rest_ankle(side: int) -> Vector3:
	return skeleton.get_bone_global_rest(_id[LEGS[side][2]]).origin


func _foot_rest(side: int, flat: Transform3D) -> Transform3D:
	var bone: int = _id[LEGS[side][2]]
	return Transform3D(Basis((flat.basis.get_rotation_quaternion() * _rest_whole[bone]).normalized()), flat * _rest_ankle(side))


## Her place on the ground, whatever its height.
static func _flat(place: Transform3D) -> Transform3D:
	return Transform3D(place.basis, Vector3(place.origin.x, 0.0, place.origin.z))


func _hang(delta: float, place: Transform3D) -> void:
	var turn := place.basis.get_rotation_quaternion()
	var size := place.basis.get_scale().x
	var breeze := Vector3(0.7, 0.0, 0.7) * (0.30 * sin(_time * 1.7) + 0.22 * sin(_time * 2.9 + 1.0) + 0.18)
	for bone_name: String in HANGS:
		var bone: int = _id.get(bone_name, -1)
		if bone < 0:
			continue
		var hang: Array = HANGS[bone_name]
		var length: float = hang[0] * size
		var joint := place * _at[bone]
		var way := (turn * (_whole[bone] * Vector3.UP)).normalized()
		var goal := joint + way * length
		if not _tips.has(bone) or (_tips[bone][2] as Vector3).distance_to(goal) > 0.35:
			_tips[bone] = [goal, Vector3.ZERO, goal]
			continue
		var tip: Vector3 = _tips[bone][0]
		var speed: Vector3 = _tips[bone][1]
		var last: Vector3 = _tips[bone][2]
		var goal_speed := (goal - last) / delta
		var w: float = TAU * hang[1]
		var damping: float = 2.0 * hang[2] * w
		var steps := maxi(ceili(delta * 120.0), 1)
		var h := delta / steps
		for index: int in steps:
			var now := last.lerp(goal, float(index + 1) / steps)
			speed += ((now - tip) * w * w + (goal_speed - speed) * damping - speed * hang[3] + breeze) * h
			tip += speed * h
		var out := (tip - joint).normalized()
		var angle := way.angle_to(out)
		var most := deg_to_rad(hang[4])
		if angle > most * 0.5:
			# It gets harder to bend towards the end, and never goes past it.
			var soft := most * (1.0 - 0.5 * exp(-(angle - most * 0.5) / (most * 0.5)))
			out = way.slerp(out, soft / angle).normalized()
			if angle > most:
				speed = speed.lerp(goal_speed, 0.25)
		tip = joint + out * length
		_tips[bone] = [tip, speed, goal]
		var bent := Quaternion(way, out)
		_whole[bone] = (turn.inverse() * bent * turn * _whole[bone]).normalized()


func _blink_eyes(delta: float) -> void:
	_next_blink -= delta
	if _next_blink <= 0.0:
		_blink = 1.0
		_next_blink = randf_range(2.2, 5.6) if randf() > 0.15 else 0.32
	_blink = maxf(_blink - delta / BLINK_SECONDS, 0.0)
	var t := 1.0 - _blink
	# Down quickly, shut for a moment, and up more slowly.
	var shut := smoothstep(0.0, 0.30, t) * (1.0 - smoothstep(0.42, 1.0, t)) if _blink > 0.0 else 0.0
	_eyes_open = 1.0 - shut
	shut = maxf(shut, asleep)
	# A smile lifts her cheeks to her eyes.
	var narrow := 0.12 * maxf(_face.y, 0.0)
	_sunk = 0.0
	if lids.is_empty():
		narrow = maxf(narrow, shut)
	else:
		# The eye sinks into her skin as the lids come, and the shader goes on with it.
		_sunk = smoothstep(0.0, 0.55, shut)
		var at := Vector4(shut, _gaze.x * GAZE.x / EYE_SIZE.x, _gaze.y * GAZE.y / EYE_SIZE.y, 0.0)
		for skin: GeometryInstance3D in lids:
			skin.set_instance_shader_parameter("lids", at)
	for bone_name: String in ["Eye.L", "Eye.R"]:
		skeleton.set_bone_pose_scale(_id[bone_name], Vector3(1.0 + 0.10 * narrow, 1.0 - 0.90 * narrow, 1.0))


## Her eyes, her eyebrows and her mouth. They lie in the head's own space:
## x to her left, y up, z out of her face.
func _move_face(name: String, delta: float) -> void:
	_next_glance -= delta
	if _next_glance <= 0.0:
		_next_glance = randf_range(0.9, 3.2)
		_glance = Vector2(randf_range(-1.0, 1.0), randf_range(-0.5, 0.6)) * 0.55 if _glance == Vector2.ZERO else Vector2.ZERO
	# What she watches she goes over with her eyes, too, only less.
	var idle := _glance * (1.0 - look_much * (1.0 - 0.45 * _up.x)) * (1.0 - asleep)
	var goal := Vector3(clampf(_aim.x * 2.6 + idle.x, -1.0, 1.0), clampf(-_aim.y * 2.6 + idle.y, -1.0, 1.0), 0.0)
	var pair := _spring(_gaze, _gaze_speed, goal, 0.035, delta)
	_gaze = pair[0]
	_gaze_speed = pair[1]
	var does: Array = FACES.get(name, [0.0, 0.0])
	pair = _spring(_face, _face_speed, Vector3(maxf(does[0], glad * 0.65), maxf(does[1], glad) if does[1] >= 0.0 else does[1], 0.0) * (1.0 - asleep), 0.11, delta)
	_face = pair[0]
	_face_speed = pair[1]
	var up := _face.x - 0.25 * (1.0 - (_eyes_open if asleep < 0.5 else 1.0))
	for side: int in 2:
		var out := 1.0 if side == 0 else -1.0
		var tail := ".L" if side == 0 else ".R"
		var across := _gaze.x * GAZE.x
		_shift("Eye" + tail, Vector3(across, _gaze.y * GAZE.y, -across * out * EYE_SLOPE) - Vector3(out * EYE_SLOPE, 0.0, 1.0).normalized() * EYE_OUT * _sunk)
		# Eyebrows that go up go up most at their inner ends.
		_shift("Brow" + tail, Vector3(0.0, 0.0034 * up + 0.0008 * maxf(_gaze.y, 0.0), 0.0))
		if _id.has("Brow" + tail):
			_whole[_id["Brow" + tail]] = _whole[_id["Brow" + tail]] * Quaternion(Vector3.BACK, -out * 0.10 * up)
		_shift("Mouth" + tail, Vector3(out * 0.0012 * _face.y, 0.0024 * _face.y, -0.0006 * _face.y))


func _shift(bone_name: String, by: Vector3) -> void:
	var bone: int = _id.get(bone_name, -1)
	if bone >= 0:
		skeleton.set_bone_pose_position(bone, _rest_at[bone] + by)


## The turn as an axis with its angle for a length.
static func _way(turn: Quaternion) -> Vector3:
	if turn.w < 0.0:
		turn = -turn
	var axis := Vector3(turn.x, turn.y, turn.z)
	var length := axis.length()
	return axis * 2.0 if length < 1e-6 else axis * (2.0 * atan2(length, turn.w) / length)


static func _turned(way: Vector3) -> Quaternion:
	var angle := way.length()
	return Quaternion() if angle < 1e-7 else Quaternion(way / angle, angle)


## A step of a spring that goes to `goal` without swinging past it.
static func _spring(value: Vector3, speed: Vector3, goal: Vector3, half_life: float, delta: float) -> Array[Vector3]:
	var y := 2.0 * LN2 / half_life
	var off := value - goal
	var j := speed + off * y
	var fade := exp(-y * delta)
	return [goal + (off + j * delta) * fade, (speed - j * y * delta) * fade]
