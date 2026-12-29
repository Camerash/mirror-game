extends Node3D
## Commands below are shared by HUD input, keyboard input, and replay tests.

## Fires once for each tutorial action, right after the state change is real
## (never for a refused action). `core/level_loader.gd`'s `PROMPT_EVENTS`
## lists every name a level's `prompts` can wait for.
signal tutorial_event(name: String)
## A stage becomes playable: once after `load_level`, and again once a
## stage-sweep transition finishes. The app saves the reached stage on this.
signal stage_reached(index: int)
## The goal of the last tutorial stage is reached.
signal tutorial_finished

const TrialLighting := preload("res://world/trial_lighting.gd")
const Ice := preload("res://world/ice.gd")
const Snowfall := preload("res://world/snowfall.gd")
const Targets := preload("res://core/mirror_targets.gd")
const GuideStyle := preload("res://core/constellation_style.gd")
const Queries := preload("res://core/solid_queries.gd")
const Contact := preload("res://world/mirror_contact.gd")
const PlacementGuide := preload("res://world/placement_guide.gd")
const Geometry := preload("res://core/world_geometry.gd")
const Levels := preload("res://core/level_loader.gd")
const Navigation := preload("res://core/walk_graph.gd")
const FirstLook := preload("res://world/first_look.gd")
const View := preload("res://world/world_view.gd")
const Walker := preload("res://world/walker.gd")
const HUD := preload("res://ui/mirror_hud.gd")
const Predictor := preload("res://world/fall_predictor.gd")
const PreviewView := preload("res://world/preview_view.gd")
const Resize := preload("res://ui/mirror_resize.gd")
const Rings := preload("res://world/mirror_rings.gd")
const Bar := preload("res://world/mirror_bar.gd")
const Sheet := preload("res://world/mirror_sheet.gd")
const MirrorRules := preload("res://core/mirror_state.gd")
const WorldGesture := preload("res://ui/world_gesture.gd")
const StageCameraView := preload("res://world/stage_camera.gd")
const Sweep := preload("res://world/stage_sweep.gd")
const Sounds := preload("res://world/sounds.gd")
const PrologueScene := preload("res://world/prologue.gd")
const TwoLightsView := preload("res://world/two_lights.gd")
const MeetingScene := preload("res://world/meeting.gd")
const PropsScene := preload("res://world/place_props.gd")
## The two stand together a little longer.
const MEET_PAUSE := 2.8
## A moment of stillness at the goal before she moves on.
const ADVANCE_PAUSE := 1.2
## A fall off the world with the direct controls (owner, 2026-11-18): the
## stage goes dark quickly, the last change is taken back in the dark, and the
## stage comes back. Seconds to go dark, and to come back.
const FALL_DARK := 0.22
const FALL_LIGHT := 0.4
## How long the light of `_answer` takes to cross the place.
const ANSWER_SECONDS := 1.4
const DARK := Color(0.04, 0.05, 0.07)
## The light between two drawn places (`_pass_through_light`).
const MORNING := Color(0.96, 0.85, 0.70)
const LIGHT_COMES := 1.0
const LIGHT_GOES := 1.4
## The physics steps from the apply of a change to the traveller's first move
## after it: one to run the change and two for the world to settle.
const APPLY_STEPS := 3
## The least drag, in screen units, that moves the mirror half a unit. Where
## the stage is drawn small (phones), a half step would otherwise be a few
## pixels; the mirror then moves slower than the finger.
const MIN_HALF_STEP := 40.0
## A slide on the glass takes this long to go to a new step.
const KNOB_FOLLOW_SECONDS := 0.18
## Where the ground is only small landings in water (`MirrorRules.has_stands`), a
## finger may land this far beside it and still mean it.
const BESIDE := 0.8
## Where the mirror stands only on chosen points (`MirrorRules.stands`), it goes
## with the finger, and from where it is let go it glides to the nearest one:
## this long, and this much longer for each unit.
const GLIDE_SECONDS := 0.28
const GLIDE_UNIT_SECONDS := 0.16
## Once she stands at the ring, the glass comes to her after this long, and takes
## this long for it.
const COMES_AFTER := 0.7
const COMES_SECONDS := 1.9
## A turn or a tilt moves like a large, heavy structure (owner, 2026-11-23):
## it gathers speed at TURN_ACCELERATION (radians per second per second),
## goes at most TURN_SPEED (radians per second), and slows to a stop on its
## step. A new step while it moves keeps its speed. One step of 45 degrees
## takes about 0.53 seconds, two steps about 0.87 (`_turn_display`). The
## owner found 1.8 and 6.0 "a tit bit too slow" (2026-11-24).
const TURN_SPEED := 2.4
const TURN_ACCELERATION := 9.0
## When the thumb comes back from a held push, the mirror stops on the facing
## it turns to now, and brakes as hard as it must for that, up to this
## (radians per second per second; 8 degrees from full speed). The owner
## found that the mirror went too far after a release (2026-11-25:
## "Overshoot on release"); see `_release_hold`.
const TURN_STOP := 20.0
## The lift knob moves the mirror up and down as the turn knob turns it
## (owner, 2026-11-25: "same behaviour as the rotation"): one push is one
## stop (`MirrorRules.stops`: one unit, or half a unit for a flat mirror), a
## held push keeps it going, and it stops on release as the turn does. Its
## motion is the turn's, with LIFT_SCALE units for one step of the turn, made
## LIFT_PACE times as fast: at the turn's pace it was "too slow" (owner,
## 2026-11-26). One unit takes about 0.6 s; a held push goes about 3 units a
## second (units per second, and per second per second).
const LIFT_SCALE := 0.5
const LIFT_PACE := 2.0
const LIFT_SPEED := TURN_SPEED * LIFT_SCALE / Bar.AIM_STEP * LIFT_PACE
const LIFT_ACCELERATION := TURN_ACCELERATION * LIFT_SCALE / Bar.AIM_STEP * LIFT_PACE
const LIFT_STOP := TURN_STOP * LIFT_SCALE / Bar.AIM_STEP * LIFT_PACE
## The sign of a held knob (`_sign_traces`): a line has a point each this many
## units.
const SIGN_STEP := 0.125
## How far past its glass, in world units, a press still takes the mirror.
const GRAB_MARGIN := 0.25
## The least width of the mirror's touch area, in points (Apple's least touch
## size). A pane seen from its edge is only a few points wide.
const GRAB_WIDTH := 44.0
## A tap or a slide made while the last change settles waits for its end. A
## finished one is dropped when it is older than this, in seconds.
const WAIT_LIMIT := 1.0
## The keys that turn and tilt the mirror, as pushes of the turn knob
## (`aim_by`): a held key keeps the mirror going.
const TURN_KEYS: Dictionary[Key, Vector2i] = {KEY_A: Vector2i.LEFT, KEY_D: Vector2i.RIGHT, KEY_W: Vector2i.UP, KEY_S: Vector2i.DOWN}
## Keys of the classic editor that mean nothing to the direct controls.
const DIRECT_IGNORED_KEYS: Array[Key] = [KEY_D, KEY_1, KEY_2, KEY_3, KEY_LEFT, KEY_RIGHT,
	KEY_UP, KEY_DOWN, KEY_PAGEUP, KEY_PAGEDOWN, KEY_BRACKETLEFT, KEY_BRACKETRIGHT, KEY_ENTER]
## The tutorial, in play order. Each stage teaches one new idea.
const PUZZLE_PATHS: Array[String] = ["res://levels/00_pond.json", "res://levels/13_first_steps.json", "res://levels/01_route.json",
	"res://levels/08_reveal.json", "res://levels/11_aperture.json", "res://levels/14_turn.json",
	"res://levels/15_together.json"]
const LEVEL_PATHS: Array[String] = PUZZLE_PATHS + ["res://levels/02_partial_cut.json",
	"res://levels/03_source.json", "res://levels/04_absolute.json", "res://levels/05_restore.json",
	"res://levels/06_wall.json", "res://levels/07_horizontal.json", "res://levels/09_movement.json", "res://levels/10_extent.json",
	"res://levels/12_block_gallery.json",
	# On trial (owner, 2026-12-28): one stage made as a place, not yet in the
	# play order.
	"res://levels/16_bridge.json"] + DRAWN_PATHS + MEET_PATHS
## On trial (owner, 2026-12-28, `docs/direction.md`): the places where she meets
## her sister. Those drawn in the two lights go round, because they have no end
## yet; `--meet` starts the app at the first. The older three are rough shapes.
const DRAWN_PATHS: Array[String] = ["res://levels/24_bridge.json", "res://levels/25_landings.json"]
const MEET_PATHS: Array[String] = ["res://levels/20_halfway.json", "res://levels/22_the_corner.json", "res://levels/23_the_turn.json"]

var level: Dictionary = {}
var level_index := 0
var mirror: Dictionary = {}
var preview: Dictionary = {}
var preview_origin: Dictionary = {}
var sheet := Sheet.new()
var rings := Rings.new()
## Direct controls: there is no editor. The bar below the stage
## (`world/mirror_bar.gd`) raises and lowers the mirror, and its three knobs
## move, turn and lift it. Each change applies when the finger lifts; Undo
## takes it back. `App` turns this on. `Game.new()` alone
## keeps the classic editor the older tests drive. Set it before `add_child`,
## or call `set_direct_controls`.
var direct_controls := false
## The turn and the tilt that the held turn knob has selected.
var aim_selected := {"yaw": 0.0, "pitch": 0.0}
## The ring of the turn knob's sign: "turn" (the level ring) or "tilt" (the
## upright ring). The last push of the hold chooses it, so a tilt that comes
## back to where it began keeps the tilt ring (owner, 2026-11-25).
var aim_ring := "turn"
var bar := Bar.new()
## True while the turn knob is held; `point_origin` is the mirror it started
## from.
var pointing := false
var point_origin: Dictionary = {}
## Set when a direct action has finished: the next physics frames apply the
## preview once its prediction is in, or put the mirror back if it is blocked.
var _direct_apply := false
## The tutorial event the pending direct apply reports; empty means the usual
## "confirm" or "remove".
var _direct_event := ""
## Seconds that a raise or a lower still waits before it applies. The mirror's
## effect follows the pane's moving edge, so what holds the traveller is there
## until the edge passes her feet (owner, 2026-11-19: she fell into a copy
## that was still drawn).
var _direct_wait := 0.0
var resize_controls := Resize.new()
var resizing := false
var resize_origin: Dictionary = {}
var resize_key := ""
var resize_pointer_origin := Vector2.ZERO
var resize_screen_axis := Vector2.ZERO
var resize_limits := Vector2(1, 6)
var prediction: Dictionary = {"status": "idle"}
var prediction_revision := 0
var standing_only := false
var edit_available := false
var predictor := Predictor.new()
var preview_view := PreviewView.new()
var trial_lighting := TrialLighting.new()
var ice := Ice.new()
var snowfall := Snowfall.new()
var solids: Array[Dictionary] = []
var history: Array[Dictionary] = []
var phase := "play"
var status := "Tap a platform to walk. Enable the mirror to explore."
var pending: Dictionary = {}
var settle_frames := 0
var navigation := Navigation.new()
var _first_look: FirstLook
var world := View.new()
var walker := Walker.new()
var camera := StageCameraView.new()
var goal_root := Node3D.new()
var meeting := MeetingScene.new()
## Draws a place that is modelled as a whole (`"set"` in its level file).
var two_lights := TwoLightsView.new()
var hud := HUD.new()
## The shared 2D layer for the HUD, the resize handles, and the failure
## veil. `set_overlay_visible` hides this whole layer, plus the rings' and
## the placement guide's own internal 2D layers, for an app overlay.
var overlay_canvas := CanvasLayer.new()
var failure_veil := ColorRect.new()
## The dark that a fall off the world brings with the direct controls.
var dark_veil := ColorRect.new()
var play_rect := Rect2()
var dragging := false
var drag_origin := Vector2.ZERO
var drag_axis := Vector2.ZERO
var drag_pivot := Vector3.ZERO
var height_drag := false
var drag_touch := -1
var gesture := WorldGesture.new()
var outline_accessible := false
var display_preview: Dictionary = {}
var translating_settle := false
## Which settle `_translation_finished` is closing: "move" for a drag or the
## height arrow, "resize" for a width/height change. Tells it which tutorial
## event, if any, the settle can complete.
var _finish_kind := ""
var rotation_active := false
var rotation_origin: Dictionary = {}
var rotation_axis := Vector3.UP
var rotation_angle := 0.0
var rotation_kind := "turn"
var angle_snap := 15.0
var edit_mode := "move"
var display_target: Dictionary = {}
var display_motion: Tween
## The shown turn and tilt move by `_turn_display`, not by `display_motion`:
## whether they move, their speeds (yaw, pitch), and what to call at rest.
var turning := false
var turn_speed := Vector2.ZERO
## How hard the turn and the tilt brake (yaw, pitch): TURN_ACCELERATION, or
## more for the stop after a release (`_release_hold`).
var turn_brake := Vector2(TURN_ACCELERATION, TURN_ACCELERATION)
var turn_finished := Callable()
## The way (x turn, y tilt) that the held turn knob keeps the mirror going;
## zero when no push holds (`_hold_turn`).
var turn_hold := Vector2i.ZERO
## The facing that the pushes of the hold asked for, without the steps that
## the hold added: a release never stops short of it.
var turn_pushed := {"yaw": 0.0, "pitch": 0.0}
## The held lift knob, as the turn knob above: the way a held push keeps the
## mirror going (+1 up, -1 down, 0 none), the height its pushes asked for,
## the speed and the brake of the shown height, and whether the push met the
## edge of the placement area (one bump for each push).
var lift_hold := 0
var lift_pushed := 0.0
var lift_speed := 0.0
var lift_brake := LIFT_ACCELERATION
var lift_edge := false
var rotation_selected_angle := 0.0
var placement_guide := PlacementGuide.new()
var guide_kind := ""
var guide_origin: Dictionary = {}
var guide_ring: Dictionary = {}
var guide_style := GuideStyle.DEFAULTS.duplicate()
var guide_preview_enabled := false
var guide_last := {"move":"ground", "rotate":"turn", "resize":"size_width"}
var contact := Contact.new()
var display_basis := Basis.IDENTITY
var rotation_display := false
var rotation_queue: Array[Dictionary] = []
var rotation_target: Dictionary = {}
var cancelling_gesture := false
var limit_hint_shown := false
var viewport_size := Vector2.ZERO
var sweep := Sweep.new()
## Plays the tutorial events, the sweep, and the traveller's footsteps.
var sounds := Sounds.new()
## The story beats on the first place. They play only with `story` on.
var prologue := PrologueScene.new()
## The app turns the story on; tests leave it off, so stages start in play.
var story := false
## The place's scenery (`props` in the level). Handed to the old place when
## she moves on, so it leaves with it.
var props := PropsScene.new()
var auto_advance := true
var _advance_timer: Tween
var _air_time := 0.0
var _was_grounded := true
## Which stage to load first. Read once in `_ready`; set before `add_child`.
## `Game.new()` alone still starts at 0, so direct test use is unaffected.
var start_stage := 0
## True for a shipped build: hides Reset, turns the gear into settings, and
## turns off the debug-only keys (see `_unhandled_input`). `Game.new()` alone
## still defaults to the debug behavior tests rely on.
var release_mode := false
## While false, `_input`, `_unhandled_input`, and `_pointer` do nothing and
## the walker is left exactly where it is. The app clears this to let an
## overlay (the title, the end card) sit above the game without it reacting.
var input_enabled := true
## True only while `_begin_sweep` is loading the next stage's data for the
## transition; `stage_reached` waits for the sweep to finish instead.
var _loading_via_sweep := false

## Saved-progress hook for the tutorial prompts (see the schema in
## core/level_loader.gd). Optional and duck-typed rather than a hard class
## dependency, because the save system does not exist yet:
##   is_prompt_done(id: String) -> bool
##   mark_prompt_done(id: String) -> void
## When null, done prompts are only remembered in `_prompt_done_memory`, for
## this run.
var progress: Object = null
var _prompt_done_memory := {}
## Prompts still waiting to show for the current stage, in order.
var _prompt_queue: Array[Dictionary] = []
## The prompt on, or waiting to return to, the HUD card right now.
var _active_prompt: Dictionary = {}
## The id last handed to `hud.show_prompt`, so a repeat call is a no-op.
var _prompt_shown_id := ""
var _prompt_replay := false
## The tutorial events seen on this stage, for prompts that wait on `after`.
var _stage_events := {}
## The desktop pointer shape the hover last set.
var _cursor := Input.CURSOR_ARROW
## The mouse pointer rests on the glass. A phone never sets it.
var _pointer_on_sheet := false

