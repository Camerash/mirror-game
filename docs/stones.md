# Stones: the rule, the stages and how they are built

The owner on the sketch of this rule (2026-12-30): "The rule plays great", then, with
the turning mirror: "This plays great. For the first time I think I am learning how the
mirror world works. Of course better puzzle design is needed. Lets build the sketch
first." It replaces the isles, which the owner refused (no clear logic, no absolutes).
The older stages and `GAME_DESIGN.md` keep their rules until the owner decides.

"Stone" here means one place of the grid. Since 2026-12-31 the land is drawn as whole
banks of snow, not as separate stones, and the mirror is a sheet of ice.

Start: `godot --path . -- --stones` (`--stones=4` for the fourth stage), or run the
scene `stones/stones.tscn` in the editor.

## The rule

Decided by the owner:

1. Blue stones are real. They never move and never change.
2. The mirror is small: two stones wide. The finger slides it, and it turns to four
   sides. "I think the stage should be able to turn and the user should be able to rotate
   the mirror freely in 4 90° angle. This is a design choice I believe, where we will
   limit the player else where with stage design. Lets try on this first."
3. A stone with a tree is blocked.
4. The view stays at 45 degrees ("Keep 45.") and a swipe turns it to four sides.

The rest of the rule as the owner played it:

- The mirror sees only the blue stones straight before its glass: as wide as the glass, and
  however far. Until 2027-01-01 it saw three places deep, and that cut an island off at the
  edge of the stage ("We should not pose a restriction like this"). All ten stages keep
  their fewest moves without it.
  Their images are gold and stand on the other side. She can walk on them. There is no
  image where a real stone stands. The image of a blocked stone is blocked. If a tree's image
  comes to her while she stands on the gold, the tree gives way (2027-01-01).
- She walks where stones touch by a side, also through the mirror, from either side of
  it. She has no reflection.
- When the stone under her goes, she falls, the picture goes dark, and she and the mirror
  are back at the move before. No move is refused. Undo and Start again are always there.
- The stage ends when she stands on the real ring; in stage 9 she goes out through a door.

## The goal: a way out (owner, 2026-12-31)

"It can be something not so tangible. Just like Monument valley, maybe just an exit." Her
sister "should only be hinted at. Not the goal for all stages." Of the exits drawn for it
the owner refused the ripple that stands up and asked to try the old stone door
(2027-01-01). It is ON TRIAL in stage 9; the other stages keep the ring until the owner
decides.

- One tall worn stone with a low arch, on real land, facing the way she comes. It fills a
  place, as a tree does: she cannot pass it, and its image blocks too. She stands on the
  place before it (the ring of the map). Its light is pale: neither the dusk nor the gold of
  the mirror. Its image is a gold stone with nothing in it, so only the real one leads out.
- She comes to it, the light runs out through the lines cut round it, she stands still for a
  second, and then she walks in and the light closes over her. A touch on the door sends her
  there.

## One stage first (owner, 2027-01-01)

"Keep refining this until we build into other stages, because [...] the other stage are not
ready yet. The other stage are just like trial versions, and I don't think the puzzle
themselves are very satisfactory. So let's try to focus on refining this on a single stage
first." The one stage is 9. Do not work on the other nine.

Proposal of the agent, built: if the mirror slides along itself and the same image stays
under her, she keeps standing. In the sketch every move made her fall. She is not carried:
along the glass an image keeps its place, and only the part of it that shows changes. The
present stages 8, 9 and 10 cannot be solved without this (stage 9: three of its four moves).
In 89 random layouts it opened 21 that had no way, and made none of the other 68 shorter
(2027-01-01). OPEN: the owner likes it and asks whether it limits the puzzles. To the owner
it looks as if she rides the gold like a ship.

### The look is chosen (owner, 2027-01-01, after playing the Mac app)

"The art is amazing, so keep it that way. And my final choice would be, the edge would be D for
dog. Light is 1. Reflection use exact." It is in the game, without switches:

- **Edge D.** Where only the mirror ends the gold: a clear cream lip, and under it an amber side
  that turns into the violet of the water. Keep the lip clear and lose the foot.
- **Light 1.** The morning on the water follows the land that is mirrored, and its image.
- **Exact.** The gold has the outline of the land that it shows, moving or not. A thin line of water
  stays between it and real land, and she steps over it. Only real land takes something from it.
