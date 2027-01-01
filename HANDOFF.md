# Handoff

Current state only, kept under about 150 lines. Git history keeps the rest;
the old traveller is in `docs/art/traveller-handoff.md`.

## Now: the stones (owner, 2026-12-30)

**Read `docs/stones.md` first.** The puzzle was thought again from the ground up in small
sketches. The owner approved the rule ("The rule plays great"), four directions and a
turning view ("Lets try on this first"), trees that block, and the 45 degree view, and
said: "Lets build the sketch first. [...] of course we will need better tutorials and make
the control and stage more intuitive."

- Built: `stones/` (rule, controls, picture), ten stages in `stones/stages.json`, art in
  `assets/sets/stones/`. Start with `-- --stones` or run `stones/stones.tscn`. The game's own
  start, its stages and the bridge are not changed.
- Look (owner, 2026-12-31: "The look is okay"): whole banks of snowy land, and one sheet of
  pond ice as the mirror. Built into all ten stages, with new layouts. A map that changes
  needs its land made again (`art_sources/stones/land.py`).
- **The look is chosen and built** (owner, 2027-01-01, after playing stage 9 on the Mac: "The art is
  amazing, so keep it that way. [...] the edge would be D for dog. Light is 1. Reflection use
  exact."). Do not change the look of stage 9 without the owner. Start it with `-- --stones=9`. The
  four points the owner wanted tuned are done and wait for their eye: the same waves on both sides,
  no clipping on gold that is still good, a separate history of footprints, a softer arm and gaze.
- **Now: better stages** (owner: "The puzzle mechanism is fine as it is", "Just the stages"). No new law for
  the mirror; "fresh snow" was refused. The contraption is the owner's arrow button, whose image sends a
  raft the other way. A sketch with six stages: `docs/trials/mirrored_button.html`; the rule and the
  numbers: `docs/stones.md`, "Better stages". It waits for the owner's word; then it goes into the engine.
- **A look for absolutes**: the owner likes old stone and lit stone; a raft lights up and moves only when its button
  is pressed. But stone in the shape of the land "looked exactly the same as the other structures that we can mirror", and
  the stage did not convince. So three hewn shapes stand in a new trial stage (`docs/art/two-lights/absolute-shapes.jpg`,
  `docs/trials/absolute_looks.patch`, stages 11 and 12; "A look for absolutes" in `docs/stones.md`). Waits for the owner.
- **Half steps and 45 degree turns** (owner: try both): a sketch with nine stages, `docs/trials/finer_moves.html`; "Finer
  moves of the mirror" in `docs/stones.md`. Not in the game until the owner has played it.
- **Speed**: the owner sees about 30 pictures a second on the iPhone. A first round is in, with the same picture; two
  steps that change it a little wait for the owner. "Speed" in `docs/stones.md`. Startup on the phone: after the art (owner).
- **Not decided** (owner, twice): whether the mirror may move while she stands on gold. No new stage
  may need it. `tools/puzzles/` checks a stage both ways.
- The old stone door in stage 9 is still on trial as the way out; the others keep the ring.
- The mirror reflects land however far away it is, also past the edge of the stage. Only its width
  bounds an image.
- A Mac app of one stage: `tools/mockups/mac_app.sh`; the same on the iPhone: `tools/mockups/iphone_app.sh`
  (`docs/art/mockups.md`). "Mirror 9" is on the owner's iPhone beside the old app since 2027-01-01. It writes
  its frame times to `speed.txt` in its own folder: fetch them after the owner has played.
- How to make boards like these: `docs/art/mockups.md`, scripts in `tools/mockups/`.
- After that (owner): better puzzles and tutorials, more intuitive controls and stages.
- The goal (owner, 2026-12-31): an exit, as in Monument Valley; her sister only hinted at, and
  not in every stage. Before, whether to complete the ring is the goal was open.
- OPEN: how these stages join the bridge, the title and the older stages (old rule).
- Refused on the way, do not offer again: square tiles ("very rigid"), separate round
  stones ("disjointed"), ice ground beside the ice mirror ("too much"), a straight-on view,
  the mirror carried by her, a mirror across the whole screen, set spots for the mirror,
  bulky islands, the isles, a lane of light with sharp edges, lines that look as if the ice
  shoots out rays ("a technical indicator"), a ripple that stands up as the exit.
- Speed on a real graphics chip is not measured yet: `tools/mockups/speed.json` does it on the phone by itself.

## Before that: the world comes first (owner, 2026-11-16)

The owner gives no target frame. The agent proposes a style with a proof
frame from the engine, the owner agrees, then the agent builds. Branch
`claude/funny-dirac-7dv0hf`, all pushed. Judge portrait (390x844) first: the
owner expects most play on a phone in portrait.

**In the branch: the pale winter look (owner, 2026-11-17, built).** The
owner chose it over the blue still-water look, and chose mirror glass for
the copy ("Yes, build it"). The rules are in `docs/art/STYLE.md`; the proof
is in `VALIDATION.md`. The still-water rules for the surface still stand.

- Next (2026-12-28): the owner refused the pier and span look for absolutes
  and asked the agent to review the game from the ground up and to point the
  direction. The direction is on trial (`docs/direction.md`,
  start with `-- --meet`); next is the owner's play of its three places.
- Since 2026-12-28, later: the owner wants the look first, then the play. The
  look "Two lights" (dusk here, morning through the mirror) is built for one
  stage, the bridge (`levels/24_bridge.json`, first with `-- --meet`), as a
  proof in the engine: `docs/art/two-lights.md`. Wait for the owner's word on
  it. Do not make more places or puzzle stages until then.
  The owner loves the style (2026-12-28) and said "Nice work" to the glass:
  a true reflection from her hand to the ground, and outside the glass a
  memory in the mist, real where she walks. Asked for then, and built: the
  mirror never tilts, the morning comes out of it in one breath, and she is
  made again from the drawing with motions that join. Then asked for: more
  detail in her, most of all her face, and snow after a reference
  (`docs/art/her/her.md`, "The snow" in `docs/art/two-lights.md`). Both are
  built, and the owner calls her new look "superb" (2026-12-29). Then a final
  review by agents: the direction holds, its repairs are in ("The final
  review" in `docs/art/two-lights.md`, with rules proposed for the next
  places). OPEN by the owner's word: whether to complete the ring is the goal.
  It comes with the puzzle work, which follows the look; do not build on it.
  The bridge has no words any more (owner, 2026-12-29: "Remove the line"): the
  small mirror and its button glow together instead.
  The memory idea still waits for the owner's word.
- 2026-12-29: the isles (`levels/25_isles.json`) were built as a first puzzle around the
  bridge and refused (`docs/direction.md`).
- Build and test in the container, not on the owner's Mac (owner, 2026-12-29: the
  permission prompts got out of hand). Speed on a real graphics chip cannot be
  measured there.