func _ready() -> void:
	# One game unit is one point of the device's own interface on every
	# platform: 2 pixels on a Retina Mac, 3 on the owner's iPhone. So a size
	# looks the same on the Mac as on the phone (owner, 2026-11-18).
	# ponytail: read once; a window moved to a screen of another scale keeps
	# the first scale until the game starts again.
	get_window().content_scale_factor = maxf(1.0, DisplayServer.screen_get_scale())
	_setup_scene()
	var titles: Array[String] = []
	for path: String in LEVEL_PATHS:
		titles.append(str(Levels.load_level(path).get("title", "Invalid level")))
	hud.configure_levels(titles, 0)
	hud.action_requested.connect(_action)
	hud.play_rect_changed.connect(_fit_camera)
	gesture.action_requested.connect(_gesture_action)
	gesture.hold_progress.connect(hud.set_hold_progress)
	gesture.direct = direct_controls
	tutorial_event.connect(_on_tutorial_event)
	load_level(start_stage)
	_fit_camera(hud.get_play_rect())
	if level.get("prompts", []).is_empty():
		hud.show_hint("Tap to walk. Tap the mirror button to raise the mirror." if direct_controls else "Tap to walk. Hold empty space to create a mirror.")

func _setup_scene() -> void:
	add_child(world)
	add_child(predictor)
	add_child(preview_view)
	add_child(sheet)
	add_child(placement_guide)
	add_child(contact)
	add_child(rings)
	rings.action_requested.connect(_action)
	add_child(bar)
	bar.action_requested.connect(_action)
	sheet.transition_finished.connect(_rotation_finished)
	sheet.pose_changed.connect(func() -> void: rings.set_pose(sheet.global_transform))
	camera.view_changed.connect(_camera_changed)
	camera.motion_finished.connect(_camera_motion_finished)
	predictor.ready_result.connect(_prediction_ready)
	walker.route_finished.connect(_route_finished)
	add_child(sounds)
	add_child(prologue)
	prologue.finished.connect(_on_prologue_finished)
	prologue.cue.connect(_on_prologue_cue)
	sounds.walker = walker
	tutorial_event.connect(sounds.play_event)
	add_child(goal_root)
	add_child(meeting)
	add_child(two_lights)
	two_lights.landed.connect(func(at: Vector3) -> void: ice.ring(at))
	add_child(walker)
	add_child(sweep)
	sweep.finished.connect(_finish_sweep)
	add_child(camera)
	camera.current = true
	camera.near = 0.05
	add_child(trial_lighting)
	ice.camera = camera
	add_child(ice)
	snowfall.camera = camera
	add_child(snowfall)
	add_child(overlay_canvas)
	hud.release_mode = release_mode
	overlay_canvas.add_child(hud)
	overlay_canvas.add_child(resize_controls)
	resize_controls.action_requested.connect(_action)
	resize_controls.is_obstructed = _resize_obstructed
	overlay_canvas.add_child(failure_veil)
	failure_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	failure_veil.color = Color(0.8, 0.67, 0.57, 0)
	# Above the bar and the guides, below the app's title and end card.
	var dark_canvas := CanvasLayer.new()
	dark_canvas.layer = 5
	add_child(dark_canvas)
	dark_canvas.add_child(dark_veil)
	dark_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dark_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dark_veil.color = Color(DARK, 0.0)

## Hides every 2D overlay (the HUD and its prompt or hint card, the resize
## handles, the failure veil, the rotate/tilt rings, and the placement guide)
## without touching game state, so an app-level overlay (the title, the end
## card) can sit above a blank play view. `input_enabled` is a separate flag;
## the app sets both together.
func set_overlay_visible(value: bool) -> void:
	overlay_canvas.visible = value
	rings.set_overlay_visible(value)
	bar.set_overlay_visible(value)
	placement_guide.set_overlay_visible(value)

var _answer_motion: Tween

func load_level(index: int) -> bool:
	if index < 0 or index >= LEVEL_PATHS.size():
		return false
	sweep.cancel()
	if _advance_timer and _advance_timer.is_valid():
		_advance_timer.kill()
	var loaded := Levels.load_level(LEVEL_PATHS[index])
	if loaded.is_empty():
		status = "This level could not be loaded."
		return false
	_cancel_manipulation()
	if _closer_motion and _closer_motion.is_valid():
		_closer_motion.kill()
	camera.closer = 0.0
	_at_ring_for = 0.0
	level = loaded
	_clear_answer()
	level["mirror"] = MirrorRules.normalized(level["mirror"])
	placement_guide.clear()
	level_index = index
	gesture.cancel()
	mirror = level["mirror"].duplicate(true) if level["mirror"]["enabled"] else {"enabled": false}
	preview.clear()
	preview_origin.clear()
	predictor.cancel()
	prediction = {"status": "idle"}
	preview_view.clear()
	history.clear()
	pending.clear()
	_waiting_press = {}
	_undo_waits = false
	_direct_apply = false
	_direct_event = ""
	phase = "play"
	dragging = false
	walker.restore(Geometry.vector(level["start"]), Vector3.ZERO)
	_face_stage()
	_commit_world()
	trial_lighting.set_place(str(level.get("light", "")))
	trial_lighting.set_floor(float(level.get("kill_y", -5.0)), Geometry.total_bounds(world.drawn_solids).position.y)
	ice.height = trial_lighting.floor_height
	sheet.water_level = trial_lighting.floor_height
	world.ice_height = trial_lighting.floor_height
	ice.set_palette(trial_lighting.palette())
	_show_set()
	for child: Node in goal_root.get_children():
		child.free()
	meeting.show_place(level)
	if not level.get("goal_hidden", false) and not meeting.active:
		world.add_ring(goal_root, Geometry.vector(level["goal"]), Color("805534"))
	if props.get_parent() == self:
		props.free()
	props = PropsScene.new()
	add_child(props)
	props.build(level.get("props", []))
	if not level.has("story") and not two_lights.active:
		# The pond round the place, and the garden round the pond, leave with
		# it, like its props.
		props.add_child(PondScenery.build(level["limits"], trial_lighting.floor_height, str(level.get("title", "")), trial_lighting.palette()["haze"]))
		props.add_child(GardenBackdrop.build(level["limits"], Geometry.total_bounds(world.drawn_solids), trial_lighting.floor_height, trial_lighting.palette(), camera, ice))
	prologue.clear()
	if story and level.has("story") and not _prompt_done(PrologueScene.DONE_ID):
		var wake := not _loading_via_sweep
		prologue.begin(level, walker, wake, props)
		if wake:
			phase = "transition"
	status = "Tap a platform to walk. Tap the mirror button to raise the mirror." if direct_controls else "Tap a platform to walk. Hold empty space to create a mirror."
	_build_prompt_queue()
	if not prologue.active:
		# Without the story, or once it has played, prompts waiting for the
		# glimpse show as usual.
		_stage_events["glimpse"] = true
	_refresh()
	_fit_camera(hud.get_play_rect(), true)
	_meet_what_comes()
	if not _loading_via_sweep:
		stage_reached.emit(level_index)
	return true

## The mirror and what comes with it are made ready while the place opens, so
## that the first press does not stop the picture (`FirstLook`).
func _meet_what_comes() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if is_instance_valid(_first_look):
		_first_look.free()
	# The way that a tap draws.
	world.draw_route(PackedVector3Array([walker.position, walker.position + Vector3.RIGHT]))
	if two_lights.active:
		_first_look = FirstLook.meet(self, two_lights.comes_later(walker.character_visual) + [world.path_root], camera)
		world.draw_route(PackedVector3Array())
		return
	var state := _direct_fresh_mirror()
	state["enabled"] = true
	var glass := Sheet.new()
	var marks := Contact.new()
	add_child(glass)
	add_child(marks)
	glass.set_state(state, AABB(), false)
	marks.set_contacts(Geometry.generate(level, state), state, MirrorRules.frame(state))
	world.draw_hidden(Geometry.hidden(level, state))
	_first_look = FirstLook.meet(self, [glass, marks, world.hidden_root, world.path_root], camera)
	world.draw_route(PackedVector3Array())
	_draw_hidden(mirror)
	for part: Node3D in [glass, marks]:
		part.reparent(_first_look)
		part.visible = false

## She stands where the mirror belongs and has not raised it yet.
func _at_ring_with_mirror_down() -> bool:
	return phase == "play" and not mirror.get("enabled", false) and preview.is_empty() and walker.route.is_empty() and meeting.at_a_spot(walker.position)

## A place with a set is drawn by `two_lights`; the stones, the pane, the garden
## and the lights of the other places are put away.
func _show_set() -> void:
	var before := two_lights.active
	two_lights.show_place(level, ice)
	if two_lights.active:
		ice.height = two_lights.height
	if two_lights.active == before:
		return
	var own := not two_lights.active
	sheet.put_away = not own
	for part: Node3D in [world, sheet, contact, placement_guide, snowfall]:
		part.visible = own
	trial_lighting.show_set(not own)
	# Thin iron and silver need the smoother edges; the baked light pays for them.
	get_viewport().msaa_3d = Viewport.MSAA_2X if own else Viewport.MSAA_4X
	if own:
		two_lights.undress(walker.character_visual)

func _physics_process(delta: float) -> void:
	if level.is_empty():
		return
	if not pending.is_empty():
		_execute_pending()
	if _undo_waits and pending.is_empty() and phase != "preview" and settle_frames == 0:
		_undo_waits = false
		undo()
	if _direct_apply and phase == "preview":
		_try_direct_apply()
	if settle_frames > 0:
		settle_frames -= 1
		if settle_frames == 0:
			_refresh()
			_start_prompts()
		walker.paused = true
		return
	walker.paused = phase != "play"
	if phase != "play":
		return
	_find_sure_ground()
	_let_the_glass_come(delta)
	if can_edit() != edit_available:
		_refresh()
	_track_fall(delta)
	if prologue.reach(walker.position):
		walker.stop()
		phase = "transition"
		_hide_prompt_card()
		_refresh()
		_lean_camera(-0.15)
	elif walker.position.y < float(level["kill_y"]):
		_fail()
	elif not level.get("is_test", false) and not prologue.active and (meeting.met(mirror, walker.position) if meeting.active else walker.position.distance_to(Geometry.vector(level["goal"])) < 0.22):
		phase = "complete"
		walker.stop()
		tutorial_event.emit("goal")
		if meeting.active and walker.character_visual != null:
			# She holds her hand up to the glass, and so does her sister.
			walker.character_visual.play_action("Reach")
			if MirrorRules.has_stands(mirror):
				_come_closer(meeting.goal + Vector3.UP * 0.7)
		var is_final := _next_index() < 0
		status = "The end of the tutorial so far." if is_final else "A new way through. You reached the goal."
		if is_final:
			tutorial_finished.emit()
		_warm_goal()
		if auto_advance and not is_final:
			phase = "transition"
			_start_advance_pause()
		_refresh()

## A landing counts once the traveller has been airborne for at least 0.3 s,
## so a small step down or a resize settle does not count as a fall.
func _track_fall(delta: float) -> void:
	if walker.grounded:
		if not _was_grounded and _air_time >= 0.3:
			tutorial_event.emit("fall")
			# Her landing shakes the stone: the water round it shows it.
			ice.ring(walker.global_position)
		_air_time = 0.0
	else:
		_air_time += delta
	_was_grounded = walker.grounded