- The ice shows its morning water and only the land that comes out of it, as wide as the mirror
  ("the reflection should be bound by the mirror's dimension").

Do not offer again: the other edges (A, B, C, E), light 2 and 3, gold that grows to meet real
land, gold that melts into the water. The boards are kept as an example of the method:
`docs/art/mockups.md`. One idea is kept for later: the mirror as a portal to a whole mirrored world
(`git show b037b4a:docs/trials/stage9_looks.patch`, `picture()` in `stones/ice.gdshaderinc`).

### What the owner asked to tune then, and how it is now

- **The same waves on both sides.** The water round the gold is the water round the land, turned
  over by the mirror: the same lines at the same moment (`from_pane`, `stones/lake.gdshaderinc`).
  So the gold's lines are its land's. Two things follow: there are fewer long lines beside the ice
  than in the boards, and where the land's lines run on past a cut, the gold's do too.
- **She clipped through gold that was still good.** All the gold went under the lake together when
  one part of it met real land. Now each piece goes alone (`_sink` in `stones/place.gd`), and the
  piece that carries her stays up. A fir or a door on the gold goes down and comes up with its land;
  it does not shrink.
- **Footprints.** Her real steps show on the land and in its image. Her steps on the gold show only
  on the gold. They belong to the mirrored world, so they are kept when the mirror moves and are
  there again when that part is mirrored again (`beyond` in `world/snow_prints.gd`). Start again clears
  both; a fall or Undo leaves none of a step that did not happen.
- **Her arm and her eyes.** Her eyes go first, then her head, then her hand. The hand follows the
  mirror late and softly, sinks a little when the mirror waits, and sweeps with a turn
  (`reach_much`, `reach_turns` in `world/her_motion.gd`).

**STILL OPEN** (owner: "I want to stress that I haven't decided"): whether the mirror may move while
she stands on the gold. The game allows it as long as gold stays under her. Do not build a stage that
needs it, and check each new stage both ways. Stages 8, 9 and 10 cannot be solved without it.

## Better stages: the arrow button (2027-01-01)

The owner, asked about a new rule ("fresh snow", refused): "I don't mean the puzzle mechanism is
weak. Just the stages. The puzzle mechanism is fine as it is. We have contraptions designed already
to deepen the stages. Like, a button with a left arrow in real realm to control a mechanism, but
reflected it becomes right arrow and does the opposite. We also need a look for absolute in this
case, or is that ruled out?"

So: no new law for the mirror. Stages get deeper with contraptions that use what a mirror image is.
Absolutes are not ruled out; only the joint of pier and span was refused.

AGREED: the button and its turned arrow, as quoted. PROPOSED, in the sketch to play
(`docs/trials/mirrored_button.html`, open it in a browser):

- The button is on land, so it has an image like all land. She presses it by stepping on it.
- It sends a raft along its line, to the end that the arrow points to. Its image sends the raft
  the way that the arrow of the image points.
- The image is a true one: an arrow that points at the mirror or away from it is turned round, and
  one that runs along the mirror is not. (Stage 5 is about that.)
- The raft and the place of the door are absolute: no image, and no image where they are.
- Six stages, with 0, 1, 2, 3, 4 and 4 moves of the mirror. All but the first cannot be solved
  without the turned arrow. None can be lost for good. None depends on the open question above.

Found with a search of every position (`tools/puzzles/`). Of the present ten stages, 1 to 7 fall to a
player who only tries in 3 to 35 moves; 8, 9 and 10 cannot be solved without moving the mirror while
she stands on gold. The new stages 3 to 6 take such a player 59 to 300 moves.

### A look for absolutes: B, a block with a step (owner, 2027-01-02: "let's go for B")

First round (`docs/art/two-lights/absolute-looks.jpg`): old stone; old stone and a raft of logs; stone with the door's
light in its lines. The owner (2027-01-01): "I like both the lit stone and the old stone. And the lit stone is probably if
it were to act as a stone raft, then possibly it only lights up and moves when the buttons are stand and pressed.
[...] The left-right mirrored button is one thing. The look and feel of absolute object is another. And I don't think
the stage convinces the player that there are something as absolute and cannot be reflected. [...] it just looked exactly
the same as the other structures that we can mirror, so we probably need a visual distinction there."