- TO REVIEW with the owner, later: all the words in the game. "Most of the
  copywriting in the game is either too dramatic or doesn't make sense. So we
  will review it later" (owner, 2026-12-29). Until then do not rewrite them, do
  not add new ones, and do not take their tone as a model.
- Since 2026-12-28: the stop at a reflection is out. Two causes: the graph of
  walking routes was made in the frame of the press (now on a worker,
  `core/walk_graph.gd`; ask through `navigation.ready()` or `graph`), and
  shaders were made at the first raise (now drawn small while a place opens,
  `world/first_look.gd`). A new thing that appears later in a place must be
  added to `TwoLights.comes_later`. Numbers in `VALIDATION.md`. The owner
  asked whether an own engine is worth it; the agent's answer is no.
- Since 2026-12-28: the owner finds the stages dull, the play not intuitive
  enough and the art in need of work, and wants one stage refined first, then
  the rest. Direction on trial: the mirror completes what is broken. The
  stage is "The broken bridge" (`levels/16_bridge.json`), rough shapes, last
  in the level list and not in the play order. When a change opens the way
  to the goal, a stage with `"answer": true` answers with light and sound
  (`_answer` in `game.gd`, `answer_wave` in `stone.gdshader`). The end of the
  mirror's reach leaves no line on an absolute (`world/mirror_contact.gd`).
  Open: how an absolute shows that it is fixed; the owner has five mock-ups
  (rooted in the water, another stone, alive, a lit line, rooted with another
  stone). None is in the game. The signing conflict of the iPhone build is solved
  in `tools/mockups/iphone_app.sh` (`CODE_SIGN_IDENTITY="Apple Development"`).
