# How to make mock-ups of a look

The owner on the first boards made this way (2027-01-01): "These mock-ups are really nice."
Use this when a look has to be chosen before it is built: a material, an edge, a light. The
mock-ups are stills from the game's own engine, so what the owner picks is what the game can
show. No image generator is used.

![The board of the gold's edge](mockups/gold_edges.jpg)

The owner asked for a better edge after this board, saw a second one, played all looks as switches in a
Mac app, and chose: edge D, light 1, the exact outline. Playing decided it, not the pictures alone.

## The way of working

1. **Sort the owner's words first** into what to keep, what to go back to, what is refused and
   what is asked. "Keep" and "go back" are the base of every picture. Nothing refused comes
   back in a new dress (the lists are in `HANDOFF.md` and `docs/stones.md`).
2. **One question for each board.** The example has two: how the gold ends, and how far the
   light reaches. Never mix them in one picture, or the owner cannot say which part they like.
3. **Three looks that are truly different**, and the present game as the first picture. Each
   look needs one idea that can be said in a few words ("layers of snow", "thin fade", "cut by
   ice"). Three strengths of one idea are not three looks.
   **When the owner says "better", ask agents for ideas** before you draw more of your own: three or
   four at the same time, each with another view (art director, naturalist, player, shader artist),
   the same short brief (the rule, the pictures, the owner's words, the refused list, what can be
   built) and "three ideas, best first". What all of them name alone is the real fault. Build
   the best three, drop what looks wrong in the engine, and let another agent judge the rest.
4. **Work in a copy.** The game does not change until the owner has picked.
5. **Make the looks as switches in one shader**, not as three copies. Then everything else is
   the same in all pictures, and one script takes them all at the same moment.
6. **Reach the moment as a player does**, with a finger that slides and taps. The picture then
   shows a state that the game really has, with her pose, the lines and the wave in it.
7. **Look at small pictures yourself, and repair, before the full ones.** Plan for two or three
   rounds. Crop close: faults in an edge do not show in the whole view.
8. **Make the board for a phone:** the same crop for all, a letter or number and a short name
   above each, two columns at most, under 400 KB. Letters for one board and numbers for the
   other, so that an answer can be "A and 2".
9. **If the question is about movement, add a short clip** with the looks one under the other
   at the same moment. The stills could not show that the light changes its length; the clip did.
   **Look through the clip picture by picture before you send it**, and let the thing that moves
   meet all that it can meet: other land, a tree, the door, her. The owner found two faults in the
   first clip that no still had shown: land in the ice that is not reflected, and real land that
   broke through the gold. Ask at each picture: does the rule say that this is here?
   Compare each picture with the one before it, too: a jump of one picture is easy to miss by eye,
   and may be a fault of the game itself (a diagonal drag was).
10. **For a rule or a puzzle, no picture is enough:** make a small browser sketch at 45 degrees that can be
   played, before any art. Example: `docs/trials/mirrored_button.html`. Let a script play each of its stages to the end.
11. **Send the pictures with an opinion:** what each look does well and what it costs, which one
    you would take and why, and one question at the end. If a look promises something that the
    rule does not do, say so. Then wait.

## The steps, with the scripts

The scripts are in `tools/mockups/`. `G` is the Godot program (`HANDOFF.md`, "How to run and
check"), `W` a working folder outside the project that does not exist yet.

```bash
mkdir -p $W && cp -a . $W/game && cd $W/game      # the copy; with .godot, or import it first
# Only for the example, whose chosen look is in the game now: the game as it was then, and its looks.
git checkout -q 1334402 && git apply docs/trials/stage9_looks.patch

export GODOT=$G
SIZE=half tools/mockups/render.sh . $W/pictures my_looks.txt             # for your own eyes
SIZE=full tools/mockups/render.sh . $W/pictures my_looks.txt             # for the owner
SIZE=small EVERY=1 tools/mockups/render.sh . $W/pictures my_clip.txt     # moving pictures
python3 tools/mockups/board.py my_boards.json $W/pictures $W/out
```

- **The looks file** has one line for each picture: `name | switches | what the finger does`.
  The words for the finger are at the top of `film.gd`. Example: `tools/mockups/stage9_looks/`
  (`stills.txt`, `clip.txt`, `boards.json`, `clip.json`), which made the boards and the clip
  that the owner chose from.
- **The switches** are plain shader uniforms, for example `uniform float edge_kind = 0.0;`, with
  0 for the game as it is now. Put them in `stones/look.gdshaderinc`, which all shaders of the
  stones include. `film.gd` sets them on every material, and stops if no shader knows the name.
- `film.gd` plays the stones only (`StonePlay`). For another kind of stage, change the lines in
  `run()` that make it.
- Without a graphics chip, four full stills take about a minute and a small clip of three about
  four. Run clips in the background. To check a movement, `EVERY=4` takes only each fourth picture.
  Name single looks at the end of the line to take only those again.

**When the owner has to play to decide**, make a Mac app with the looks as buttons. It works here,
without a Mac:

```bash
TEMPLATES=$T LEAVE="assets/sets/bridge/*,assets/sets/isles/*,assets/materials/*,levels/*" \
  tools/mockups/mac_app.sh . $W/app tools/mockups/stage9_looks/tryout.json "Mirror Stage 9"
```

- `$T` holds `macos.zip` out of Godot's export templates of the same version (the `.tpz` on the
  release page is a zip; check it against `SHA512-SUMS.txt`). `LINUX=1` makes the same game for this
  machine: start it with `xvfb-run` and look at it before you send the app.
- The switches are in `tryout.json`; the shell round the stage is `tryout.gd`. An empty list of
  switches gives the stage alone.
- The app is signed without a certificate. A Mac with an Apple chip starts nothing that is not
  signed at all. The owner still has to allow it once: System Settings, Privacy & Security, Open Anyway.
- On the owner's iPhone, in place of the Mac: `tools/mockups/iphone_app.sh` (its first lines say how). It runs
  on the owner's Mac with the phone connected, signs the app with the owner's own team, and installs it under
  its own name beside the game. It needs about 1 GB on the Mac's disk while it builds.

Keep afterwards: the looks as a patch in `docs/trials/` (in the copy: `git diff -- stones world`), the boards as JPG, and the owner's answer in `docs/stones.md`. Delete the patch when
the chosen look is in the game. The clip is not for Git.

## What made these looks work

- **Colour a thing that goes into the water with the water's own colour.** The foot of the gold
  calls `lake()` for the spot where it stands. A colour chosen by hand gave a pale band there.
- **Keep the lip, lose the foot.** The outline is read at the top. A thin bright line along
  the fold (`exp(-pow((fold - 0.055) * 50.0, 2.0))`) makes it finer than any fade does.
- **A cut by ice has to look like the ice beside it:** dark and blue, clear at the foot, with few
  thin cracks. The first try was pale with a strong pattern and looked like marble.
- **The water has to agree with the edge.** Lines that turn round a cut make a shore of it.
- **Draw a fine line for each dot, not for each corner of the mesh.** The height map gives how far a
  point is below the top (`below`); `fold`, which runs between the corners, made the line jagged.
- **Uneven edges come from the noise that the game already has**, in wide, low waves. Strong noise
  on an edge looks torn.
- **Quiet light is a low, even strength with soft ends**, and more only by the land. Judge it
  beside the present game: what is right close up is often too strong in the whole view.
- **Say what the rule says.** The best reach for the light is the one the mirror really has.

## Traps

- `cp -a . $W/game` into a folder that exists puts the copy one level deeper.
- An include into another shader can clash in its names (`light`, `wide`). Rename in the copy.
- `skip` stops the drawing and `film` starts it again. Without `film` a shot is black or old.
- Give the play time to rest (`wait:30` to `wait:50`) before a shot, or the lines still run.
- The falling snow is different in each picture. That is not a fault of the look.
- `--clean` hides the row of stage buttons of debug builds; `render.sh` sets it.
- After an error in a shader a picture can still come, without the broken part. `render.sh` reads
  the log and says FAILED; the log is beside the pictures.

## When another way is better

- **A new rule or a new puzzle:** a small sketch that can be played in the browser, at 45 degrees,
  before any art. The rule of the stones was found and approved that way.
- **A new thing** (the door, the ice): a drawing by code first, then model it in Blender
  (`docs/art/blender-workflow.md`) and show it in the stage.
- **The final look in the game** still needs the art gate of `AGENTS.md`: a picture beside the
  target, a reviewer who did not make it, and the owner.