AGREED by that: old stone; the raft is that stone, and its lines light up only while it answers its button. The slab
in the shape of the land is out.

![Three shapes of old stone beside snowy land, before the mirror](art/two-lights/absolute-shapes.jpg)

B IS CHOSEN; it is not in the game yet. Land is grown, round and snowy; what is absolute is hewn, has corners or a drum, steps
up out of the water and never has snow where she walks. A: two standing stones. B: a block with a step (the agent's
choice: it reads from every side, hides nothing, and the raft can have the same shape). C: a round drum.

What should convince is the stage, not the shape alone. In the trial stage (12) land and old stone stand side by side
before the mirror. The land gets the morning on it, rings in the water, and its gold image. The stone stays grey, and
behind the glass there is a dark gap in the light where its image would be. As the mirror passes, land after land comes
and goes and the stone never does.

Six agents that knew nothing of the game saw one still each, two for each shape. All six said that the round
snowy stones are copied and the grey carved ones are not, and were 6 of 10 sure. What they named, for the real stage:

- The stone stands so near the glass that it hides the place where its image is missing. A teaching stage should
  have it a place farther away, so that the gap is open to see.
- The snow on the roof of the door blurs "snow means copied". To ask the owner; the door's look is theirs to change.
- A: the posts hide land and look like switches. C: the rings look like a target, and like the rings in the water.
- Some took the gold for a real stone behind clear ice. In the moving clip it comes and goes with the mirror.

The looks are kept as `docs/trials/absolute_looks.patch` (for a copy of the game at the commit that brought it; stages 11,
the raft, and 12; switch `look=0`, `1`, `2`). Shapes and light come out of `art_sources/stones/abs.py` in the patch and
`land.py`, run as `door.py` is.

Next, when the owner has played it: the stages in the engine (buttons and rafts in `stones/rule.gd` with
tests, land and stones made as in `art_sources/stones/`), then a second contraption: a mechanism that
turns the other way in the image (`docs/VISION.md`).

## Finer moves of the mirror: half steps and 45 degrees (2027-01-01)

The owner: "see whether we can do a half-step movement instead of a full step [...] currently we can only
place the mirror 1 step apart, and that means the reflection is 2 steps away", and "we have experimented and
implemented 45-degree mirror rotation instead of a 90-degree rotation, so we'd like to try on that as well."

The owner (2027-01-02), after the sketch: "45 degree and half step probably is required, but let's wait for a stage that
actually needs them, because I think if we design 45 degrees, then the arrow button would have a lot more edge cases."
So: no slanted mirror in a stage with an arrow button for now. Not in the game yet. A sketch to play has a switch for each (`docs/trials/finer_moves.html`,
nine stages). PROPOSED in it:

- Half steps only through the glass, towards what it shows or away. Then an image can lie on every place
  of a line; with whole steps it skips every second one. Along the glass the steps stay whole: half a step
  there would cut land in two.
- Turns of 45 degrees put the image on the diagonals too, and a bank that lies along x comes out along z.
  Seen from the 45 degree view, a glass that stands edge-on opens land and image like a book.
- With both, the glass can stand across the middle of a place. She walks through it there, and does not stop
  in it. The mirror never comes to rest on her, a tree, an old stone or the door, but on the nearest free place.

What it gives, by a search of every position: all nine stages have no way with the present moves, and each
needs the step that it is there for (1 or 2 moves of the mirror, 8 to 212 for a player who only tries). Of
random stages it opens few: half steps 0.5 to 2 in a hundred, turns of 45 degrees 2 to 6, both about 6.
So it is not that stages become easy; there are new kinds of them. The agent's opinion: 45 degrees adds most, since
one sees what it does. Half steps are small and hard to see, so they should come with a stage that asks for them.

If it goes into the engine: `StoneRule.rest` names the stops; `StonePlace._trail` has whole corners and quarter
turns written into it and must ask the rule; at 45 degrees the images read both morning lights (`over_x`).

### Every bridge, one island: a new stage 9 (2027-01-02, to play)