- Since 2026-12-25: the faults of a control review are fixed (`VALIDATION.md`):
  `_near_thin_glass`, `_wait_press`, `_abandon_change`, `_turn_by_key` in
  `game.gd`. Fewer stops are built as a trial (`MirrorRules.stops`, "Stops" in
  `GAME_DESIGN.md`): use it, not `snapped_pivot`, for the direct controls.
  Next: the owner's feel check on the phone.
- Since 2026-11-20: the world floats (owner; `docs/VISION.md`). The water
  is `FLOAT_GAP` (2 units) below the lowest stone
  (`world/trial_lighting.gd`). Each stone and each copy has a soft shadow
  straight below it on the water (`world/water_shadow.gd`;
  `MirrorWorldView` has two and fades from one to the other when the
  mirror comes up or goes down). The frame of the mirror glows (`REST`,
  `HELD` in `world/mirror_frame.gd`) and puts light on the water below its
  edges (`world/mirror_light.gdshader`, `_update_light` in
  `world/mirror_sheet.gd`). "Held" is `_manipulating()` or the desktop
  pointer on the glass (`game.gd`). This is how the mirror shows its
  place: in a lift the plan on the water does not change, in a ground move
  it does. `_fit_camera` also holds the plan on the water. Not yet on the
  phone.
- Since 2026-11-19: the mirror reaches only `MirrorState.depth` along its
  normal (owner); each cut plane faces away from the mean of the fragment's
  corners, not the centre of its bounds; a drop shadow is the block's
  footprint laid on the plane of each top below it. The pane is always 3×3
  and the player has no size control (owner; `docs/VISION.md`). With the
  direct controls every change applies: she keeps her place in the world
  (owner, 2026-11-19: no riding), nothing predicts a fall, and a fall off
  the world goes dark and comes back at the move before (`_fail` in
  `game.gd`). A raise or a lower that takes her ground waits until the
  pane's edge is at her feet (`_direct_wait` in `game.gd`), so she does not
  sink into a copy that is still drawn. The camera stays at 45 degrees and
  the move control stays as it is (owner, 2026-11-20; the rail lock is
  withdrawn). The ball pad of the turn knob went (owner, 2026-11-19); the
  turn knob nudges (trial, owner 2026-11-23: "Try the nudge"): each short
  push is one step of 45 degrees; a tap changes nothing (since 2026-11-25).
  The lift knob works the same way on its one axis (2026-11-25: `lift_by`,
  `_hold_lift`, `_release_lift`, `lift_joinable`; the height moves in
  `_turn_display` by `_heavy_step` with `LIFT_SPEED` and
  `LIFT_ACCELERATION`; at the edge, `_lift_edge` and `bar.bump`). A sign
  stays at least `PlacementGuide.LEAST_SHOWN` (1 s), so a tap shows it. The
  turn moves like a heavy structure (owner, 2026-11-23): about 0.53 s for a
  step since 2026-11-24 (`TURN_SPEED`, `TURN_ACCELERATION` and
  `_turn_display` in `game.gd`). A push that holds keeps the mirror turning
  (`_hold_turn`), and a press while the last turn still moves joins it
  (`turn_joinable`; the bar gets it in `set_state`). The bar sends steps
  and a held way (`grip_aim`, `aim_by`); the game owns the facing. The
  tilt has no stop (owner, 2026-11-25); a turn that applies wraps the
  pitch, so one whole roll is no change. When a held push ends, the
  mirror stops on the facing it turns to then (`_release_hold`), braking
  up to `TURN_STOP` (`turn_brake`); `turn_pushed` keeps it from stopping
  short of what the pushes asked for. The last push of a hold chooses
  the ring of the sign (`aim_ring`). The sign fades in and out
  (`PlacementGuide.show_guides` and `finish`); only a cancel of a held
  change clears it at once (`_cancel_manipulation`).