## The goal is where her sister stood a moment ago: the light there warms.
func _warm_goal() -> void:
	var warmth := OmniLight3D.new()
	warmth.light_color = Color("ffc58a")
	warmth.omni_range = 2.2
	warmth.light_energy = 0.0
	warmth.position = Geometry.vector(level["goal"]) + Vector3.UP * 0.6
	goal_root.add_child(warmth)
	create_tween().tween_property(warmth, "light_energy", 1.6, ADVANCE_PAUSE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

## A story beat has ended: she has woken, or the glimpse has passed.
func _on_prologue_finished() -> void:
	if not prologue.active:
		_mark_prompt_done(PrologueScene.DONE_ID)
		tutorial_event.emit("glimpse")
	phase = "play"
	_lean_camera(0.0)
	_refresh()
	_start_prompts()

## The story asks for a sound.
func _on_prologue_cue(name: String) -> void:
	match name:
		"pane": sounds.play("create", -8.0)
		"fade": sounds.play("remove", -10.0)
		"glimpse": sounds.play("create", -3.0)

## The name written on the world as she arrives; a place can go unnamed.
func stage_title() -> String:
	return "" if level.get("untitled", false) else str(level.get("title", ""))

## Leans the camera in (negative) or back to the stage view (0), for a story
## beat that wants to be seen closer.
func _lean_camera(afar: float) -> void:
	var start := camera.afar
	Motion.blend(self, func(weight: float) -> void:
		camera.afar = lerpf(start, afar, weight)
		camera.refresh(), "transition")

## Where the two are small in the picture, the view comes to them as they meet.
var _closer_motion: Tween
func _come_closer(to: Vector3) -> void:
	camera.closer_to = to
	_closer_motion = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_closer_motion.tween_method(func(weight: float) -> void:
		camera.closer = weight
		camera.refresh(), 0.0, 1.0, CLOSER_SECONDS)
const CLOSER_SECONDS := 4.2

## At the start of a stage she looks the stage's starting way, so a mirror
## that is raised before she walks stands across that way. She turns to it
## when she arrives from the stage before.
func _face_stage() -> void:
	var visual := walker.character_visual
	var way := MirrorRules.normal(level["mirror"])
	if visual == null or Vector2(way.x, way.z).length() < 0.5:
		return
	var turn := visual.rotation.y + angle_difference(visual.rotation.y, atan2(way.x, way.z))
	if _loading_via_sweep:
		create_tween().tween_property(visual, "rotation:y", turn, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		visual.rotation.y = turn

func _start_advance_pause() -> void:
	walker.stop()
	walker.paused = true
	if _advance_timer and _advance_timer.is_valid():
		_advance_timer.kill()
	_advance_timer = create_tween()
	_advance_timer.tween_interval(MEET_PAUSE if meeting.active else ADVANCE_PAUSE)
	_advance_timer.tween_callback(_begin_sweep)

## From a drawn place the way on is light: the morning fills the picture, and in
## it the place changes. (The blocks of the other places grow; a drawn one cannot.)
func _pass_through_light() -> void:
	phase = "transition"
	dark_veil.color = Color(MORNING, 0.0)
	_advance_timer = create_tween()
	_advance_timer.tween_property(dark_veil, "color:a", 1.0, LIGHT_COMES).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_advance_timer.tween_callback(func() -> void:
		# Loading a place ends the step that waits; this one goes on by itself.
		_advance_timer = null
		load_level(_next_index())
		var goes := create_tween()
		goes.tween_interval(0.15)
		goes.tween_property(dark_veil, "color:a", 0.0, LIGHT_GOES).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		goes.tween_callback(func() -> void: dark_veil.color = Color(DARK, 0.0)))

func _begin_sweep() -> void:
	if two_lights.active:
		_pass_through_light()
		return
	var old_solids: Array[Dictionary] = []
	for solid: Dictionary in solids:
		old_solids.append(solid.duplicate(true))
	var old_start := Geometry.vector(level["start"])
	var old_goal := Geometry.vector(level["goal"])
	var old_framing := Geometry.total_bounds(old_solids).grow(0.3)
	var old_props := props
	remove_child(old_props)
	_loading_via_sweep = true
	load_level(_next_index())
	_loading_via_sweep = false
	phase = "transition"
	walker.paused = true
	var shift := Geometry.vector(level["start"]) - old_goal
	# The new place grows out from where she stands, along the way she came.
	var heading := old_goal - old_start
	var across := Vector3.RIGHT if absf(heading.x) >= absf(heading.z) else Vector3.BACK
	world.reveal_from(Plane(across, Geometry.vector(level["start"])), true)
	world.draw_world(world.drawn_solids)
	hud.show_stage_title(stage_title())
	camera.fit(AABB(old_framing.position + shift, old_framing.size), hud.get_camera_rect(), true)
	sounds.play("sweep")
	sweep.start(old_solids, Geometry.total_bounds(world.drawn_solids), shift, old_start, old_goal,
		Geometry.vector(level["goal"]), world, goal_root, sheet, contact)
	sweep.carry(old_props)
	# The camera travels with her from the old place to the new one.
	camera.travel_verb = "transition"
	_fit_camera(hud.get_play_rect())

func _finish_sweep() -> void:
	phase = "play"
	_refresh()
	_fit_camera(hud.get_play_rect())
	_start_prompts()
	stage_reached.emit(level_index)

func request_walk(target: Vector3) -> bool:
	if phase != "play" or settle_frames > 0 or not pending.is_empty():
		return false
	var route := navigation.route(walker.position, _walk_target(target))
	if route.is_empty():
		status = "There is no connected path to that point."
		tutorial_event.emit("no_path")
		_refresh()
		return false
	route = _through_the_glass(route)
	history.append(_snapshot())
	walker.route = route
	world.draw_route(route)
	world.draw_hover(PackedVector3Array())
	status = "Walking."
	_refresh()
	tutorial_event.emit("walk")
	return true

## A way that goes past a standing mirror goes through its glass, not by its
## frame.
func _through_the_glass(route: PackedVector3Array) -> PackedVector3Array:
	if not MirrorRules.has_stands(mirror) or not mirror.get("enabled", false):
		return route
	var glass := Plane(MirrorRules.normal(mirror), mirror["pivot"])
	for index: int in route.size() - 1:
		var at: Variant = glass.intersects_segment(route[index], route[index + 1])
		if at == null or (at as Vector3).distance_to(mirror["pivot"]) > 1.2:
			continue
		var there := navigation.route(route[0], mirror["pivot"])
		var on := navigation.route(mirror["pivot"], route[-1])
		if there.is_empty() or on.is_empty():
			return route
		on.remove_at(0)
		there.append_array(on)
		return there
	return route

func advance_level() -> bool:
	if not _can_advance():
		return false
	return load_level(_next_index())

func _can_advance() -> bool:
	return phase == "complete" and pending.is_empty() and _next_index() >= 0

## The place after this one in its own play order, or -1 after the last.
func _next_index() -> int:
	var drawn := DRAWN_PATHS.find(LEVEL_PATHS[level_index])
	if drawn >= 0:
		return LEVEL_PATHS.find(DRAWN_PATHS[(drawn + 1) % DRAWN_PATHS.size()])
	var order := MEET_PATHS if LEVEL_PATHS[level_index] in MEET_PATHS else PUZZLE_PATHS
	var at := order.find(LEVEL_PATHS[level_index])
	return LEVEL_PATHS.find(order[at + 1]) if at >= 0 and at + 1 < order.size() else -1

## A press on the world during a settle: where it went down and where it is
## now, its pointer, whether it took the glass, and whether it was let go.
var _waiting_press: Dictionary = {}
## An Undo asked for while a change applies: it runs right after.
var _undo_waits := false
## The key of TURN_KEYS that is held.
var _turn_key := KEY_NONE

func can_edit() -> bool:
	if phase not in ["play", "complete"] or not pending.is_empty() or settle_frames > 0:
		return false
	return not standing_only or (walker.route.is_empty() and walker.is_on_floor() and walker.velocity.length() < 0.05)

func begin_preview() -> void:
	# Keyboard and debug entry use fresh level defaults when no mirror exists.
	if mirror.get("enabled", false):
		edit_mirror()
	else:
		_open_preview(_new_mirror(level["mirror"]["pivot"]))

func create_mirror(point: Vector2) -> void:
	if mirror.get("enabled", false) or not can_edit():
		return
	var ray := camera.project_ray_normal(point)
	var origin := camera.project_ray_origin(point)
	if absf(ray.y) < 0.0001:
		return
	var location := origin + ray * ((walker.position.y - origin.y) / ray.y)
	_open_preview(_new_mirror(location))
	if phase == "preview":
		tutorial_event.emit("create")

func _new_mirror(location: Vector3) -> Dictionary:
	var fresh: Dictionary = level["mirror"].duplicate(true)
	location = MirrorRules.snapped_pivot(location, level["limits"])
	fresh["width"] = 3.0
	fresh["height"] = 3.0
	fresh["enabled"] = true
	fresh["pivot"] = location
	fresh["offset"] = location[int(fresh["axis"])]
	return fresh

func edit_mirror() -> void:
	if mirror.get("enabled", false):
		_open_preview(mirror.duplicate(true))

func remove_mirror() -> void:
	change_preview("enabled", false)

## --- Direct controls ----------------------------------------------------
## Each action opens the same preview the classic editor uses, for as long as
## the finger is down, and `_try_direct_apply` commits it on release. So the
## world rules, the prediction, history and Undo are shared with the editor.

func set_direct_controls(value: bool) -> void:
	if value == direct_controls:
		return
	if phase == "preview":
		cancel_preview()
	direct_controls = value
	gesture.direct = value
	# The classic editor has no lowered mirror: a removal forgets the panel.
	if not value and not mirror.get("enabled", false):
		mirror = {"enabled": false}
	_refresh()
	_fit_camera(hud.get_play_rect())

func can_toggle_mirror() -> bool:
	return direct_controls and _mirror_available() and can_edit() and not _manipulating()

## A stage may leave the mirror out, so the first stage teaches only walking
## and turning the view.
func _mirror_available() -> bool:
	return bool(level.get("mirror_available", true))

## The mirror button. Lowering keeps the mirror's place, so raising it again
## puts it back. The first raise of a stage stands it just in front of the
## traveller, across the way she looks (owner, 2026-11-17). Where she meets her
## sister, each raise does that: it is her hand mirror, and she can look back.
func toggle_mirror() -> void:
	if not can_toggle_mirror():
		return
	var proposal: Dictionary
	var event := ""
	if mirror.get("enabled", false):
		proposal = mirror.duplicate(true)
		proposal["enabled"] = false
	else:
		proposal = mirror.duplicate(true) if mirror.has("pivot") and not meeting.active else _direct_fresh_mirror()
		proposal["enabled"] = true
		event = "create"
	# The change follows the pane (owner, 2026-11-12). A new pane rises from
	# its lower edge, and the copy appears from the bottom up in step with the
	# pane's upper edge, while the ground it replaces is cut away from the
	# bottom up. A pane that sinks takes the copy with it from the top down.
	var up: Vector3 = MirrorRules.frame(proposal).y.normalized()
	var middle := up.dot(proposal["pivot"] as Vector3)
	var reach := clampf(float(proposal.get("height", 3.0)), 1.0, 6.0) * 0.5
	world.reveal_along(up, middle - reach, middle + reach, proposal["enabled"], Plane(MirrorRules.normal(proposal), proposal["pivot"]))
	if _open_direct_preview(proposal):
		_direct_apply = true
		_direct_event = event
		# A change that takes her ground, or puts a block on her, waits for the
		# pane's edge to pass her feet. Any other change applies at once.
		var feet := walker.position
		var proposed := Geometry.generate(level, preview)
		if Geometry.supported(feet, solids) and (not Geometry.supported(feet, proposed) or Geometry.embedded(feet, proposed)):
			var passed := clampf(inverse_lerp(middle - reach, middle + reach, up.dot(feet)), 0.0, 1.0)
			_direct_wait = maxf(Motion.time_at("reveal", passed if proposal["enabled"] else 1.0 - passed) - float(APPLY_STEPS) / Engine.physics_ticks_per_second, 0.0)
		# The pane disturbs the water where it rises or sinks.
		if not two_lights.active:
			ice.ring(proposal["pivot"])
		if proposal["enabled"]:
			sheet.rise()
			_hold_up_hand_mirror()
		else:
			sheet.sink()
	else:
		world.cancel_reveal()

## The pane is her hand mirror, grown: she holds it up while it rises.
func _hold_up_hand_mirror() -> void:
	var visual := walker.character_visual
	if visual == null or visual.player == null:
		return
	if two_lights.active and visual.action == "Raise":
		# At the ring she already holds it up: she gives it to its place.
		visual.play_action("Give")
		return
	visual.play_action("Raise")
	var lower := create_tween()
	lower.tween_interval(Motion.duration("reveal"))
	lower.tween_callback(func() -> void:
		if visual.action == "Raise" and not (meeting.active and phase in ["complete", "transition"]):
			visual.play_action("Lower"))

func _direct_fresh_mirror() -> Dictionary:
	var fresh := MirrorRules.normalized(level["mirror"])
	if MirrorRules.has_stands(fresh):
		# It always looks the same way there, and stands where she is nearest.
		fresh["pivot"] = MirrorRules.nearest_stand(fresh, walker.position)
		return MirrorRules.sync(fresh)
	var visual := walker.character_visual
	if visual != null:
		# Her look goes to the nearest ground axis: the copy side faces it.
		var look := Vector3(sin(visual.rotation.y), 0.0, cos(visual.rotation.y))
		fresh = MirrorRules.faced(fresh, Vector3(signf(look.x), 0.0, 0.0) if absf(look.x) >= absf(look.z) else Vector3(0.0, 0.0, signf(look.z)))
	var normal := MirrorRules.normal(fresh)
	var axis := normal.abs().max_axis_index()
	var feet := walker.position
	var pivot := feet
	pivot[axis] = snappedf(feet[axis], 0.5) + 0.5 * signf(normal[axis])
	if meeting.active and feet.distance_to(meeting.spot()) < 0.35:
		# She stands at the half ring: the mirror stands in its cut.
		pivot = meeting.goal
	var stops := MirrorRules.stops(fresh)
	for index: int in 3:
		var limit := MirrorRules.stop_range(index, stops[index], level["limits"])
		pivot[index] = clampf(MirrorRules.nearest_stop(pivot[index], stops[index]), limit.x, limit.y)
	# The pane is 3 by 3 everywhere but in a place that is modelled as a whole.
	fresh["width"] = float(level["mirror"]["width"]) if two_lights.active else 3.0
	fresh["height"] = float(level["mirror"]["height"]) if two_lights.active else 3.0
	fresh["pivot"] = pivot
	return MirrorRules.sync(fresh)

## Opens the short preview a direct action works in: the walker holds still,
## the world shows the proposal, and the landing is predicted. The camera does
## not move, and nothing is committed until `_try_direct_apply`.
func _open_direct_preview(proposal: Dictionary) -> bool:
	if not can_edit() or _manipulating():
		return false
	_direct_apply = false
	_direct_event = ""
	_direct_wait = 0.0
	preview_origin = _snapshot()
	preview = MirrorRules.normalized(proposal)
	edit_mode = "move"
	walker.paused = true
	phase = "preview"
	world.draw_route(PackedVector3Array())
	_update_preview()
	return true

## Commits a finished direct action. An unchanged mirror closes quietly.
## Every other change applies (owner, 2026-11-18): no move is refused and the
## mirror never goes back by itself. What the change does to the traveller
## then happens for real (`_execute_pending`, `_fail`).
func _try_direct_apply() -> void:
	if _manipulating() or sheet.is_transitioning() or not pending.is_empty():
		return
	if MirrorRules.same(preview, mirror):
		cancel_preview()
		return
	if camera.busy:
		return
	if _direct_wait > 0.0:
		_direct_wait -= get_physics_process_delta_time()
		return
	pending = {"action": "apply", "mirror": preview.duplicate(true), "event": _direct_event}
	_direct_apply = false

## The screen drag that slides the mirror one world unit along x, y and z at
## `point`: the axis's screen direction, lengthened where needed so a half
## step takes at least MIN_HALF_STEP.
func _screen_axes(point: Vector3) -> Array[Vector2]:
	var origin := camera.unproject_position(point)
	var result: Array[Vector2] = []
	for direction: Vector3 in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
		var axis := camera.unproject_position(point + direction) - origin
		result.append(axis * maxf(1.0, MIN_HALF_STEP / maxf(axis.length() * 0.5, 0.001)))
	return result

## The mirror's keys: Up and Down slide it along the ground axis that runs
## up and to the right on screen, Left and Right along the other, and Page Up
## and Page Down lift and lower it. Returns whether the key was one of them.
func _nudge_key(keycode: Key) -> bool:
	if keycode not in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_PAGEUP, KEY_PAGEDOWN]:
		return false
	if not mirror.get("enabled", false):
		return true
	var axes := _screen_axes(mirror["pivot"])
	var axis := 1
	var direction := 1.0 if keycode == KEY_PAGEUP else -1.0
	if keycode not in [KEY_PAGEUP, KEY_PAGEDOWN]:
		var wanted: Vector2 = {KEY_UP: Vector2(1, -1), KEY_DOWN: Vector2(-1, 1), KEY_RIGHT: Vector2(1, 1), KEY_LEFT: Vector2(-1, -1)}[keycode]
		axis = 0 if absf(wanted.normalized().dot(axes[0].normalized())) >= absf(wanted.normalized().dot(axes[2].normalized())) else 2
		direction = signf(wanted.dot(axes[axis]))
	nudge_mirror(axis, 0.5 * direction)
	return true

## Slides the raised mirror by about `amount` along one axis, at least to the
## next stop that way, as one direct change.
func nudge_mirror(axis: int, amount: float) -> void:
	if not can_toggle_mirror() or not mirror.get("enabled", false):
		return
	if MirrorRules.has_stands(mirror):
		var next_one := MirrorRules.next_stand(mirror, mirror["pivot"], axis, signf(amount))
		if next_one.is_equal_approx(mirror["pivot"]) or not _open_direct_preview(mirror):
			return
		drag_pivot = mirror["pivot"]
		display_preview = preview.duplicate(true)
		_glide_to(next_one)
		_direct_apply = true
		_direct_event = ""
		return
	var proposal := mirror.duplicate(true)
	var pivot: Vector3 = proposal["pivot"]
	var stop := MirrorRules.stops(proposal)[axis]
	var limit := MirrorRules.stop_range(axis, stop, level["limits"])
	var way := 1 if amount > 0.0 else -1
	var next := MirrorRules.step_from(pivot[axis], way, stop)
	var goal := MirrorRules.nearest_stop(pivot[axis] + amount, stop)
	goal = clampf(maxf(next, goal) if way > 0 else minf(next, goal), limit.x, limit.y)
	# A place that a turn left past the last stop does not go back by itself.
	if (goal - pivot[axis]) * way > 0.0:
		pivot[axis] = goal
	if pivot.is_equal_approx(mirror["pivot"]):
		hud.show_hint("Edge of the placement area.")
		return
	proposal["pivot"] = pivot
	if _open_direct_preview(MirrorRules.sync(proposal)):
		_direct_apply = true
		_direct_event = ""
		tutorial_event.emit("move")
		if amount < 0.0 and axis == 1:
			tutorial_event.emit("lower")

## A slide on the mirror's glass, or the lift knob held. `point` is where the
## finger went down; a slide goes by the finger's travel from there
## (`_drag`), the lift knob by its pushes (`lift_by`).
func _begin_slide(point: Vector2, lift: bool) -> void:
	if not direct_controls or dragging or not mirror.get("enabled", false):
		return
	if not _open_direct_preview(mirror):
		return
	dragging = true
	height_drag = lift
	limit_hint_shown = false
	drag_touch = gesture.pointer
	drag_origin = point
	drag_pivot = preview["pivot"]
	lift_hold = 0
	lift_pushed = drag_pivot.y
	lift_edge = false
	display_target = preview.duplicate(true)
	display_preview = preview.duplicate(true)
	_invalidate_prediction()
	_begin_constellation("height" if lift else "ground", preview)
	_refresh()

## A knob of the bar is held. `point` is where the finger went down. A press
## while the knob's last change still moves joins it: where it goes and its
## speed stay, and the change applies once, at rest (owner, 2026-11-24: "must
## be smooth").
func begin_grip(kind: String, point: Vector2) -> void:
	if kind != "turn":
		if kind == "lift" and lift_joinable():
			_join_settle()
			dragging = true
			lift_pushed = _lift_height()
			lift_edge = false
			_refresh()
			return
		_begin_slide(point, kind == "lift")
		return
	if not direct_controls or pointing or not mirror.get("enabled", false):
		return
	if turn_joinable():
		_join_settle()
		pointing = true
		turn_pushed = aim_selected.duplicate()
		_refresh()
		return
	if not _open_direct_preview(mirror):
		return
	pointing = true
	point_origin = preview.duplicate(true)
	aim_selected = {"yaw": float(point_origin["yaw"]), "pitch": float(point_origin["pitch"])}
	turn_pushed = aim_selected.duplicate()
	aim_ring = "tilt" if MirrorRules.horizontal(preview) else "turn"
	display_target = preview.duplicate(true)
	display_preview = preview.duplicate(true)
	_invalidate_prediction()
	_begin_constellation("aim", preview)
	_refresh()

## The settle of the last change stops, so that a new press continues it.
func _join_settle() -> void:
	if display_motion and display_motion.is_valid():
		display_motion.kill()
	translating_settle = false
	_finish_kind = ""
	turn_finished = Callable()
	_direct_apply = false

## The held lift knob adds `steps` (up is +) to the height the mirror goes
## to, and keeps it going the way `hold` while that is not zero
## (`_hold_lift`). It is the turn knob's `aim_by` for the height.
func lift_by(steps: int, hold: int) -> void:
	if not direct_controls or not dragging or not height_drag:
		return
	var released := lift_hold if hold != lift_hold else 0
	if hold != lift_hold:
		lift_edge = false
	lift_hold = hold
	_release_lift(released)
	if steps != 0:
		lift_edge = false
		lift_brake = LIFT_ACCELERATION
		# Pushes that add up past the edge still go as far as the edge.
		var room := steps
		while room != 0 and not _lift_allowed(_lift_stop(room)):
			room -= signi(steps)
		if room != 0:
			_lift_to(_lift_stop(room))
		if room != steps:
			_lift_edge()
		lift_pushed = _lift_height()

## The stop `count` steps from the height that the held lift knob goes to.
func _lift_stop(count: int) -> float:
	return MirrorRules.step_from(_lift_height(), count, MirrorRules.stops(preview)[1])

## The height the held lift knob goes to.
func _lift_height() -> float:
	return (display_target["pivot"] as Vector3).y

## Sends the mirror to `height`. Past the edge of the placement area it stays
## where it goes (`_lift_edge`). With `tick` false, no haptic tick.
func _lift_to(height: float, tick := true) -> void:
	if not _lift_allowed(height):
		_lift_edge()
		return
	var pivot: Vector3 = preview["pivot"]
	pivot.y = height
	var target := preview.duplicate(true)
	target["pivot"] = pivot
	_follow_target(MirrorRules.sync(target), tick)

## The lift knob pushes against the edge of the placement area: one firm bump
## for the push, and the hint once in a hold.
func _lift_edge() -> void:
	if not lift_edge:
		lift_edge = true
		bar.bump()
	if not limit_hint_shown:
		hud.show_hint("Edge of the placement area.")
		limit_hint_shown = true

## The held turn knob asks for a turn and a tilt. Each goes to its nearest
## step of 45 degrees. Both go all the way round (owner, 2026-11-25: "the
## tilting of the mirror should be full 360"): a tilt past the sky rolls the
## pane on about its own level axis, so it then faces back. With `tick`
## false, a held knob gives no haptic tick for the change.
func aim_to(yaw: float, pitch: float, tick := true) -> void:
	if not direct_controls or not pointing or not is_finite(yaw) or not is_finite(pitch):
		return
	aim_selected["yaw"] = Targets.step(yaw, aim_selected["yaw"], Bar.AIM_STEP)
	aim_selected["pitch"] = Targets.step(pitch, aim_selected["pitch"], Bar.AIM_STEP)
	var target := point_origin.duplicate(true)
	target["yaw"] = aim_selected["yaw"]
	target["pitch"] = aim_selected["pitch"]
	_follow_target(MirrorRules.sync(target), tick)

## The held turn knob adds `steps` (x turn, right is +; y tilt, down is +) to
## the facing the mirror goes to, and keeps it going the way `hold` while
## that is not zero (`_hold_turn`). A push up or down shows the tilt ring,
## a push to the side the level ring (`aim_ring`).
func aim_by(steps: Vector2i, hold: Vector2i) -> void:
	if not direct_controls or not pointing:
		return
	var released := Vector2i(turn_hold.x if hold.x != turn_hold.x else 0, turn_hold.y if hold.y != turn_hold.y else 0)
	turn_hold = hold
	var way := steps + hold
	if way.y != 0:
		aim_ring = "tilt"
	elif way.x != 0:
		aim_ring = "turn"
	_release_hold(released)
	if steps != Vector2i.ZERO:
		for index: int in 2:
			if steps[index] != 0:
				turn_brake[index] = TURN_ACCELERATION
		aim_to(float(aim_selected["yaw"]) + steps.x * Bar.AIM_STEP, float(aim_selected["pitch"]) + steps.y * Bar.AIM_STEP)
		turn_pushed = aim_selected.duplicate()

## A held push of the turn knob ended (the way of each axis in `released`):
## the thumb came back, or lifted. The mirror stops on the facing it turns to
## now, and starts no other step that the hold added (owner, 2026-11-25:
## "Overshoot on release"). It never stops short of what the pushes asked
## for. It brakes as hard as that stop needs, between TURN_ACCELERATION and
## TURN_STOP; a facing nearer than one frame of travel stops it at once.
func _release_hold(released: Vector2i) -> void:
	if released == Vector2i.ZERO or display_preview.is_empty():
		return
	var aim := aim_selected.duplicate()
	for index: int in 2:
		var way := released[index]
		if way == 0:
			continue
		var key: String = ["yaw", "pitch"][index]
		# Measured along the way of the push, so that the next facing is up.
		var shown := float(display_preview[key]) * way
		var farthest := float(aim_selected[key]) * way
		var next := ceilf(shown / Bar.AIM_STEP - 0.001) * Bar.AIM_STEP
		var stop := clampf(next, minf(float(turn_pushed[key]) * way, farthest), farthest)
		aim[key] = stop * way
		var speed := turn_speed[index] * way
		if speed > 0.0 and stop - shown > 0.0001:
			turn_brake[index] = clampf(speed * speed / (2.0 * (stop - shown)), TURN_ACCELERATION, TURN_STOP)
	# No tick: a tick is a new step.
	aim_to(float(aim["yaw"]), float(aim["pitch"]), false)

## While a push of the turn knob holds, the mirror keeps going: the next step
## is added when what is left of the turn is no more than the mirror needs to
## stop from its full speed, so it never slows down. A mirror that still
## turns the other way first comes to its facing, so a push held against the
## turn does not add a step in each frame. When the push ends, the mirror
## stops on the facing it goes to, the nearest it can reach smoothly.
func _hold_turn(delta: float) -> void:
	var lead := TURN_SPEED * TURN_SPEED / (2.0 * TURN_ACCELERATION) + TURN_SPEED * delta
	var steps := Vector2i.ZERO
	for index: int in 2:
		var key: String = ["yaw", "pitch"][index]
		var way := turn_hold[index]
		if way != 0 and turn_speed[index] * way >= 0.0 and (float(aim_selected[key]) - float(display_preview[key])) * way <= lead:
			steps[index] = way
	if steps != Vector2i.ZERO:
		aim_to(float(aim_selected["yaw"]) + steps.x * Bar.AIM_STEP, float(aim_selected["pitch"]) + steps.y * Bar.AIM_STEP)

## A held push of the lift knob ended, as `_release_hold` for the turn: the
## mirror stops on the step it goes to now, never short of what the pushes
## asked for, and brakes as hard as that stop needs, up to LIFT_STOP.
func _release_lift(released: int) -> void:
	if released == 0 or display_preview.is_empty():
		return
	# Measured along the way of the push, so that the next step is up.
	var shown := (display_preview["pivot"] as Vector3).y * released
	var farthest := _lift_height() * released
	var grid := MirrorRules.stops(preview)[1]
	var next := MirrorRules.nearest_stop(shown * released, grid)
	if next * released < shown - 0.001:
		next = MirrorRules.step_from(next, released, grid)
	var stop := clampf(next * released, minf(lift_pushed * released, farthest), farthest)
	var speed := lift_speed * released
	if speed > 0.0 and stop - shown > 0.0001:
		lift_brake = clampf(speed * speed / (2.0 * (stop - shown)), LIFT_ACCELERATION, LIFT_STOP)
	# No tick: a tick is a new step.
	_lift_to(stop * released, false)

## While a push of the lift knob holds, the mirror keeps going, as
## `_hold_turn` for the turn. At the edge of the placement area it stops on
## the last step, and the bump comes when it is there.
func _hold_lift(delta: float) -> void:
	var lead := LIFT_SPEED * LIFT_SPEED / (2.0 * LIFT_ACCELERATION) + LIFT_SPEED * delta
	var left := (_lift_height() - (display_preview["pivot"] as Vector3).y) * lift_hold
	var next := _lift_stop(lift_hold)
	if lift_speed * lift_hold >= 0.0 and left <= lead and (left <= 0.001 or _lift_allowed(next)):
		_lift_to(next)

## Whether the mirror can go to `height`: it is inside the placement area.
func _lift_allowed(height: float) -> bool:
	return height > float(level["limits"]["min"][1]) - 0.001 and height < float(level["limits"]["max"][1]) + 0.001

## Whether a press of the lift knob now joins the last lift, as
## `turn_joinable` for the turn.
func lift_joinable() -> bool:
	return direct_controls and translating_settle and _finish_kind == "move" and height_drag and pending.is_empty() and not camera.busy

## Whether a press of the turn knob now joins the last turn: it was let go,
## and it has not yet come to rest and applied.
func turn_joinable() -> bool:
	return direct_controls and translating_settle and _finish_kind == "point" and pending.is_empty() and not camera.busy

## The held knob is let go: the change applies.
func end_grip(kind: String) -> void:
	if not direct_controls or cancelling_gesture:
		return
	if kind == "turn":
		if not pointing:
			return
		_release_hold(turn_hold)
		pointing = false
		turn_hold = Vector2i.ZERO
		translating_settle = true
		_finish_kind = "point"
		_animate_display(display_target, 0.10, _translation_finished)
	elif dragging:
		if height_drag:
			_release_lift(lift_hold)
			lift_hold = 0
		_finish_drag()
	else:
		return
	_direct_apply = true
	_direct_event = ""

func _update_bar() -> void:
	if level.is_empty():
		return
	# The bar stays through a fall: the dark covers it and it is back at once.
	bar.shown = direct_controls and _mirror_available() and phase != "transition"
	bar.rests = MirrorRules.has_stands(level["mirror"]) and mirror.get("enabled", false) and walker.route.is_empty() and meeting.at_ring(walker.position)
	bar.centre = hud.get_bar_centre()
	if bar.shown:
		var half := Vector2(Bar.BUTTON + 6.0, Bar.HALF_HEIGHT)
		hud.clear_bar(Rect2(bar.centre - half, half * 2.0))
	bar.can_toggle = can_toggle_mirror()
	bar.can_undo = not history.is_empty()
	var shown_state := _display_state()
	bar.plain = level["mirror"].has("stands")
	bar.slide_to = Vector2.INF
	if shown_state.has("pivot"):
		bar.glass_point = camera.unproject_position(shown_state["pivot"])
		if bar.plain:
			# The finger goes from the glass to the next place where it can stand.
			var middle := Vector3.UP * 0.7
			bar.glass_point = camera.unproject_position(shown_state["pivot"] + middle)
			for way: PackedVector3Array in MirrorRules.ways(shown_state):
				for end: int in 2:
					if way[end].distance_to(shown_state["pivot"]) < 0.3:
						bar.slide_to = camera.unproject_position(way[1 - end] + middle)
	bar.set_state(shown_state, direct_controls and phase != "transition", not can_edit() or _manipulating() or camera.busy,
		"turn" if turn_joinable() else "lift" if lift_joinable() else "")
	bar.update_view(camera)

func _open_preview(proposal: Dictionary) -> void:
	if not can_edit():
		return
	preview_origin = _snapshot()
	preview = MirrorRules.normalized(proposal)
	edit_mode = "move"
	walker.paused = true
	phase = "preview"
	world.draw_route(PackedVector3Array())
	_update_preview()
	_fit_camera(hud.get_play_rect())
	rings.choose_edge_ends()
	hud.show_hint("Drag to move. Use the height arrow to lift. Tap to place.")

func change_preview(key: String, value: Variant) -> void:
	if phase != "preview" or not pending.is_empty() or _manipulating():
		return
	var previous := preview.duplicate(true)
	if key not in ["axis", "source", "offset", "enabled", "width", "height"]:
		return
	if key in ["width", "height"]:
		_resize_to(key, float(value))
		return
	if key == "axis":
		if int(value) not in [0, 1, 2]:
			return
		for field: String in ["yaw", "pitch", "frame_up", "source_sign"]:
			preview.erase(field)
		preview["axis"] = int(value)
		preview = MirrorRules.normalized(preview)
	elif key == "source":
		if int(value) != int(preview["source"]):
			preview = MirrorRules.reversed(preview)
	elif key == "offset":
		var axis: int = preview["axis"]
		var pivot: Vector3 = preview["pivot"]
		pivot[axis] = float(value)
		preview["pivot"] = MirrorRules.snapped_pivot(pivot, level["limits"])
		preview = MirrorRules.sync(preview)
	else:
		preview[key] = value
	if preview != previous:
		_update_preview()
		_fit_camera(hud.get_play_rect())

func _manipulating() -> bool:
	return dragging or resizing or translating_settle or pointing or rotation_active or not rotation_queue.is_empty() or not rotation_target.is_empty()

func set_edit_mode(mode: String) -> void:
	if mode not in ["move", "rotate", "resize"] or phase != "preview" or _mode_busy():
		return
	edit_mode = mode
	_refresh()
	_fit_camera(hud.get_play_rect())
	_refresh()
	hud.show_hint(mode.capitalize())

func _mode_busy() -> bool:
	return _manipulating() or gesture.active or not pending.is_empty() or prediction["status"] == "pending" or camera.busy

func _follow_target(target: Dictionary, tick := true) -> void:
	if target == display_target:
		return
	# A held knob, or a slide on the glass.
	var held := bar.is_active() or (direct_controls and dragging)
	if held and tick:
		bar.tick()
	_animate_display(target, KNOB_FOLLOW_SECONDS if held else 0.10)

func _animate_display(target: Dictionary, seconds: float, finished := Callable(), ease_ := Tween.EASE_OUT) -> void:
	if display_motion and display_motion.is_valid():
		display_motion.kill()
	var initial := _display_state().duplicate(true)
	display_target = target.duplicate(true)
	display_preview = initial
	# With the direct controls, a turn or a tilt, a change of the lift knob,
	# or the end of one that still moves, goes by the heavy motion of
	# `_turn_display`. It does not change the size, nor the place on the
	# ground. The ring of the classic editor follows its pointer at once.
	var lifted := height_drag and (lift_speed != 0.0 or not is_equal_approx((initial["pivot"] as Vector3).y, (target["pivot"] as Vector3).y))
	turning = direct_controls and (turn_speed != Vector2.ZERO or not is_equal_approx(float(initial["yaw"]), float(target["yaw"])) \
		or not is_equal_approx(float(initial["pitch"]), float(target["pitch"])) or lifted)
	if turning:
		turn_finished = finished
		return
	display_motion = create_tween().set_trans(Tween.TRANS_SINE).set_ease(ease_)
	display_motion.tween_method(func(weight: float) -> void:
		display_preview = Targets.interpolate(initial, target, weight)
		display_basis = MirrorRules.frame(display_preview)
		_update_preview(), 0.0, 1.0, seconds)
	if finished.is_valid():
		display_motion.tween_callback(finished)

## Moves the shown yaw and pitch, and the height of the lift knob, toward the
## display target by the heavy motion (`_heavy_step`).
func _turn_display(delta: float) -> void:
	# A held push also starts a mirror at rest again, after it came back from
	# a turn the other way.
	if not display_target.is_empty() and not display_preview.is_empty():
		if pointing and turn_hold != Vector2i.ZERO:
			_hold_turn(delta)
		if dragging and height_drag and lift_hold != 0:
			_hold_lift(delta)
	if not turning:
		return
	if display_target.is_empty() or display_preview.is_empty():
		turning = false
		turn_speed = Vector2.ZERO
		turn_brake = Vector2(TURN_ACCELERATION, TURN_ACCELERATION)
		lift_speed = 0.0
		lift_brake = LIFT_ACCELERATION
		return
	var shown := display_target.duplicate(true)
	var resting := true
	for index: int in 2:
		var key: String = ["yaw", "pitch"][index]
		var step := _heavy_step(float(display_preview[key]), float(display_target[key]), turn_speed[index],
			TURN_SPEED, TURN_ACCELERATION, turn_brake[index], delta)
		shown[key] = step.x
		turn_speed[index] = step.y
		resting = resting and step.z == 0.0
	if height_drag:
		var pivot: Vector3 = shown["pivot"]
		var step := _heavy_step((display_preview["pivot"] as Vector3).y, pivot.y, lift_speed, LIFT_SPEED, LIFT_ACCELERATION, lift_brake, delta)
		pivot.y = step.x
		shown["pivot"] = pivot
		lift_speed = step.y
		resting = resting and step.z == 0.0
	display_preview = MirrorRules.sync(shown)
	display_basis = MirrorRules.frame(display_preview)
	_update_preview()
	if resting:
		turning = false
		turn_brake = Vector2(TURN_ACCELERATION, TURN_ACCELERATION)
		lift_brake = LIFT_ACCELERATION
		var finished := turn_finished
		turn_finished = Callable()
		if finished.is_valid():
			finished.call()

## One frame of the heavy motion on one axis: `value` goes toward `target`.
## Its speed changes by at most `acceleration`, or by `brake` while it slows;
## it is never more than `top`, nor more than lets it stop on the target, so
## a motion that changes way first slows, then comes back. Returns the new
## value, the new speed, and 1 while it still moves (0 when it arrives).
static func _heavy_step(value: float, target: float, speed: float, top: float, acceleration: float, brake: float, delta: float) -> Vector3:
	var left := target - value
	var wanted := signf(left) * minf(top, sqrt(2.0 * brake * absf(left)))
	var braking := absf(wanted) < absf(speed) and signf(wanted) == signf(speed)
	speed = move_toward(speed, wanted, (brake if braking else acceleration) * delta)
	if is_zero_approx(left) or (signf(speed) == signf(left) and absf(left) <= absf(speed) * delta):
		# It arrives this frame, mostly at a speed too low to see the stop.
		# After a release just before a step it stops here firmly.
		return Vector3(target, 0.0, 0.0)
	return Vector3(value + speed * delta, speed, 1.0)

func _invalidate_prediction() -> void:
	predictor.cancel()
	prediction_revision = -1
	prediction = {"status": "pending"}
	preview_view.clear()

func rotate_mirror(direction: int) -> void:
	_queue_rotation("turn", direction)

func tilt_mirror(direction := 1) -> void:
	_queue_rotation("tilt", direction)

func _queue_rotation(kind: String, direction: int) -> void:
	if phase != "preview" or not pending.is_empty() or dragging or resizing or translating_settle or camera.busy or not preview["enabled"]:
		return
	if rotation_active:
		return
	rotation_queue.append({"kind": kind, "direction": signi(direction)})
	_invalidate_prediction()
	_advance_rotation()

func _advance_rotation() -> void:
	if not rotation_target.is_empty() or rotation_active:
		return
	while not rotation_queue.is_empty():
		var step: Dictionary = rotation_queue.pop_front()
		if step["kind"] == "turn" and MirrorRules.horizontal(preview):
			continue
		_start_rotation({"kind": step["kind"], "axis": Vector3.UP if step["kind"] == "turn" else MirrorRules.frame(preview).x})
		rotation_active = false
		_settle_rotation(float(step["direction"]) * PI * 0.5)
		return
	if phase == "preview":
		_update_preview()
		_fit_camera(hud.get_play_rect())

func _start_rotation(value: Dictionary) -> void:
	rotation_origin = MirrorRules.normalized(preview)
	rotation_axis = value["axis"]
	rotation_kind = str(value.get("kind", "turn" if rotation_axis.is_equal_approx(Vector3.UP) else "tilt"))
	rotation_angle = 0.0
	var key := "yaw" if rotation_kind == "turn" else "pitch"
	rotation_selected_angle = snappedf(float(rotation_origin[key]), deg_to_rad(angle_snap)) if angle_snap > 0 else float(rotation_origin[key])
	display_target = preview.duplicate(true)
	rotation_active = true
	if rings.is_active():
		_begin_constellation(rotation_kind, rotation_origin)
	rotation_display = true
	display_basis = MirrorRules.frame(preview)
	_invalidate_prediction()
	_refresh()

func _set_rotation_angle(angle: float) -> void:
	if rotation_origin.is_empty() or not is_finite(angle):
		return
	rotation_angle = angle
	var key := "yaw" if rotation_kind == "turn" else "pitch"
	var origin := float(rotation_origin[key])
	rotation_selected_angle = Targets.step(origin + angle, rotation_selected_angle, deg_to_rad(angle_snap))
	_follow_target(MirrorRules.rotated(rotation_origin, rotation_kind, rotation_selected_angle - origin))

func _finish_rotation_drag() -> void:
	rotation_active = false
	if not cancelling_gesture and not rotation_origin.is_empty():
		var key := "yaw" if rotation_kind == "turn" else "pitch"
		var target := float(display_target.get(key, preview[key]))
		_settle_rotation(target - float(rotation_origin[key]))

func _settle_rotation(target_angle: float) -> void:
	rotation_target = MirrorRules.rotated(rotation_origin, rotation_kind, target_angle)
	_animate_display(rotation_target, 0.10, _rotation_finished)

func _rotation_finished() -> void:
	if rotation_target.is_empty() or phase != "preview":
		return
	var turned := rotation_kind == "turn" and not is_equal_approx(float(rotation_target.get("yaw", 0.0)), float(rotation_origin.get("yaw", 0.0)))
	preview = rotation_target
	display_target.clear()
	display_preview.clear()
	rotation_target = {}
	rotation_origin.clear()
	rotation_display = false
	if not rotation_queue.is_empty():
		_advance_rotation()
	else:
		_update_preview()
		_fit_camera(hud.get_play_rect())
	if turned:
		tutorial_event.emit("turn")

## `keep_waiting` leaves a knob of the bar that is held but has not
## started its change: the end of the last change must not drop it.
func _cancel_manipulation(keep_waiting := false) -> void:
	# A held change that is cancelled loses its sign at once. A sign that is
	# only fading out after its change, as when the change applies, keeps
	# fading.
	if guide_kind.is_empty() and not guide_preview_enabled:
		placement_guide.finish()
	else:
		_clear_constellation()
	guide_preview_enabled = false
	cancelling_gesture = true
	if display_motion and display_motion.is_valid():
		display_motion.kill()
	turning = false
	turn_speed = Vector2.ZERO
	turn_brake = Vector2(TURN_ACCELERATION, TURN_ACCELERATION)
	turn_finished = Callable()
	turn_hold = Vector2i.ZERO
	lift_speed = 0.0
	lift_brake = LIFT_ACCELERATION
	lift_hold = 0
	display_target.clear()
	gesture.cancel()
	if rings.is_inside_tree():
		rings.cancel()
	if bar.is_inside_tree():
		bar.cancel(keep_waiting)
	pointing = false
	point_origin.clear()
	if resize_controls.is_inside_tree():
		resize_controls.cancel()
	resizing = false
	resize_origin.clear()
	dragging = false
	height_drag = false
	translating_settle = false
	rotation_active = false
	rotation_display = false
	rotation_origin.clear()
	rotation_queue.clear()
	rotation_target.clear()
	display_preview.clear()
	if sheet.is_inside_tree():
		sheet.cancel_transition()
	cancelling_gesture = false

func apply_preview() -> bool:
	if phase != "preview" or not pending.is_empty() or _manipulating() or sheet.is_transitioning() or camera.busy:
		return false
	if prediction["status"] in ["pending", "idle", "unresolved"]:
		return false
	if prediction["status"] == "blocked":
		status = "A solid wall would occupy this position. Move the mirror or cancel."
		_refresh()
		return false
	pending = {"action": "apply", "mirror": preview.duplicate(true)}
	return true

func cancel_preview() -> void:
	if phase != "preview" or not pending.is_empty():
		return
	_direct_apply = false
	_cancel_manipulation(true)
	preview.clear()
	predictor.cancel()
	prediction = {"status": "idle"}
	preview_view.clear()
	phase = "complete" if preview_origin.get("complete", false) else "play"
	walker.restore(preview_origin["position"], preview_origin["velocity"])
	walker.route = preview_origin["route"].duplicate()
	walker.paused = phase != "play"
	world.draw_world(solids)
	_draw_hidden(mirror)
	world.draw_route(walker.route)
	status = "Walking." if not walker.route.is_empty() else "Preview cancelled."
	dragging = false
	_refresh()
	_fit_camera(hud.get_play_rect())

## Drops the change in progress, with all that waits for its end.
func _abandon_change() -> void:
	bar.drop_waiting()
	_waiting_press = {}
	cancel_preview()

func undo() -> bool:
	if direct_controls and phase == "preview" and _manipulating():
		# The change that the player holds, or that still settles, is the last
		# one: only it goes.
		_abandon_change()
		return true
	if direct_controls and (phase == "preview" or not pending.is_empty()):
		_undo_waits = phase != "transition"
		return _undo_waits
	if history.is_empty() or not pending.is_empty() or phase == "transition":
		return false
	pending = {"action": "undo", "snapshot": history.pop_back()}
	walker.paused = true
	return true

func _snapshot() -> Dictionary:
	return {"mirror": mirror.duplicate(true), "position": walker.position,
		"velocity": walker.velocity, "route": walker.route.duplicate(), "complete": phase == "complete",
		"grounded": walker.grounded}

## Forgets the changes made while she fell, so that the way back from a fall
## ends where she last stood, not in the air.
func _drop_airborne_history() -> void:
	while history.size() > 1:
		var last: Dictionary = history.back()
		if last["grounded"] or Geometry.supported(last["position"], Geometry.generate(level, last["mirror"])):
			return
		history.pop_back()

func _execute_pending() -> void:
	_cancel_manipulation(true)
	var command := pending
	pending = {}
	_direct_apply = false
	if command["action"] == "apply":
		history.append(preview_origin.duplicate(true))
		var applied: Dictionary = command["mirror"]
		# A lowered direct mirror keeps its place for the next raise.
		mirror = applied if applied["enabled"] or direct_controls else {"enabled": false}
		# She keeps her place in the world (owner, 2026-11-19: no riding).
		walker.restore(preview_origin["position"], preview_origin["velocity"])
		phase = "play"
		status = "Mirror changed. Find your next path."
		var event := str(command.get("event", ""))
		tutorial_event.emit(event if not event.is_empty() else ("confirm" if applied["enabled"] else "remove"))
	else:
		var snapshot: Dictionary = command["snapshot"]
		mirror = snapshot["mirror"]
		walker.restore(snapshot["position"], snapshot["velocity"])
		phase = "complete" if snapshot["complete"] else "play"
		status = "Last action undone."
	preview.clear()
	preview_origin.clear()
	predictor.cancel()
	prediction = {"status": "idle"}
	preview_view.clear()
	var could_reach: bool = level.get("answer", false) and _goal_in_reach()
	_commit_world()
	# Every direct change applies. One that puts a block on her ends as a fall
	# off the world does: the stage goes dark and the change is taken back.
	if command["action"] == "apply" and direct_controls and Geometry.embedded(walker.position, solids):
		_fail()
	elif command["action"] == "apply":
		_answer(could_reach)
	dragging = false
	_refresh()
	_fit_camera(hud.get_play_rect())

## The place answers when the player's change opens a way to the goal: a ring
## of light goes out from the mirror over the stones and the goal warms. Only
## a stage that asks for it (`answer`) does this.
func _answer(could_reach: bool) -> void:
	if could_reach or not level.get("answer", false):
		return
	var asked := solids
	while not navigation.ready():
		await get_tree().process_frame
		if not is_same(asked, solids):
			return
	if not _goal_in_reach():
		return
	sounds.play("goal", -8.0, 0.75)
	var centre: Vector3 = mirror["pivot"]
	if _answer_motion and _answer_motion.is_valid():
		_answer_motion.kill()
	_answer_motion = create_tween()
	_answer_motion.tween_method(func(radius: float) -> void:
		RenderingServer.global_shader_parameter_set(&"answer_wave", Vector4(centre.x, centre.y, centre.z, radius)), 0.01, 6.0, ANSWER_SECONDS)
	_answer_motion.tween_callback(_clear_answer)
	var warmth := OmniLight3D.new()
	warmth.light_color = Color("ffc58a")
	warmth.omni_range = 2.2
	warmth.light_energy = 0.0
	warmth.position = Geometry.vector(level["goal"]) + Vector3.UP * 0.6
	goal_root.add_child(warmth)
	var glow := warmth.create_tween().set_trans(Tween.TRANS_SINE)
	glow.tween_property(warmth, "light_energy", 1.4, 0.5).set_delay(ANSWER_SECONDS * 0.4)
	glow.tween_property(warmth, "light_energy", 0.0, 1.2)
	glow.tween_callback(warmth.queue_free)

func _clear_answer() -> void:
	if _answer_motion and _answer_motion.is_valid():
		_answer_motion.kill()
	RenderingServer.global_shader_parameter_set(&"answer_wave", Vector4.ZERO)

func _goal_in_reach() -> bool:
	if meeting.active and not meeting.aligned(mirror):
		return false
	return not navigation.route(walker.position, _walk_target(Geometry.vector(level["goal"]))).is_empty()

func _commit_world() -> void:
	walker.stop()
	walker.grounded = false
	walker.paused = true
	_air_time = 0.0
	_was_grounded = true
	solids = Geometry.generate(level, mirror)
	world.commit(solids)
	_draw_hidden(mirror)
	world.draw_hover(PackedVector3Array())
	navigation.rebuild(solids)
	_sure_waits = true
	world.draw_route(PackedVector3Array())
	settle_frames = 2

## A place with a set does not show the blocks, and so not what they hide.
func _draw_hidden(state: Dictionary) -> void:
	world.draw_hidden([] if two_lights.active else Geometry.hidden(level, state))

func _display_state() -> Dictionary:
	return display_preview if not display_preview.is_empty() else (preview if phase == "preview" else mirror)

func _update_preview() -> void:
	var proposed := Geometry.generate(level, _display_state())
	world.draw_world(proposed)
	_draw_hidden(_display_state())
	world.draw_hover(PackedVector3Array())
	_invalidate_prediction()
	# The direct controls apply every change, so they predict nothing and show
	# no fall before it happens (owner, 2026-11-18).
	if not _manipulating() and not direct_controls:
		prediction_revision = predictor.predict(proposed, preview_origin["position"], preview_origin["velocity"], float(level["kill_y"]))
	status = "Checking the landing…"
	_refresh()

func _prediction_ready(result: Dictionary) -> void:
	if phase != "preview" or int(result["revision"]) != prediction_revision:
		return
	prediction = result
	match result["status"]:
		"blocked": status = "Blocked · A solid wall would occupy the character's position."
		"supported": status = "Supported · The character stays in place."
		"landing": status = "Will fall · The ghost shows a safe landing."
		"failure": status = "Will fall · No landing before the lower boundary."
		_: status = "This landing could not be checked. Move the mirror or cancel."
	preview_view.set_facing(walker.character_visual.rotation.y if walker.character_visual != null else 0.0)
	preview_view.show_result(result, world)
	_refresh()

func _route_finished() -> void:
	if meeting.active and walker.position.distance_to(meeting.spot()) < 0.35:
		# At the half ring she looks to where her sister would be.
		# A set turns her itself (`TwoLights.follow`).
		var visual := walker.character_visual
		if visual != null and not two_lights.active:
			create_tween().tween_property(visual, "rotation:y",
				visual.rotation.y + angle_difference(visual.rotation.y, atan2(meeting.face.x, meeting.face.z)), 0.3) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if phase == "play":
		world.draw_route(PackedVector3Array())
		status = "Arrived. Choose the next path."
		_refresh()

## --- Tutorial prompts -------------------------------------------------
## One prompt shows at a time, in stage order, until its `until` event fires.
## The queue is rebuilt on every `load_level`; a stage with no `prompts` field
## keeps the queue empty and the card hidden throughout.

func _build_prompt_queue() -> void:
	_prompt_replay = false
	_stage_events.clear()
	_prompt_queue.clear()
	_active_prompt = {}
	_hide_prompt_card()
	for prompt: Dictionary in level.get("prompts", []):
		if not _prompt_done(str(prompt["id"])):
			_prompt_queue.append(prompt)

func _prompt_done(id: String) -> bool:
	if progress != null and progress.has_method("is_prompt_done"):
		return bool(progress.is_prompt_done(id))
	return bool(_prompt_done_memory.get(id, false))

func _mark_prompt_done(id: String) -> void:
	if progress != null and progress.has_method("mark_prompt_done"):
		progress.mark_prompt_done(id)
	else:
		_prompt_done_memory[id] = true

## Shows the active prompt, or the next queued one, unless the stage is mid
## sweep. Safe to call after any settle; it is a no-op once the right prompt
## is already on screen.
func _start_prompts() -> void:
	if phase == "transition":
		return
	if _active_prompt.is_empty():
		if _prompt_queue.is_empty():
			return
		_active_prompt = _prompt_queue.pop_front()
	if not _prompt_ready(_active_prompt):
		if not _prompt_shown_id.is_empty():
			_hide_prompt_card()
		return
	var id := str(_active_prompt.get("id", ""))
	if id != _prompt_shown_id:
		_prompt_shown_id = id
		hud.show_prompt(str(_active_prompt.get("text", "")))
		bar.hint = str(_active_prompt.get("control", ""))

## A prompt with an `after` event stays hidden until that event has happened
## on this stage, so it explains what the player has just seen instead of
## giving the answer away. Its `until` event still closes it while hidden.
## The "?" replay shows every prompt at once.
func _prompt_ready(prompt: Dictionary) -> bool:
	# A line that names a control of the raised mirror waits until it is up.
	if direct_controls and str(prompt.get("control", "")) in ["move", "turn", "lift", "remove"] and not mirror.get("enabled", false):
		return false
	var after := str(prompt.get("after", ""))
	return after.is_empty() or _prompt_replay or _stage_events.has(after)

func _hide_prompt_card() -> void:
	_prompt_shown_id = ""
	bar.hint = ""
	hud.hide_prompt()

func _on_tutorial_event(name: String) -> void:
	_stage_events[name] = true
	if _active_prompt.is_empty():
		return
	if str(_active_prompt.get("until", "")) != name:
		_start_prompts()
		return
	if not _prompt_replay:
		_mark_prompt_done(str(_active_prompt["id"]))
	_active_prompt = {}
	_hide_prompt_card()
	_start_prompts()

## The "?" button: replays every prompt of the current stage, from the first,
## regardless of what is already marked done. A second press closes it early.
func _toggle_prompt_replay() -> void:
	if _prompt_replay:
		_prompt_replay = false
		_prompt_queue.clear()
		_active_prompt = {}
		_hide_prompt_card()
		return
	if level.get("prompts", []).is_empty():
		return
	_prompt_replay = true
	_prompt_queue.clear()
	for prompt: Dictionary in level["prompts"]:
		_prompt_queue.append(prompt.duplicate(true))
	_active_prompt = {}
	_hide_prompt_card()
	_start_prompts()

func _fail() -> void:
	phase = "failure"
	walker.paused = true
	walker.stop()
	status = "The path fell away. Undo to try another idea."
	_hide_prompt_card()
	if direct_controls:
		bar.cancel()
		_waiting_press = {}
		_undo_waits = false
		_drop_airborne_history()
		# The stage goes dark quickly and comes back at the move before, with
		# no words (owner, 2026-11-18).
		dark_veil.color = Color(DARK, dark_veil.color.a)
		var dark := create_tween()
		dark.tween_property(dark_veil, "color:a", 1.0, FALL_DARK)
		dark.tween_callback(func() -> void:
			if phase == "failure":
				undo())
		# The undo runs at the next physics step and the world settles in two.
		dark.tween_interval(0.1)
		dark.tween_property(dark_veil, "color:a", 0.0, FALL_LIGHT)
	else:
		failure_veil.color.a = 0.0
		var tween := Motion.tween(failure_veil, "color:a", 0.30, "press")
		tween.tween_property(failure_veil, "color:a", 0.0, Motion.duration("dismiss")) \
			.set_trans(Motion.VERBS["dismiss"][1]).set_ease(Motion.VERBS["dismiss"][2])
	_refresh()

func _refresh() -> void:
	if level.is_empty():
		return
	var selected := _display_state()
	if not _guide_preview_available():
		guide_preview_enabled = false
	var axis: int = selected.get("axis", level["mirror"]["axis"])
	# A direct action's preview looks like editing only while the finger is down.
	var sheet_editing := phase == "preview" and (not direct_controls or _manipulating())
	if not sheet.is_transitioning():
		sheet.set_state(selected, _sheet_bounds(), sheet_editing)
	if rotation_display:
		sheet.global_basis = display_basis
	edit_available = can_edit()
	var classic_editing := phase == "preview" and not direct_controls
	rings.set_state(display_target if not display_target.is_empty() else selected, classic_editing and edit_mode == "rotate", camera.busy or _manipulating() or not pending.is_empty())
	rings.set_pose(sheet.global_transform)
	resize_controls.set_state(selected, classic_editing, camera.busy or _manipulating() or not pending.is_empty(), edit_mode)
	hud.display_state({"title": level["title"], "objective": level["objective"], "phase": phase,
		"level_index": level_index,
		"can_edit": can_edit(), "standing_only": standing_only,
		"camera_busy": camera.busy or dragging or resizing or translating_settle or phase == "transition", "mirror_busy": _manipulating(), "rotation_active": rotation_active or not rotation_target.is_empty(), "pending": not pending.is_empty(),
		"status": status, "editing": phase == "preview", "enabled": selected["enabled"],
		"edit_mode": edit_mode, "mode_busy": _mode_busy(), "angle_snap": angle_snap, "width": selected.get("width", 3.0), "height": selected.get("height", 3.0),
		"guide_style":guide_style, "guide_preview":guide_preview_enabled, "guide_preview_available":_guide_preview_available(),
		"offset": selected.get("offset", 0.0), "axis": axis, "source": selected.get("source", 1),
		"outline_accessible": outline_accessible,
		"min_offset": level["limits"]["min"][axis], "max_offset": level["limits"]["max"][axis],
		"allowed_axes": level["limits"]["axes"], "can_undo": not history.is_empty(),
		"can_apply": phase == "preview" and pending.is_empty() and not _manipulating() and not sheet.is_transitioning() and not camera.busy and prediction["status"] in ["supported", "landing", "failure"],
		"is_test": level.get("is_test", false), "collision": world.debug_collision,
		"has_prompts": not level.get("prompts", []).is_empty(),
		"direct": direct_controls,
		"mirror_available": _mirror_available()})
	rings.set_layout(hud.get_camera_rect(), hud.get_blocking_rects())
	rings.update_view(camera)
	# A lowered direct mirror keeps its panel but touches nothing.
	var contact_state := selected
	if direct_controls and not selected["enabled"] and phase != "preview":
		contact_state = {"enabled": false}
	contact.set_contacts(world.drawn_solids, {} if two_lights.active else contact_state, MirrorRules.frame(contact_state) if contact_state.has("pivot") else Basis.IDENTITY, phase == "preview" and not selected["enabled"])
	_update_constellation()
	_position_controls()
	_update_bar()

func _action(action: String, value: Variant) -> void:
	match action:
		"guide_style":
			if value is Dictionary and GuideStyle.DEFAULTS.has(value.get("key")):
				var settings := guide_style.duplicate()
				settings[value["key"]] = value.get("value")
				_set_guide_style(settings)
		"guide_defaults": _set_guide_style(GuideStyle.DEFAULTS)
		"guide_preview": _set_guide_preview(bool(value))
		"debug_visibility":
			if not bool(value): _set_guide_preview(false)
		"mode_cycle":
			var modes := ["move", "rotate", "resize"]
			set_edit_mode(modes[(modes.find(edit_mode) + 1) % modes.size()])
		"select_level": load_level(int(value))
		"help": _toggle_prompt_replay()
		"mirror_toggle": toggle_mirror()
		"classic_controls": set_direct_controls(not bool(value))
		"grip_begin": begin_grip(str(value["kind"]), value["point"])
		"grip_lift": lift_by(int(value.get("steps", 0)), int(value.get("hold", 0)))
		"grip_aim": aim_by(value.get("steps", Vector2i.ZERO), value.get("hold", Vector2i.ZERO))
		"grip_end": end_grip(str(value))
		"angle_snap":
			if not _manipulating() and is_finite(float(value)):
				angle_snap = clampf(snappedf(float(value), 5.0), 0.0, 90.0)
				_refresh()
		"width", "height": change_preview(action, float(value))
		"height_step": _step_height(float(value))
		"resize_begin":
			if edit_mode == "resize": _start_resize(value)
		"resize_move": _resize_drag(value)
		"resize_end":
			if not cancelling_gesture:
				_finish_resize()
		"edit": begin_preview()
		"create": create_mirror(value)
		"remove": remove_mirror()
		"standing_only":
			standing_only = bool(value)
			_refresh()
		"enabled": change_preview("enabled", bool(value))
		"step": change_preview("offset", float(preview.get("offset", 0)) + float(value))
		"axis": change_preview("axis", int(value))
		"turn": rotate_mirror(int(value))
		"tilt": tilt_mirror(1 if value == null else int(value))
		"rotation_begin":
			if edit_mode == "rotate": _start_rotation(value)
		"rotation_angle": _set_rotation_angle(float(value))
		"rotation_end": _finish_rotation_drag()
		"move_height_begin":
			if edit_mode == "move": _start_height_drag(value)
		"move_height_move": _drag(value)
		"move_height_end":
			if not cancelling_gesture:
				_finish_drag()
		"camera_turn": turn_camera(int(value))
		"flip": change_preview("source", -int(preview.get("source", 1)))
		"apply": apply_preview()
		"cancel": cancel_preview()
		"undo": undo()
		"reset": load_level(level_index)
		"collision":
			world.debug_collision = bool(value)
			world.update_debug()
			_refresh()

## Keyboard shortcuts hidden from a shipped build: a level reload, the raw
## enabled toggle that skips the preview flow, the numbered mode shortcuts
## (the mode-cycle button still reaches every mode), and the fine offset and
## height steps (a drag reaches the same result). Camera turn, apply, cancel,
## undo, and the rotate/tilt arrow keys stay: they either have no other
## desktop path, or exactly mirror an always-visible button.
const RELEASE_DISABLED_KEYS: Array[Key] = [KEY_R, KEY_D, KEY_1, KEY_2, KEY_3,
	KEY_BRACKETLEFT, KEY_BRACKETRIGHT, KEY_PAGEUP, KEY_PAGEDOWN]

## A key of TURN_KEYS went down or up: a push of the turn knob, and its end.
func _turn_by_key(event: InputEventKey) -> bool:
	if not TURN_KEYS.has(event.keycode):
		return false
	if not event.pressed:
		if event.keycode == _turn_key:
			_turn_key = KEY_NONE
			end_grip("turn")
		return true
	if event.echo or event.is_command_or_control_pressed() or bar.is_active() or gesture.active or not mirror.get("enabled", false):
		return true
	var way := TURN_KEYS[event.keycode]
	if _turn_key == KEY_NONE:
		begin_grip("turn", bar.centre)
	if pointing:
		_turn_key = event.keycode
		aim_by(way, way)
	elif phase != "failure" and phase != "transition":
		bar.wait("turn", way)
	return true

func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
		return
	if direct_controls and event is InputEventKey and _turn_by_key(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if direct_controls and _nudge_key(event.keycode):
			get_viewport().set_input_as_handled()
			return
		if release_mode and RELEASE_DISABLED_KEYS.has(event.keycode):
			return
		if direct_controls and DIRECT_IGNORED_KEYS.has(event.keycode):
			return
		match event.keycode:
			KEY_Q: turn_camera(-1)
			KEY_E: turn_camera(1)
			KEY_M:
				if direct_controls: toggle_mirror()
				else: _action("edit", null)
			KEY_ENTER: apply_preview()
			KEY_ESCAPE:
				if direct_controls and phase == "preview": undo()
				else: cancel_preview()
			KEY_D: change_preview("enabled", not bool(preview.get("enabled", true)))
			KEY_1: set_edit_mode("move")
			KEY_2: set_edit_mode("rotate")
			KEY_3: set_edit_mode("resize")
			KEY_LEFT:
				if edit_mode == "rotate": rotate_mirror(-1)
			KEY_RIGHT:
				if edit_mode == "rotate": rotate_mirror(1)
			KEY_UP:
				if edit_mode == "rotate": tilt_mirror(-1)
			KEY_DOWN:
				if edit_mode == "rotate": tilt_mirror(1)
			KEY_PAGEUP:
				if edit_mode == "move": _step_height(0.5)
			KEY_PAGEDOWN:
				if edit_mode == "move": _step_height(-0.5)
			KEY_Z: undo()
			KEY_R: load_level(level_index)
			KEY_BRACKETLEFT:
				if edit_mode == "move": _action("step", -0.5)
			KEY_BRACKETRIGHT:
				if edit_mode == "move": _action("step", 0.5)
			_: return
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	meeting.follow(_display_state(), mirror, phase != "preview" and pending.is_empty(), walker.character_visual, delta)
	two_lights.beckons = bar.hint == "mirror"
	two_lights.breath = bar.breath()
	bar.warm = smoothstep(0.0, 1.0, two_lights.calls) if two_lights.active else 0.0
	var whole := meeting.active and meeting.aligned(mirror) and (not MirrorRules.has_stands(mirror) or meeting.at_ring(walker.position))
	two_lights.follow(_display_state(), walker.character_visual, meeting, whole, _at_ring_with_mirror_down(), meeting.face, delta)
	_turn_display(delta)
	gesture.advance(delta)
	_run_waiting_press(delta)
	sheet.set_hover(_pointer_on_sheet or _manipulating())
	if guide_preview_enabled and guide_kind.is_empty():
		_update_constellation()
	else:
		_update_guide_view()
	if sheet.has_geometry:
		rings.set_pose(sheet.global_transform)
		_position_resize_controls()
	_update_bar()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_EXIT:
		_pointer_on_sheet = false
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_pointer_on_sheet = false
		_cancel_manipulation()
		_waiting_press = {}
		_turn_key = KEY_NONE
		if phase == "preview" and direct_controls:
			cancel_preview()
		elif phase == "preview":
			_update_preview()
			_fit_camera(hud.get_play_rect())

func _exit_tree() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func _input(event: InputEvent) -> void:
	if not input_enabled:
		return
	if rings.is_active() or resize_controls.is_active() or bar.is_active():
		var pointer_index := -2
		if event is InputEventScreenTouch or event is InputEventScreenDrag:
			pointer_index = event.index
		elif event is InputEventMouse:
			pointer_index = -1
		if pointer_index != -2 and not rings.owns_pointer(pointer_index) and not resize_controls.owns_pointer(pointer_index) and not bar.owns_pointer(pointer_index):
			get_viewport().set_input_as_handled()
			return
	var owned := gesture.active or rings.is_active() or resize_controls.is_active() or bar.is_active()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.device != InputEvent.DEVICE_ID_EMULATION:
			_pointer(event.position, event.pressed, -1)
	elif event is InputEventScreenTouch:
		if event.canceled:
			if resize_controls.owns_pointer(event.index):
				resize_controls.cancel()
			if rings.owns_pointer(event.index):
				rings.cancel()
			if bar.owns_pointer(event.index):
				bar.cancel()
			if gesture.active and gesture.pointer == event.index:
				gesture.cancel()
			if _waiting_press.get("touch", -2) == event.index:
				_waiting_press = {}
		else:
			_pointer(event.position, event.pressed, event.index)
	elif event is InputEventMouseMotion:
		_move_waiting_press(event.position, -1)
		if not resize_controls.motion(event.position, -1) and not rings.motion(event.position, -1) and not bar.motion(event.position, -1) and gesture.active and gesture.pointer == -1:
			gesture.move(event.position, -1)
		if direct_controls and not owned and event.button_mask == 0 and event.device != InputEvent.DEVICE_ID_EMULATION:
			_hover_at(event.position)
	elif event is InputEventScreenDrag:
		_move_waiting_press(event.position, event.index)
		if not resize_controls.motion(event.position, event.index) and not rings.motion(event.position, event.index) and not bar.motion(event.position, event.index):
			gesture.move(event.position, event.index)
	if owned and (event is InputEventMouseButton or event is InputEventMouseMotion or event is InputEventScreenTouch or event is InputEventScreenDrag):
		get_viewport().set_input_as_handled()

## A press on the world while the last change settles. It is not lost: it runs
## when the mirror is at rest (`_run_waiting_press`). A newer one replaces it.
func _wait_press(point: Vector2, touch: int) -> void:
	if dragging or pointing or phase not in ["play", "preview"]:
		return
	_waiting_press = {"press": point, "point": point, "touch": touch, "released": false, "age": 0.0,
		"glass": bool(_display_state().get("enabled", false)) and sheet_hit(point),
		"ground": _ground_point(point, walker.position.y), "view": camera.global_transform}

func _move_waiting_press(point: Vector2, touch: int) -> void:
	if _waiting_press.get("touch", -2) == touch and not _waiting_press["released"]:
		_waiting_press["point"] = point

## The gesture of a press that waited, as if it were made now.
func _run_waiting_press(delta: float) -> void:
	if _waiting_press.is_empty():
		return
	if _waiting_press["released"]:
		_waiting_press["age"] += delta
	if phase not in ["play", "preview"] or _waiting_press["age"] > WAIT_LIMIT:
		_waiting_press = {}
		return
	if phase != "play" or not pending.is_empty() or settle_frames > 0 or _manipulating() or camera.busy or gesture.active or bar.is_active():
		return
	var press: Vector2 = _waiting_press["press"]
	var point: Vector2 = _waiting_press["point"]
	var touch: int = _waiting_press["touch"]
	var released: bool = _waiting_press["released"]
	if released and not camera.global_transform.is_equal_approx(_waiting_press["view"]):
		# The view moved since: the finger meant the place, not the point.
		var shift := camera.unproject_position(_waiting_press["ground"]) - press
		press += shift
		point += shift
	var glass: bool = _waiting_press["glass"]
	_waiting_press = {}
	_begin_world_gesture(press, touch, glass)
	if point != press:
		gesture.move(point, touch)
	if released:
		gesture.release(point, touch)

## No holds: a tap walks, through the glass too, and a swipe on empty space
## turns the view. A slide that starts on the glass moves the mirror on the
## ground, under the finger (trial, owner 2026-11-18).
func _begin_world_gesture(point: Vector2, touch: int, glass := false) -> void:
	var target := "surface" if _solid_hit(point) else "empty"
	if mirror.get("enabled", false) and (glass or sheet_hit(point)):
		target = "sheet"
	gesture.begin(point, touch, target, false, true)

func _pointer(point: Vector2, pressed: bool, touch: int) -> void:
	if not input_enabled:
		return
	if not gesture.active and not rings.is_active() and resize_controls.pointer(point, pressed, touch):
		get_viewport().set_input_as_handled()
		return
	if not gesture.active and not resize_controls.is_active() and rings.pointer(point, pressed, touch):
		get_viewport().set_input_as_handled()
		return
	var bar_press := pressed and not (direct_controls and phase == "failure") and play_rect.has_point(point) and not hud.blocks_world_input(point)
	if direct_controls and not gesture.active and (bar.is_active() or bar_press) and bar.pointer(point, pressed, touch):
		get_viewport().set_input_as_handled()
		return
	if not pressed:
		if _waiting_press.get("touch", -2) == touch:
			_move_waiting_press(point, touch)
			_waiting_press["released"] = true
		gesture.release(point, touch)
		if phase == "preview": _refresh()
		return
	if gesture.active or rings.is_active() or resize_controls.is_active() or bar.is_active() or not play_rect.has_point(point) or hud.blocks_world_input(point):
		return
	# The view also settles after a change; its quarter turn takes no press.
	var refits: bool = camera.busy and is_equal_approx(camera.yaw, camera.target_yaw)
	if direct_controls and (phase == "preview" or not pending.is_empty() or settle_frames > 0 or refits):
		_wait_press(point, touch)
		return
	if camera.busy or _manipulating() or sheet.is_transitioning() or not pending.is_empty() or phase in ["failure", "transition"]:
		return
	if direct_controls:
		_waiting_press = {}
		_begin_world_gesture(point, touch)
		return
	var target := "surface" if _solid_hit(point) else "empty"
	if phase == "preview":
		if sheet_hit(point):
			target = "sheet"
	elif mirror.get("enabled", false) and sheet_hit(point):
		target = "sheet"
	elif target == "empty" and not mirror.get("enabled", false):
		target = "create"
	gesture.begin(point, touch, target, phase == "preview", edit_mode == "move")
	if phase == "preview" and edit_mode == "move" and target == "sheet":
		_begin_constellation("ground", preview)

func _gesture_action(action: String, value: Variant) -> void:
	# While she lies in the snow, the player's first touch wakes her.
	if action == "walk" and prologue.tap():
		return
	match action:
		"create": create_mirror(value)
		"edit": edit_mirror()
		"walk": _walk_at(value)
		"drag_begin":
			if direct_controls: _begin_slide(value, false)
			elif edit_mode == "move": _start_drag(value)
		"drag_move":
			if dragging:
				_drag(value)
		"drag_end":
			if direct_controls: end_grip("move")
			elif not cancelling_gesture: _finish_drag()
		"apply":
			if not apply_preview():
				hud.show_hint("Wait for the preview." if prediction["status"] == "pending" else "This placement is blocked. Move the mirror or cancel.")
		"camera_turn": turn_camera(int(value))

func _walk_at(point: Vector2) -> void:
	var target: Variant = _floor_point(point)
	if target != null and two_lights.active:
		two_lights.answer_tap(target)
	# In a drawn place no words teach: the light under the finger is the answer.
	if target == null:
		if not two_lights.active:
			hud.show_hint("Tap a platform top to walk.")
	elif not request_walk(target):
		if not two_lights.active:
			hud.show_hint("There is no connected path.")
		else:
			two_lights.look_to(target)
		if phase == "play":
			world.flash_unreachable(target)
	world.draw_hover(PackedVector3Array())

## The walkable point under a screen point, or null when it is not a floor.
func _floor_point(point: Vector2) -> Variant:
	if two_lights.active:
		# The drawn ground curves; the ground of the rules under it is flat.
		var under := two_lights.ground_under(camera.project_ray_origin(point), camera.project_ray_normal(point))
		if not MirrorRules.has_stands(level["mirror"]):
			return under if Geometry.walkable(navigation.nearest_walkable(under), solids) else null
		var near := navigation.nearest_walkable(under, BESIDE)
		if Geometry.walkable(near, solids):
			return near
		# A finger on the glass means the mirror: she goes and stands before it.
		return meeting.spot_of(mirror["pivot"]) if mirror.get("enabled", false) and two_lights.on_glass(camera.project_ray_origin(point), camera.project_ray_normal(point)) else null
	var query := PhysicsRayQueryParameters3D.create(camera.project_ray_origin(point),
		camera.project_ray_origin(point) + camera.project_ray_normal(point) * 100, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or (hit["normal"] as Vector3).y < Queries.FLOOR_Y - 0.0001:
		return null
	var target: Vector3 = hit["position"]
	target.y += Geometry.RADIUS * (1.0 / (hit["normal"] as Vector3).y - 1.0)
	return target

## A walk that ends on the goal's tile ends on the goal, so a tap anywhere on
## that tile finishes the stage, not only one near the ring's centre. A tap
## too near an edge for her feet goes to the nearest place she can stand on.
func _walk_target(target: Vector3) -> Vector3:
	var goal := Geometry.vector(level["goal"])
	if MirrorRules.has_stands(level["mirror"]):
		# On a landing she waits where the glass would be before her.
		var spot := meeting.spot_of(target)
		return spot if Geometry.walkable(spot, solids) else navigation.nearest_walkable(target)
	if absf(target.x - goal.x) < 0.5 and absf(target.z - goal.z) < 0.5 and absf(target.y - goal.y) < 0.3:
		return meeting.spot() if meeting.active else goal
	return navigation.nearest_walkable(target)

## On desktop, the way to the pointer shows faintly before a click. A place
## with no way to it shows nothing.
func _hover_at(point: Vector2) -> void:
	var route := PackedVector3Array()
	var cursor := Input.CURSOR_ARROW
	var on_sheet := false
	if phase == "play" and not camera.busy and play_rect.has_point(point) and not hud.blocks_world_input(point):
		if bar.blocks_point(point):
			cursor = Input.CURSOR_POINTING_HAND
		elif mirror.get("enabled", false) and not sheet.is_transitioning() and sheet_hit(point):
			cursor = Input.CURSOR_MOVE
			on_sheet = true
		if walker.route.is_empty() and pending.is_empty() and settle_frames == 0:
			var target: Variant = _floor_point(point)
			if target != null:
				route = navigation.route(walker.position, _walk_target(target))
	world.draw_hover(route)
	_pointer_on_sheet = on_sheet
	if cursor != _cursor:
		_cursor = cursor
		Input.set_default_cursor_shape(cursor)

func _ground_point(point: Vector2, height: float) -> Vector3:
	var ray := camera.project_ray_normal(point)
	var origin := camera.project_ray_origin(point)
	return origin + ray * ((height - origin.y) / ray.y)

func _start_drag(point: Vector2) -> void:
	if phase != "preview" or sheet.is_transitioning() or not preview["enabled"]:
		return
	dragging = true
	height_drag = false
	limit_hint_shown = false
	display_preview = preview.duplicate(true)
	_invalidate_prediction()
	drag_touch = gesture.pointer
	drag_origin = point
	drag_pivot = preview["pivot"]
	display_target = preview.duplicate(true)
	display_preview = preview.duplicate(true)
	drag_axis = camera.unproject_position(drag_pivot + Vector3.RIGHT) - camera.unproject_position(drag_pivot)
	_begin_constellation("ground", preview)
	_refresh()

func _step_height(amount: float) -> void:
	if phase != "preview" or _manipulating() or camera.busy or not pending.is_empty() or not preview["enabled"]:
		return
	var previous_pivot: Vector3 = preview["pivot"]
	var pivot: Vector3 = previous_pivot
	pivot.y += amount
	pivot = MirrorRules.snapped_pivot(pivot, level["limits"])
	preview["pivot"] = pivot
	preview["offset"] = pivot[int(preview["axis"])]
	_update_preview()
	_fit_camera(hud.get_play_rect())
	if not pivot.is_equal_approx(previous_pivot):
		tutorial_event.emit("move")
		if pivot.y < previous_pivot.y:
			tutorial_event.emit("lower")

func _start_height_drag(point: Vector2) -> void:
	_start_drag(point)
	height_drag = true
	drag_axis = camera.unproject_position(drag_pivot + Vector3.UP) - camera.unproject_position(drag_pivot)
	_begin_constellation("height", preview)

func _drag(point: Vector2) -> void:
	if not dragging:
		return
	var pivot := drag_pivot
	if height_drag:
		if drag_axis.length_squared() < 0.01:
			return
		pivot.y += (point - drag_origin).dot(drag_axis) / drag_axis.length_squared()
	else:
		# The finger's travel counts as if it began at the mirror: through a
		# lens, one unit shows at a different size at other points on the
		# screen, such as at the bar.
		pivot = _ground_point(camera.unproject_position(drag_pivot) + point - drag_origin, drag_pivot.y)
	if MirrorRules.has_stands(preview):
		var held := preview.duplicate(true)
		held["pivot"] = MirrorRules.on_way(preview, pivot)
		_follow_target(MirrorRules.sync(held), not MirrorRules.nearest_stand(preview, pivot).is_equal_approx(MirrorRules.nearest_stand(preview, display_target["pivot"])))
		return
	var limited := pivot
	for axis: int in 3:
		limited[axis] = clampf(pivot[axis], level["limits"]["min"][axis], level["limits"]["max"][axis])
	if not limited.is_equal_approx(pivot) and not limit_hint_shown:
		hud.show_hint("Edge of the placement area.")
		limit_hint_shown = true
	var selected: Vector3 = display_target["pivot"]
	if direct_controls:
		var stops := MirrorRules.stops(preview)
		for axis: int in [0, 2]:
			selected[axis] = Targets.slide_stop(limited[axis], selected[axis], drag_pivot[axis], stops[axis],
				MirrorRules.stop_range(axis, stops[axis], level["limits"]))
		var slid := preview.duplicate(true)
		slid["pivot"] = selected
		_follow_target(MirrorRules.sync(slid))
		return
	for axis: int in 3:
		selected[axis] = Targets.step(limited[axis], selected[axis], 0.5)
	var target := preview.duplicate(true)
	target["pivot"] = MirrorRules.snapped_pivot(selected, level["limits"])
	_follow_target(MirrorRules.sync(target))

func _finish_drag() -> void:
	if not dragging:
		return
	dragging = false
	if MirrorRules.has_stands(preview):
		# It goes on the way that it was going, unless it hardly left.
		var at: Vector3 = display_target["pivot"]
		_glide_to(MirrorRules.nearest_stand(preview, at + (at - drag_pivot).limit_length(0.6)))
		return
	translating_settle = true
	_finish_kind = "move"
	_animate_display(display_target, 0.10, _translation_finished)

## At the ring there is nothing left to solve, so the mirror comes to her by
## itself, if a way leads it there.
var _at_ring_for := 0.0
func _let_the_glass_come(delta: float) -> void:
	if not MirrorRules.has_stands(level["mirror"]) or not mirror.get("enabled", false) or not walker.route.is_empty() \
			or not meeting.at_ring(walker.position) or meeting.met(mirror, walker.position) or not can_edit() or _manipulating() or gesture.active:
		_at_ring_for = 0.0
		return
	_at_ring_for += delta
	var from: Vector3 = mirror["pivot"]
	if _at_ring_for < COMES_AFTER or not MirrorRules.ways(mirror).any(func(way: PackedVector3Array) -> bool:
			return (way[0].is_equal_approx(from) and way[1].is_equal_approx(meeting.goal)) or (way[1].is_equal_approx(from) and way[0].is_equal_approx(meeting.goal))):
		return
	_begin_slide(Vector2.ZERO, false)
	if not dragging:
		return
	dragging = false
	_glide_to(meeting.goal, COMES_SECONDS, Tween.EASE_IN_OUT)
	_direct_apply = true
	_direct_event = ""

## Beyond the mirror, what she can walk to is real and the rest a memory
## (`TwoLights.sure_ground`). It is found once after each change.
var _sure_waits := false
func _find_sure_ground() -> void:
	if not _sure_waits or not two_lights.active or not navigation.ready() or not walker.is_on_floor():
		return
	_sure_waits = false
	var found: Array[Rect2] = []
	if mirror.get("enabled", false) and MirrorRules.has_stands(mirror):
		var n := MirrorRules.normal(mirror).normalized()
		for solid: Dictionary in level["originals"]:
			var box := Geometry.box(solid)
			var middle := Vector3(box.get_center().x, 0.0, box.get_center().z)
			var out := n.dot(middle - (mirror["pivot"] as Vector3))
			if out > 0.01:
				continue
			var there := middle - n * 2.0 * out
			if not navigation.route(walker.position, there).is_empty():
				# At 45 degrees its length and its width change places.
				found.append(Rect2(there.x - box.size.z * 0.5, there.z - box.size.x * 0.5, box.size.z, box.size.x).grow(SURE_ROUND))
	two_lights.sure_ground = found
	# Where the mirror cuts the ring in two, half of it is hers.
	two_lights.ring_lies = Geometry.walkable(meeting.goal, solids) \
			or mirror.has("pivot") and absf(MirrorRules.normal(mirror).normalized().dot(meeting.goal - (mirror["pivot"] as Vector3))) < 0.1
const SURE_ROUND := 0.26

func _glide_to(stand: Vector3, seconds := 0.0, ease_ := Tween.EASE_OUT) -> void:
	var target := preview.duplicate(true)
	target["pivot"] = stand
	translating_settle = true
	_finish_kind = "move"
	if seconds <= 0.0:
		seconds = GLIDE_SECONDS + GLIDE_UNIT_SECONDS * (_display_state()["pivot"] as Vector3).distance_to(stand)
	_animate_display(MirrorRules.sync(target), seconds, _glided, ease_)

## The glass that stops elsewhere on the line of the ring, while she waits at the
## ring, goes on along its own plane to her: nothing else changes by that.
func _glided() -> void:
	var at: Vector3 = display_target["pivot"]
	if meeting.active and meeting.at_ring(walker.position) and meeting.aligned(display_target) and not at.is_equal_approx(meeting.goal):
		_glide_to(meeting.goal)
		return
	_translation_finished()

func _translation_finished() -> void:
	var kind := _finish_kind
	_finish_kind = ""
	var moved := kind == "move" and not (display_target.get("pivot", drag_pivot) as Vector3).is_equal_approx(drag_pivot)
	var lowered := moved and (display_target["pivot"] as Vector3).y < drag_pivot.y - 0.01
	var resized := kind == "resize" and not is_equal_approx(float(display_target.get(resize_key, 0.0)), float(resize_origin.get(resize_key, 0.0)))
	var turned := kind == "point" and not is_zero_approx(wrapf(float(display_target.get("yaw", 0.0)) - float(point_origin.get("yaw", 0.0)), -PI, PI))
	point_origin.clear()
	preview = display_target.duplicate(true)
	if kind == "point":
		# A tilt goes all the way round: one whole roll is no change.
		preview["pitch"] = wrapf(float(preview["pitch"]), -PI, PI)
	display_preview.clear()
	display_target.clear()
	resize_origin.clear()
	height_drag = false
	translating_settle = false
	_update_preview()
	_fit_camera(hud.get_play_rect())
	if moved:
		tutorial_event.emit("move")
		if lowered:
			tutorial_event.emit("lower")
	elif resized:
		tutorial_event.emit("resize")
	elif turned:
		tutorial_event.emit("turn")

func _sheet_bounds() -> AABB:
	return Geometry.total_bounds(world.drawn_solids).grow(0.5)

func _fit_camera(rect: Rect2, instant := false) -> void:
	var current_size := get_viewport().get_visible_rect().size
	var resized := viewport_size != Vector2.ZERO and not viewport_size.is_equal_approx(current_size)
	var rect_changed := not rect.is_equal_approx(play_rect)
	viewport_size = current_size
	play_rect = rect
	if level.is_empty() or rect.size.x < 10 or rect.size.y < 10:
		return
	if resized and _manipulating():
		if direct_controls and phase == "preview":
			# The finger's place means nothing in the new window.
			_abandon_change()
		else:
			_cancel_manipulation()
			_update_preview()
	if _manipulating():
		return
	# The view is fitted to what is drawn: each solid with a little room, the
	# mirror, the goal and the girl. It also holds the shadow of each solid and
	# the light of the mirror on the water, straight below them: they show
	# where a thing is. `framing` is the box round all of them.
	if two_lights.active and level.has("view"):
		# A set is one picture: the view frames what the level names.
		var picture := PackedVector3Array()
		for corner: Array in level["view"]:
			picture.append(Geometry.vector(corner))
		var round_it := AABB(picture[0], Vector3.ZERO)
		for corner: Vector3 in picture:
			round_it = round_it.expand(corner)
		camera.fit(round_it, hud.get_camera_rect(), instant, picture)
		return
	var water := trial_lighting.floor_height
	var shown := PackedVector3Array()
	for solid: Dictionary in world.drawn_solids:
		var roomy := (solid["bounds"] as AABB).grow(0.15)
		for index: int in 8:
			var point := roomy.get_endpoint(index)
			shown.append(point)
			shown.append(Vector3(point.x, water, point.z))
	if sweep.active:
		for index: int in 8:
			shown.append(sweep.union.get_endpoint(index))
	# What must be seen: the same without the room for a step.
	var needed := shown.duplicate()
	if phase == "preview" or mirror["enabled"]:
		# Room for one step of the mirror each way, so that a slide is judged
		# against blocks that stay put and the view does not follow each step.
		var step := sheet.global_basis.z.normalized()
		for corner: Vector3 in sheet.get_corners():
			for point: Vector3 in [corner + step, corner - step]:
				shown.append(point)
				shown.append(Vector3(point.x, water, point.z))
			needed.append(corner)
			needed.append(Vector3(corner.x, water, corner.z))
	shown.append_array(rings.get_fit_points())
	for point: Vector3 in [Geometry.vector(level["goal"]) + Vector3.UP, walker.position, walker.position + Vector3.UP]:
		shown.append(point)
		needed.append(point)
	var framing := AABB(shown[0], Vector3.ZERO)
	for point: Vector3 in shown:
		framing = framing.expand(point)
	# The direct controls keep the view still while it already shows the whole
	# stage, so a moved mirror is judged against blocks that stay put.
	var keep_view := direct_controls and not instant and not resized and not rect_changed and not sweep.active \
		and camera.covers(framing, hud.get_camera_rect(), 1.25, needed)
	if not keep_view:
		camera.fit(framing, hud.get_camera_rect(), instant, shown,
			needed if direct_controls and not resized and not rect_changed and not sweep.active else PackedVector3Array())
	failure_veil.position = rect.position
	failure_veil.size = rect.size

func turn_camera(direction: int) -> void:
	if _manipulating() or rings.is_active() or phase == "transition":
		return
	camera.turn(direction)
	tutorial_event.emit("camera_turn")
	_refresh()

func _camera_changed() -> void:
	# One shadow map covers the view: it reaches 40 units past the middle.
	trial_lighting.key.directional_shadow_max_distance = camera.distance + 40.0
	if level.is_empty():
		return
	preview_view.update_view(camera)
	rings.update_view(camera)
	_position_controls()

func _solid_hit(point: Vector2, before := INF) -> bool:
	var origin := camera.project_ray_origin(point)
	var direction := camera.project_ray_normal(point)
	for solid: Dictionary in world.drawn_solids:
		var hit := Queries.ray_hit(origin, direction, solid)
		if not hit.is_empty() and float(hit["distance"]) < before - 0.01:
			return true
	return false

func _resize_obstructed(point: Vector2, location: Vector3) -> bool:
	return not play_rect.has_point(point) or hud.blocks_world_input(point) or _solid_hit(point, camera.project_ray_origin(point).distance_to(location))

func sheet_hit(point: Vector2, selected: Dictionary = {}) -> bool:
	if selected.is_empty():
		selected = _display_state()
	if direct_controls and selected.has("axis") and _near_thin_glass(point, selected):
		return not (hud.blocks_world_input(point) or bar.blocks_point(point))
	if not selected.has("axis") or hud.blocks_world_input(point) or resize_controls.blocks_point(point) or rings.blocks_point(point) or bar.blocks_point(point):
		return false
	var origin := camera.project_ray_origin(point)
	var direction := camera.project_ray_normal(point)
	var normal := MirrorRules.normal(selected)
	var denominator := direction.dot(normal)
	if absf(denominator) < 0.0001:
		return false
	var distance: float = (selected["pivot"] - origin).dot(normal) / denominator
	if distance < 0:
		return false
	var intersection := origin + direction * distance
	# A direct mirror takes a press anywhere on its panel, through blocks that
	# pass through the frame, and a little past the glass: a tap there still
	# walks, so nothing else needs the press.
	if direct_controls:
		return sheet.contains_visible_point(intersection, selected, GRAB_MARGIN)
	return sheet.contains_visible_point(intersection, selected) and not _solid_hit(point, distance)

## Whether `point` is so near a pane seen from its edge that a press there
## takes it: the touch area is never thinner than GRAB_WIDTH. A pane that
## shows wider than that keeps its own shape.
func _near_thin_glass(point: Vector2, selected: Dictionary) -> bool:
	var frame := MirrorRules.frame(selected)
	var side: Vector3 = frame.x * float(selected.get("width", 3.0)) * 0.5
	var up: Vector3 = frame.y * float(selected.get("height", 3.0)) * 0.5
	var pivot: Vector3 = selected["pivot"]
	var corners := PackedVector2Array()
	for corner: Vector3 in [pivot - side - up, pivot + side - up, pivot + side + up, pivot - side + up]:
		if camera.is_position_behind(corner):
			return false
		corners.append(camera.unproject_position(corner))
	var thin := INF
	var away := INF
	for index: int in 4:
		var from := corners[index]
		var to := corners[(index + 1) % 4]
		away = minf(away, point.distance_to(Geometry2D.get_closest_point_to_segment(point, from, to)))
		if from.distance_to(to) > 1.0:
			var across := (to - from).normalized().orthogonal()
			var low := INF
			var high := -INF
			for corner: Vector2 in corners:
				low = minf(low, across.dot(corner - from))
				high = maxf(high, across.dot(corner - from))
			thin = minf(thin, high - low)
	return thin < GRAB_WIDTH and away <= (GRAB_WIDTH - thin) * 0.5

func _position_controls() -> void:
	if level.is_empty() or play_rect.size.x < 64 or camera.busy:
		return
	hud.set_failure_marker(Vector2.ZERO, false)
	outline_accessible = false
	# Only the classic editor's Confirm button needs to know.
	if phase == "preview" and preview.get("enabled", false) and not direct_controls:
		# Test whether a visible panel area is available for confirmation.
		for y: int in 9:
			for x: int in 9:
				var point := play_rect.position + play_rect.size * Vector2(float(x) / 8.0, float(y) / 8.0)
				if sheet_hit(point):
					outline_accessible = true
	hud.set_sheet_controls(PackedVector2Array(), outline_accessible)
	_position_resize_controls()

func _position_resize_controls() -> void:
	if resize_controls.is_inside_tree() and not level.is_empty():
		resize_controls.update_view(camera, play_rect, hud.get_blocking_rects(), rings.get_orb_points())

func _start_resize(value: Dictionary) -> void:
	if phase != "preview" or _manipulating() or camera.busy or not pending.is_empty() or not preview["enabled"]:
		return
	resize_key = str(value["key"])
	if resize_key not in ["width", "height"]:
		return
	resizing = true
	resize_origin = preview.duplicate(true)
	display_target = preview.duplicate(true)
	display_preview = preview.duplicate(true)
	resize_limits = MirrorRules.resize_range(resize_origin, resize_key, level["limits"])
	resize_pointer_origin = value["point"]
	var direction := MirrorRules.frame(preview).x if resize_key == "width" else MirrorRules.frame(preview).y
	var pivot: Vector3 = preview["pivot"]
	resize_screen_axis = camera.unproject_position(pivot + direction) - camera.unproject_position(pivot)
	_begin_constellation("size_" + resize_key, resize_origin)
	limit_hint_shown = false
	_invalidate_prediction()
	_refresh()

func _resize_drag(point: Vector2) -> void:
	if not resizing or resize_screen_axis.length_squared() < 0.01:
		return
	var length := float(resize_origin[resize_key]) + (point - resize_pointer_origin).dot(resize_screen_axis) / resize_screen_axis.length_squared()
	var limited := clampf(length, resize_limits.x, resize_limits.y)
	if not is_equal_approx(length, limited) and not limit_hint_shown:
		hud.show_hint("Edge of the resize area.")
		limit_hint_shown = true
	_set_resize_length(limited)

func _set_resize_length(length: float) -> void:
	var previous := float(display_target.get(resize_key, resize_origin[resize_key]))
	var selected := clampf(Targets.step(length, previous, 1.0), resize_limits.x, resize_limits.y)
	_follow_target(_resize_target(selected))

func _resize_target(length: float) -> Dictionary:
	return Targets.resize_state(resize_origin, resize_key, length, level["limits"])

func _finish_resize() -> void:
	if not resizing:
		return
	resizing = false
	translating_settle = true
	_finish_kind = "resize"
	_animate_display(display_target, 0.10, _translation_finished)

func _resize_to(key: String, length: float) -> void:
	if not is_finite(length) or camera.busy:
		return
	var allowed := MirrorRules.resize_range(preview, key, level["limits"])
	var limited := clampf(roundf(length), allowed.x, allowed.y)
	if not is_equal_approx(length, limited):
		hud.show_hint("Size is limited by the placement area.")
	resize_origin = preview.duplicate(true)
	resize_key = key
	resize_limits = allowed
	display_target = _resize_target(limited)
	resizing = true
	_finish_resize()

func _camera_motion_finished() -> void:
	_refresh()
	rings.choose_edge_ends()
	_position_resize_controls()

func _begin_constellation(kind: String, origin: Dictionary) -> void:
	guide_kind = kind
	if not direct_controls:
		guide_last[edit_mode] = kind
	guide_origin = origin.duplicate(true)
	guide_ring = rings.get_ring_frame(kind) if kind in ["turn","tilt"] else {}
	_update_constellation()

func _clear_constellation() -> void:
	guide_kind = ""
	guide_origin.clear()
	guide_ring.clear()
	placement_guide.clear()

func _update_guide_view() -> void:
	if not level.is_empty():
		var excluded := hud.get_blocking_rects()
		excluded.append_array(resize_controls.get_visual_rects())
		placement_guide.update_view(camera, world.drawn_solids, hud.get_play_rect(), excluded)

func _update_constellation() -> void:
	var displayed := _display_state()
	if two_lights.active or phase != "preview" or not displayed.get("enabled",false):
		# A drawn place has no signs in it. Elsewhere the change applied, or the mirror went down: the sign fades out.
		# Only a cancel clears it at once (`_cancel_manipulation`).
		guide_preview_enabled = false
		guide_kind = ""
		guide_origin.clear()
		guide_ring.clear()
		placement_guide.finish()
		return
	if guide_kind.is_empty():
		if guide_preview_enabled:
			var kind: String = guide_last[edit_mode]
			if kind == "turn" and MirrorRules.horizontal(displayed): kind = "tilt"
			var ring := rings.get_ring_frame(kind) if kind in ["turn","tilt"] else {}
			placement_guide.show_guides(_constellation_data(displayed,displayed,kind,displayed,ring))
			_update_guide_view()
		return
	var target := display_target if not display_target.is_empty() else preview
	placement_guide.show_guides(_constellation_data(displayed,target,guide_kind,guide_origin,guide_ring))
	_update_guide_view()
	if not _manipulating() and not gesture.active:
		guide_kind = ""
		guide_origin.clear()
		guide_ring.clear()
		placement_guide.finish()

func _constellation_data(displayed: Dictionary, target: Dictionary, kind: String, origin: Dictionary, ring: Dictionary) -> Dictionary:
	var dots: Array[Dictionary] = []
	var references := PackedVector3Array([displayed["pivot"]])
	var destination: Vector3 = target["pivot"]
	var aim_traces: Array[Dictionary] = []
	if kind in ["ground","height"]:
		if direct_controls: dots = Targets.stop_dots(displayed["pivot"],origin,level["limits"],kind == "height")
		else: dots = Targets.position_dots(displayed["pivot"],origin["pivot"],level["limits"],kind == "height")
	elif kind == "aim":
		var facings := _aim_sign(displayed, MirrorRules.normalized(origin), MirrorRules.normalized(target))
		dots = facings["dots"]
		aim_traces = facings["traces"]
		references = facings["references"]
		destination = facings["target"]
	elif kind.begins_with("size_"):
		var key := kind.trim_prefix("size_")
		dots = Targets.resize_dots(origin,displayed,key,level["limits"])
		references.append(Targets.edge_position(displayed,key))
		destination = Targets.edge_position(target,key)
	elif not ring.is_empty():
		var key := "yaw" if kind == "turn" else "pitch"
		var angle := float(displayed[key])
		for candidate: Dictionary in Targets.rotation_angles(angle,deg_to_rad(angle_snap)):
			dots.append({"position":Rings.world_point(ring,candidate["angle"]),"weight":candidate["weight"]})
		references = PackedVector3Array([Rings.world_point(ring,angle)])
		destination = Rings.world_point(ring,float(target[key]))
	var data := {"dots":dots,"references":references,"target":destination}
	if direct_controls and kind in ["ground","height","aim"]:
		data["sign"] = true
		data["traces"] = aim_traces if kind == "aim" else _sign_traces(displayed,kind)
	return data

## The sign of the turn knob (trial, owner 2026-11-23: the nudge). A faint
## level ring through the mirror's centre with a dot at each of the eight
## facings; for a tilt, or a pane that lies flat, the upright ring of the
## eight tilts (`aim_ring`). Both rings keep their centre at the mirror's
## centre: a tilted mirror does not move or shrink the level ring (owner,
## 2026-11-24). Dots far round the ring are fainter. The dark dot, on the
## ring, is where the mirror faces now; the pale ring is where it goes to, as
## in the signs of a move and a lift.
func _aim_sign(displayed: Dictionary, start: Dictionary, target: Dictionary) -> Dictionary:
	var now := MirrorRules.normalized(displayed)
	var yaw := float(now["yaw"])
	var pitch := float(now["pitch"])
	var goal_yaw := float(target["yaw"])
	var goal_pitch := float(target["pitch"])
	var dots: Array[Dictionary] = []
	var line := PackedVector3Array()
	var weights := PackedFloat32Array()
	if aim_ring == "tilt":
		for step: int in 8:
			var angle := step * Bar.AIM_STEP
			dots.append({"position": _aim_point(displayed, yaw, angle), "weight": lerpf(1.0, 0.45, absf(wrapf(angle - pitch, -PI, PI)) / PI)})
		for index: int in 49:
			line.append(_aim_point(displayed, yaw, pitch + index * TAU / 48.0))
			weights.append(0.4)
		# The pale ring sits on this ring, at the tilt the mirror goes to.
		goal_yaw = yaw
	else:
		yaw = _level_yaw(yaw, pitch)
		goal_yaw = _level_yaw(goal_yaw, goal_pitch)
		var start_yaw := _level_yaw(float(start["yaw"]), float(start["pitch"]))
		for step: int in 8:
			var angle := start_yaw + step * Bar.AIM_STEP
			dots.append({"position": _aim_point(displayed, angle, 0.0), "weight": lerpf(1.0, 0.45, absf(wrapf(angle - yaw, -PI, PI)) / PI)})
		for index: int in 49:
			line.append(_aim_point(displayed, yaw + index * TAU / 48.0, 0.0))
			weights.append(0.4)
		# The dark dot and the pale ring sit on the level ring.
		pitch = 0.0
		goal_pitch = 0.0
	var traces: Array[Dictionary] = [{"points": line, "weights": weights}]
	return {"dots": dots, "traces": traces,
		"references": PackedVector3Array([_aim_point(displayed, yaw, pitch)]),
		"target": _aim_point(displayed, goal_yaw, goal_pitch)}

## The way a pane at `yaw` and `pitch` faces on the level ring. Tilted past
## the sky or the ground, it faces back: half round from `yaw`.
static func _level_yaw(yaw: float, pitch: float) -> float:
	return yaw + PI if cos(pitch) < -0.001 else yaw

## A point of the turn knob's sign: the side that the mirror faces at `yaw`
## and `pitch`, on a ball round its foot, past the ends of its pane.
func _aim_point(state: Dictionary, yaw: float, pitch: float) -> Vector3:
	var reach := float(state.get("width", 3.0)) * 0.5 + 0.25
	return (state["pivot"] as Vector3) + (Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)).z * reach

## The pale lines of a held knob's sign: the pale part of the knob's mark
## (`_draw_mark` in `world/mirror_bar.gd`), made large at the mirror. Move: a
## line along each way of the ground. Lift: an upright line. A line fades with
## its distance from the mirror, as the dots do. The turn knob's ring is in
## `_aim_sign`.
func _sign_traces(displayed: Dictionary, kind: String) -> Array[Dictionary]:
	var traces: Array[Dictionary] = []
	var pivot: Vector3 = displayed["pivot"]
	for axis: int in ([1] if kind == "height" else [0, 2]):
		var low := maxf(float(level["limits"]["min"][axis]), pivot[axis] - Targets.GUIDE_RADIUS)
		var high := minf(float(level["limits"]["max"][axis]), pivot[axis] + Targets.GUIDE_RADIUS)
		if high <= low:
			continue
		var line := PackedVector3Array()
		var weights := PackedFloat32Array()
		var count := ceili((high - low) / SIGN_STEP)
		for step: int in count + 1:
			var point := pivot
			point[axis] = lerpf(low, high, float(step) / count)
			line.append(point)
			weights.append(Targets.spatial_weight(absf(point[axis] - pivot[axis])))
		traces.append({"points": line, "weights": weights})
	return traces

func _guide_preview_available() -> bool:
	return phase == "preview" and bool(preview.get("enabled",false))

func _set_guide_style(settings: Dictionary) -> void:
	guide_style = GuideStyle.normalized(settings)
	placement_guide.set_style(guide_style)
	_update_guide_view()
	hud.set_guide_state(guide_style,guide_preview_enabled,_guide_preview_available())

func _set_guide_preview(enabled: bool) -> void:
	guide_preview_enabled = enabled and _guide_preview_available() and hud.is_debug_visible()
	if not guide_preview_enabled and guide_kind.is_empty(): placement_guide.clear()
	_update_constellation()
	hud.set_guide_state(guide_style,guide_preview_enabled,_guide_preview_available())