The owner: "stage 9 [...] doesn't really place the strength of the mirror's reflection, but rather it's more like, okay,
stepping onto a reflected island and slowly nudging the mirror over, which I don't think is the solution that we are
looking for." And on the finer moves: "maybe add half step and 45 degree first, and redesign a stage, and see whether
the puzzle plays well with the both options enabled". A search had shown it: the present stages 8, 9 and 10 have no
way at all unless the mirror moves while she stands on gold.

PROPOSED, in the sketch `docs/trials/one_island.html` (three stages: a small one before, the new 9, a harder one after):

```
. . S . . *      # land, S old stone, a her on old stone, * the door on old stone
. . . . . .      The mirror starts at 3, 2 and looks slantwise between x and z.
. S . . . .
. . . . . .
. S . # # #
. . . # a .
```

- The strength of a mirror is that one thing can be seen from many sides. So there is one island, and it is every
  bridge. She rests on a stone and sets the mirror anew.
- Four moves of the mirror, and only one order of stones: (2.5, 3.5) straight; turned by 45 degrees on the spot; (3, 2);
  turned by 45 degrees again at (3.5, 2). Whole steps alone, or quarter turns alone, have no way.
- It opens with a bridge in sight that she cannot get to, between two stones. It is the third of the four, and she has to
  take it apart to get there. That is the thought of the stage: it belongs in the middle, so one comes before it, one after.
- She begins on an old stone that stands in the notch of the land. So she has stood on stone before she needs to, and the
  image has a hole where the stone is: land and absolute side by side, as the owner asked ("convince the player").
- She can always go back, and no place is lost for good. One who only tries needs about 130 moves that open something.
- It is sound with either rule for the gold under her. Where the gold slides under her, as in the game now, 739 of the 2,584
  stages that the search found have a shorter way; of 39 versions of this stage with four moves only one layout had none, and this
  is it. So the owner's open question can stay open. (`tools/puzzles/island.cpp`, `finer_ride.cpp`.) The sketch has a switch;
  it starts with "she falls", the agent's advice.
- New in the sketch: rings go out in the water where a new way opens, as in the game.

Five agents played it from the pictures alone, without the rule (they could know some of the project, so it is no clean
first look). Three had an earlier layout with the same idea and the same kind of opening; all three solved that in 20
to 35 actions. One saw the whole of it in the first picture: "that bridge belongs in the middle, and I needed one before it
and one after." Four of them first moved the mirror with her on the gold, fell, and then understood: rest on stone, move the
mirror. The first small stage was harder than stage 9 then and taught nothing, so it was replaced. With the present stages
two more played: the small one in 6 and about 20 actions, the new 9 in 19 and 14, and one went on to the third, in 16.

What they named, for the engine: gold that touches and gold that almost touches look alike in a still; the glass seen
from its edge is a pole that is hard to read and to grab; the turns are the best moments, and a slide from stone to stone is
the dullest, also in the third stage, whose image of a tree cut by the glass puzzled one. Mended in the sketch: a tap on a stone seen through the glass walks there and never turns the mirror, the arch
of the door can be tapped, the glass can be grabbed on its edge, and she begins on stone.

## The look: snow and one sheet of ice

The owner refused square stones ("very rigid square shape") and separate round ones
("disjointed"), chose concept 5 from a mood board ("maybe just 5. Snow covered land is
fine and it looks nice in the drawing"), without ice on the ground ("If we add A it can be
too much since both the reflection and the land itself is both ice"), and said of the
stills from the engine: "The look is okay" (2026-12-31). The picture below is the target
frame for these stages.

- Real land is one bank of soft snow with a free shore, in blue dusk. No tiles, no lines
  of the grid. A shallow hollow marks each place to stand.
- The mirror is one tall sheet of pond ice with an uneven top, standing in the water. Its
  front is clear with the warm light in it; its back is white with frost and closed.
- The image is the same bank in gold morning light, cut by what the ice can see. Its cut
  edge is a rounded shore too.
- The ice is clearer before her, the ring and a tree, so that they are seen through its front.
- Where the reflection is bounded, the lake says it (chosen 2027-01-01). Fine lines lie
  round the land, and round its image just the same, and lap slowly outward, as rings on
  still water do. They belong to the lake, never to the mirror. Where the mirror looks, its
  morning lies on them: the dark water turns violet, rose and peach, most by the land that it
  sees and by its image, and it has no edge. The snow that it sees wakes in rose. When a new
  way opens, a wave runs through the lines.
  It comes from the owner's choice of "the lines concept" ("mystic and mythology [...] Dune";
  "make the lines animated and more natural"; "Morning in the water is good and close too").
  Refused on the way: a lane of light with sharp edges, and lines that look as if the ice
  shoots them out ("more organic or more free-formed instead of like a technical indicator").