- Since 2026-11-18: a stone is always its whole source stone, cut by planes
  in the shader (`_cuts` in `world/world_view.gd`); a turn of the view keeps
  one world pivot (`StageCamera.turn`); the bar has a fixed row
  (`MirrorHud.get_bar_centre`) and moves on a spring (`world/mirror_bar.gd`);
  the garden carries snow (`world/garden.gdshader`).
- One colour script, `pale` (`world/trial_lighting.gd`): dark slate water
  that goes into mist. `"light"` in a level file can name another script
  when one exists; none does now.
- The copy is mirror glass (`kind == 1` in `world/stone.gdshader`). The
  summer look and the copies' warm lights are gone. `pane_light` is the
  cool light of the sheet that closes a cut and of the moving edge.
- The garden is `world/garden_backdrop.gd` with `world/garden.gdshader`
  (unshaded, its own light). Four sides, each one mesh; `_face()` shows a
  side by the direction of the view (`SHOWN`, `GONE`) through a screen in
  the shader (`shown`, an instance uniform). The ground past a far corner,
  and the wall that runs on past a near corner, are parts of their own
  (`_past_corners`). The lit window gives `ice.lamp`. A place with a
  `story` has no garden. The garden is not on `MIRRORED_LAYER`: its image
  in the water read as a ledge along each wall.
- In a tall frame the place sits lower (`LOW_IN_TALL_FRAME`,
  `world/stage_camera.gd`), only into free room of the play area.

**The owner's words for it (2026-11-16):** water stays the floor; the camera
keeps its angle (a lower one shows no horizon and thins the tops); the
garden stands up round the pond. "Girls' Last Tour" is the reference for
feeling; "The Place Promised in Our Early Days" is a draft reference
(`docs/VISION.md`). The owner doubts that the mirror reads as a reflection
and that a summer copy reads as one; summer on the copy "is not a must".
The owner agreed to the proof's direction ("more work on the background").

**Play test with one person (owner, 2026-11-17): the marks are set aside.**
A player who moves the mirror understands the cut without a mark. The four
sketches that tried to explain it are not in Git and stay as a record in
`test-output/polish/`: `rules-proof` (a lane), `shaft-proof` (a box on the
pane), `glass-proof` (the image only in the glass) and `follow-proof` (the
view follows the girl, with a tint per world). `VALIDATION.md` has what
each showed; readings of stills gave 3 to 5 of 10 for the rule each time,
so do not tune marks by stills. The owner's words are in `docs/VISION.md`:
the world keeps its colours; only the reflected structures look different,
and that look must read as a reflection, not as a structure that is not
confirmed. Two limits come first now: the control (a drag keeps one axis;
the turn handle is hard to use; no turn about all three axes; 45-degree
turns come back later) and the look of the reflection and of the girl.
Later stages will use the properties of a mirror image (opposite rotation,
mirrored arrows). The agent proposed this order: a control sketch to play
(a free drag on the ground, a grip for height, a turn in 45-degree steps on
the pane), then the look of the reflection judged in motion (a solid copy
of the same material, with marks that show the flip), then the garden. The
owner chose control first.