![The approved look: the drawing, and stages in the game](art/two-lights/built-stones.jpg)

## The stages

`stones/stages.json`: maps in letters. The numbers are the fewest moves of the mirror
(`tests/stones_rule_tests.gd` holds them). The layouts are new since 2026-12-31: every
bank is two places or more, and the ice does not stand before her at the start or at the
ring.

| Stage | Moves | What it is for |
| --- | --- | --- |
| 1 | 1 | Slide: the gold land moves with the mirror until it closes the gap |
| 2 | 1 | Slide away from her: one end of the gold land meets her, the other the ring |
| 3 | 1 | Turn: the land to copy is at another side |
| 4 | 1 | A tree blocks the way on the real land |
| 5 | 1 | The frosted back: turn the view to see the front |
| 6, 7 | 2 | Two bridges, one after the other, with real land between |
| 8 | 2 | Stand on the image while the mirror slides along |
| 9 | 4 | The same, further. The stage that is being refined, with the door |
| 10 | 4 | The same, with a turn at the end |

They are there to feel the rule; the owner does not find them satisfactory as puzzles.

## How it teaches

The owner: "of course we will need better tutorials and make the control and stage more
intuitive". There are no words. All of this is a proposal until the owner has played:

- The first three stages have one thing to do each. A reader who had been told nothing
  understood the rule on the first (fill the gap with an image) and did not know whether
  she can go through the mirror; the second was made for that. The glass answers with a ring
  when she goes through.
- After about three seconds without a touch, a small light does what a finger can do: it
  slides the mirror a little, pushes its side, or turns the view, and the real thing moves
  with it and goes back. It never finishes the move. It stops at the first touch
  (`stones/hint.gd`).
- A finger anywhere on the mirror slides it, live. A small drift to the side keeps the row.
  It rests on the nearest corner.
- A touch on one side of the mirror pushes that side away, like a door. The two buttons do
  the same. The same side of the screen always goes on turning it the same way.
- The morning on the water shows what the glass sees and where images can stand.
- When a new way opens, a ring of light runs out from there (the ripple the owner loves).
- A touch on a tree shakes it; at a stone that she cannot reach she only looks.
- Every stone and image stays in the picture and clear of the buttons: when the mirror comes
  to rest and an image would be outside, the view glides aside a little. It never zooms.
- Blue stays blue behind the ice, so real and image are never mixed up; the back of the
  mirror is white and closed, so it is clear which side sees. She is always seen: through
  a fir as a faint shape, through the back in a soft round window.

## How it is built

- `stones/rule.gd` is the rule alone, no picture. `stones/play.gd` is the controls, her
  walk, the fall and undo. `stones/place.gd` draws it, `stones/eye.gd` is the view.
- Everything is unshaded with baked light, as at the bridge. `set.gdshaderinc` cuts an image
  live to what the ice sees, so a slide shows it growing; `land.gdshader` and
  `land_image.gdshader` draw the banks, `set.gdshader` and `image.gdshader` the firs.
- `ice.gdshaderinc` draws the ice in three passes: its inside, its front over water and air,
  and a thin one over land and her (stencil). The front reads the picture behind it 16 times
  to blur it. This is the part to measure first on a phone.
- `lake.gdshaderinc` draws the lines and the morning on the water. They follow the distance to
  the shore (`landN_far.exr`, halves, since bytes give the lines steps), taken once for the
  land and once through the glass. All stages share the water, so all of them have it.
- `door.gdshader` is the stone with the light in its lines (`door_lines.png`),
  `door_light.gdshader` the mist in the doorway. A stage has a door when `stages.json` says
  where (`door`).