**The pill bar is built (2026-11-17), the owner's design, DECIDED in
`docs/VISION.md`.** It is the one control of the mirror: a glass bar below
the stage with two knobs (turn, lift; the move knob went on 2026-11-18,
because a slide on the glass moves the mirror); a held knob uses the full
screen, and the turn knob nudges in steps (since 2026-11-23); a round mirror button
opens into the bar; a red button lowers the mirror. Sizes are in points:
one unit is one point on every platform (`game.gd`), and a desktop window
opens phone-shaped (`app.gd`). Code: `world/mirror_bar.gd` draws it and
reads the finger; `game.begin_grip`, `aim_by`, `lift_by`, `end_grip` change
the mirror. The arrow (`world/mirror_arrow.gd`) and the corner mirror
button are removed. Tilt and 45-degree turns are permitted on each
stage. `tests/mirror_bar_tests.gd` presses the bar with real mouse events.
The two view buttons at the bottom left are removed too (owner): the
sideways swipe turns the view, and keys Q and E stay.
The earlier sketches (`pill-proof-sketch.patch`, `control-proof-sketch.patch`
in ignored `test-output/polish/`) are a record only. The owner's working
tree can have a sketch applied; do not reset it.
The Undo button is a button of the bar, to its left (owner).
**The prompt is one short line above the bar (2026-11-17), DECIDED in
`docs/VISION.md`.** No card; six words or fewer; a prompt can name a control
of the bar (`"control"` in the level file), and that control gives ripples
and a finger mark (`MirrorBar.hint`). The hints of the game use the same
line. A prompt waits while the stage's name shows. The last stage has no
prompt. The pond's prompt has the new look but its text is not changed (the
pond is on hold).
Attention to detail is now a rule (`docs/VISION.md`, "Rules for every
moment").

**Three refinements (2026-11-17), in the branch code:** the first raise of
the mirror is in front of her, across the way she looks; a tap too near an
edge walks to the nearest place she can stand on; the Walk starts and stops
on a passing pose, so her legs do not snap; she walks with no ease to or
from a stop (owner). See `VALIDATION.md`.

**Set aside until the world is agreed:** the proposal "the light lies on
the water" (`test-output/polish/portrait-light-sketch.patch`,
`VALIDATION.md`).

**A change follows the pane (owner, 2026-11-12, built):** the mirror's effect
reaches as high as the pane's moving edge. `world.reveal_along` in
`toggle_mirror`; `reveal_plane` in `stone.gdshader`; `sheet.sink()`. A slide
of a raised mirror still changes at once. Moving on still uses `reveal_from`.
**The cut is closed (owner, 2026-11-17, built):** a block is a shell, so
`stone.gdshader` draws each point of its inside as the point of the cut in
front of it: a sheet of the pane's light at the moving edge, bare stone at
the mirror's own cut. The cut keeps the depth of the far side of the block
(a depth write also closed the cut in front of the near sides), so a thing
inside a block can show on it. The drop shadows come in with the
second half of a change (`shown` in `drop_shadow.gdshader`).

How the look is made, where `STYLE.md` does not say:

- `world/ice.gd` and `ice.gdshader` are the water (names kept), unshaded. A
  second camera draws `MIRRORED_LAYER`: the stones, the pane's glass, the
  reeds. Their shaders write the image by `world/water_image.gdshaderinc`
  (gone 1.1 above the water); the water reads from its brightness how much
  is left. `ice.ring(at)` makes a ring (`toggle_mirror`, `_track_fall`).
- The sun stands at 39 degrees, so a top is lighter than a sunlit side.
- The lowest ground stands in the water (`ICE_CLEAR`); a block cut at an
  angle keeps the old plain shape; a place with a `story` gets no reeds; the
  girl's shade comes from the shader global `walker_at`. Captures: `tests/capture_stage.gd` (`--turns`, `--motion`,
  `--nudge`, `--rise`).

Changed without the owner's word, to confirm or reverse: the girl's colours
are taken down by 0.64 (`TONE_DEEPEN`, `world/character_visual.gd`); the
pane's frame is pale, not brass; the girl has no image in the water; the
snow is sparse; the hidden-ground ghost is clear (`HIDDEN_FILL`,
`world/world_view.gd`) and the mirror's guide lines very faint;
`docs/VISION.md` calls the ice the first mirror, and now water lies on it.
The pond and the first scene share the look; nobody has looked at them.

**For the interface polish round** (owner, 2026-11-11: not now): at 844x390
the hint card covers the girl, the mirror and both of its stones. Capture
with `--size 844x390` and no `--clean`.