- `her_behind.gdshader` draws the part of her that something hides.
- `art_sources/stones/`: `land.py` makes the bank of one stage from its map (shape, bake,
  export), so a new or changed map needs its land made again; `make.py` and `sculpt.py` make
  the firs, `door.py` the door, `ice.py` the sheet of ice. The start of each file says how to
  run it. `frost.png` holds frost and cracks for the ice; its frost comes from a Gemini Flash drawing. The files
  of the game are in `assets/sets/stones/` (about 13 MB). They are imported without coarser
  copies for small pictures: with them the cut edges of the gold get teeth.
- Water, snowfall, her steps, her figure and her motion are the bridge's.
- Checks: `tests/stones_rule_tests.gd` (the rule, every stage solved by a search) and
  `tests/stones_play_tests.gd` (the stages played with a finger, falls, undo, pushes). Run both with
  `--headless --fixed-fps 20`: the second counts pictures, and at 60 it fails for no reason.

## Checked, and not

- 2026-12-31: both tests; stills of all ten stages and three recordings looked at, beside
  the approved stills. An agent that had not made it looked twice: first "hold" (she was lost
  behind the ice, sawn ends of the gold, hard corners of the light on the water), then "go".
  What it still named: behind the frosted back only a sliver of the ring shows (stage 8), the
  gold in stage 10 ends rather flat, short banks look like small islands.
  The bridge shares three changed files with these stages; its first picture is the same
  as before but for the falling snow.
- 2027-01-01, stage 9 with the lake's lines and the door: both tests; stills from two sides
  and a film of the whole stage looked at. An agent that had not made it said "hold": she
  broke into grey scraps in the door, the wave went over the lake as rings like a sonar, the
  lines made points at the corners of the gold, the mirror jumped when it was taken. All four
  were changed; on a second look it said "show it", and a mesh in the water and her last foot
  were put right after that. What it still named: one line beside the gold runs rather
  straight, one sharp turn of a line, a lump of snow by the door. The bridge, which shares
  her shader, draws its first picture exactly as before.
- 2027-01-01, the chosen look and the four points above: both tests (88 and 111 checks), a player
  that taps and drags at random in stages 3, 7, 8, 9 and 10, and stills and recordings looked at.
  Three agents that had not made it looked at the picture, at her arm and at the code. Look and arm:
  "show it". The code: "hold" for five faults, all repaired and played again. Left: a small grey
  shard at the foot of the fir for a quarter of a second while it comes up.
- 2027-01-01, less work for each picture: 21 stills of stage 9 beside the same ones before the change. At most
  7 dots in 10,000 differ by more than 2 of 255 levels. The bridge is exactly the same. Both tests.
- Not known: how much faster it is on the phone. See "Speed".

## Speed (owner, 2027-01-01: "quite laggy and only have around 30 FPS. I want this game to be as smooth as possible")

In the container, which has no graphics chip, a picture of stage 9 takes about 11 % less time than before (307 to 274 ms,
three rounds in turn), 17 % with the lighter glass. On a phone the shares are others.

Six agents read the code for what each picture costs; their numbers for the phone are guesses. The scripts take
0.05 to 0.2 ms here, so the graphics chip is the limit. Built, with the same picture:

- What is real is drawn first, then the water, then the images, so the water under land is never computed.
- The water leaves out the lines, the glow and the morning where they cannot show (`OPEN_LAKE`, `WIDE`).
- The lake's own view has plain ice (`ice_low.gdshader`) and no glow. While nothing moves it is drawn in every second picture.
- Values go to the materials only when they change (`StonePlace._tell`). The dark sheet is hidden while it is clear.
- What comes later is drawn once while the stage opens, in both views (`StonePlace.meet`). After that the driver
  had nothing more to prepare in a short play here. So the long frames on the Mac have another cause, not found yet.

Changes the picture a little, so the owner has to choose; both are off:

- `StonePlace.ice_blends`: the glass is laid over the picture and no longer reads it 16 times. It loses the bend of
  what is behind its cut sides, and a thin warm line at its foot. Probably the largest gain with almost no loss.
- The 3D picture at 77 % of the dots, brought up to size by Apple's MetalFX. Only an Apple device can show how good
  that looks (the container has a plain stretch); the build has to be linked with `-framework MetalFX`.

To measure on the phone: `tools/mockups/iphone_app.sh` with `tools/mockups/speed.json`. The app goes by itself through
each choice for 8 seconds and writes `speed.txt`. Ask the owner before anything is installed.