**The camera** fits the points that are drawn (each solid, the mirror with
room for one step, the goal, the girl): `world/stage_camera.gd`,
`_fit_camera` in `game.gd`.

Also open: the colour script cuts when moving on; the reeds appear at once
with a new place; the title screen was not checked. Frame time on the Mac
(M2 Pro): 2.0 ms at 1152x800, 4.4 ms at 2532x1170. **No phone has run this.**

Open with the owner: approval of the frame; the three faults; the colour
script per stage; where her sister shows; vistas between puzzles; level
names (proposed 2026-11-09: Fresh Snow, Borrowed Ground, Still There, Just
Enough, The Other Way, Side by Side).

**On hold: the first scene.** The pond story place (`levels/00_pond.json`,
`world/prologue.gd`, `docs/briefs/the-pond.md`) gives away too much story.
The owner (2026-11-17): it is also poorly choreographed and will be made
again, later. Direction: she only wakes up; nothing is explained; she shows
her urge to find her drowning sister and picks up a mirror that her sister
possibly left (`docs/VISION.md`, "First five minutes"). Do not build on the
pond until the owner resumes it.

## What the game is

A calm spatial puzzle: one mirror panel copies the geometry in its aperture
to the other side, and the copy is real ground. `docs/VISION.md` sets the
feel; `GAME_DESIGN.md` has the rules.

## The stages

Levels are JSON in `levels/`: axis-aligned boxes (`originals`, `absolutes`),
`start`, `goal`, `mirror`, `limits`, `kill_y`, `title`, `objective`, optional
`prompts`, `props`, `story`, `untitled`, `goal_hidden`. `game.gd` holds
`PUZZLE_PATHS` (play order) and `LEVEL_PATHS` (that plus the fixtures); the
puzzles must stay at the front.

| play order | file | title | teaches |
| --- | --- | --- | --- |
| 0 | `00_pond` | The pond (untitled) | story place, on hold |
| 1 | `13_first_steps` | First steps | walk; turn the view to find the goal |
| 2 | `01_route` | A place to stand | make, move and place a mirror |
| 3 | `08_reveal` | The path beneath | lowering the mirror restores the ground |
| 4 | `11_aperture` | Only the ground | the frame decides what is copied: lower the mirror |
| 5 | `14_turn` | Another way round | turn |
| 6 | `15_together` | Together | turn, lower the mirror, a safe fall |

Fixtures (`is_test`): `02`–`07`, `09`, `10`, `12_block_gallery`.

## The code, briefly

- `main.tscn` runs `app.gd`: title, save (`core/tutorial_progress.gd`),
  music, settings, `game.story = true`. `Game.new()` alone (all tests) starts
  at stage 1 with the debug UI and no story.
- `game.gd`: levels, the mirror, phases (`play`, `preview`, `transition`),
  prompts, moving on (`_begin_sweep`, `ADVANCE_PAUSE` 1.2 s).
- Direct mirror controls (`game.direct_controls`, on in the app): the bar
  (`world/mirror_bar.gd`) raises and lowers the mirror, and its knobs move,
  turn and lift it; Undo takes it back. `GAME_DESIGN.md` has the rules.
- `world/world_view.gd` draws one mesh per solid; `world/block_set.gd` sets
  the kind on `world/stone.gdshader`; `world/stone_mesh.gd` is a whole
  stone's shape; `world/trial_lighting.gd` is the light and the colour
  scripts; `world/ice.gd` is the water and its mirror image;
  `world/pond_scenery.gd` is the reeds round a place.
- `world/character_visual.gd` says which motion the girl plays
  (`assets/character/her.glb`, 0.8 u); `world/her_motion.gd` makes one body of
  them (joins, feet, head, hair and coat). Sources and scripts are in
  `art_sources/her/`; read `docs/art/her/her.md`. `girl.glb` and
  `traveller.glb` are old and unused by gameplay.
- `world/place_props.gd`: grey-box props; `world/prologue.gd`: the pond.
- UI: `ui/style/` tokens, `ui/motion/motion.gd` verbs (press, appear,
  dismiss, settle, swing 0.6, reveal 0.8, breathe 1.6, transition 1.6). Use
  them; no raw tween timings.
- Sound: `world/sounds.gd`; WAVs from `art_sources/audio/generate_sounds.py`.

## Decisions. Do not reopen them without the owner

- Multi-mirror is coming but may be limited to set pieces. Build on one.
- Build puzzles on geometry, not scarcity.
- Only the lower boundary kills. Height never hurts.
- Stages join by moving on: the next place grows from her feet.
- Prompts show once, are saved as done, and **?** replays them.
- Release builds are a normal game: settings only, no dev tools.
- Our own art first; CC0 kits for iteration and reference.

## How to run and check

On the Mac, see the appendix in `AGENTS.md`; use
`/Applications/Godot.app/Contents/MacOS/godot` in place of `$G` and drop
`xvfb-run -a`. In the cloud container:

```bash
G=<scratchpad>/godot/Godot_v4.7.2-stable_linux.x86_64   # downloaded per session
$G --headless --path . --editor --quit                  # import changed assets
$G --headless --path . -s res://tests/<name>.gd         # most tests
xvfb-run -a $G --path . --rendering-method mobile -s res://tests/tutorial_playthrough.gd
xvfb-run -a $G --path . --rendering-method mobile -s res://tests/capture_stage.gd -- --level 01_route --out /abs/dir --clean 1 --turns 1
```

Tests are in `tests/`; `run_tests` is the main one (≈690 checks). Run only
the one that covers a change. `VALIDATION.md` records what was checked.

## Traps

- **The cloud container's software renderer can drop the sun.** With shadows
  or fog on, default Burley diffuse gets no directional light under llvmpipe;
  Lambert works. Metal on the Mac is fine with both (checked 2026-11-10), so
  this matters only for cloud captures.
- **Vertex colours reach a shader as written**, not converted like a
  `source_color`. `scenery.gdshader` converts them itself.
- **The first capture after a script change can miss the mirror's raise.**
- **A transparent quad under the girl did not draw** (cause unknown); her
  shade is painted in the stone shader instead.
- **A shader the mirror camera draws must use `water_image.gdshaderinc`**,
  or its image shows at full strength at any height. A `StandardMaterial3D`
  cannot, so keep such a thing off `MIRRORED_LAYER`.
- **Headless frames run uncapped.** A test that waits for walking must count
  `physics_frame`, not `process_frame`.
- **Godot's glTF import drops the first mesh part's vertex colours.** Put a
  part without vertex colours first, or keep colour in materials.
- **A direct change applies a few frames after release.** Wait for `phase` to
  leave `"preview"`, not just for `pending` to empty.
- **A new mirror starts at her feet height**, not the level pivot. Prove a
  stage with `create_at` in the solvability harness, not `place`.
- **She cannot walk off an edge.** A fall happens only when the ground under
  her is removed.
- **The view turn carries over between stages.**
- **A `--script` run must call `quit()` on every path.** Use `timeout`.
- **The App pauses the game behind the title**; wait out the 1.6 s sink.
- **A test that completes a puzzle sets `game.auto_advance = false`.**
- **`load_level` sets the phase to "play".** A new phase must be added to the
  guards in `undo`, `_pointer` and `turn_camera`.
- **A moved block view needs its own transform in the material mapping**
  (`(transform * material_to_world).affine_inverse()`).
- **A `mat4` uniform takes a `Projection`.** The engine erases a
  `Transform3D` there when it lists a material's properties; `duplicate()`
  does that.
- **A resize is dropped while the camera blends**; scripted solves wait.
- **Exports leave out `art_trial/` and `assets/reference/`.** Never load from
  them in game code.
- **Blender 5 actions are slotted**: walk `layers` → `strips` →
  `channelbags` → `fcurves`, and set `animation_data.action_slot`.
- **The WAV import loop enum is one off**: `edit/loop_mode=2` is Forward.
- **`art_sources/traveller_animated/traveller_animated.blend` is the owner's.**
  Do not change or commit it without asking.
