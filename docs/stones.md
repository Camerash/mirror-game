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
  image where a real stone stands. The image of a blocked stone is blocked.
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

### A trial, and the owner's answer (2027-01-01)

Four ideas for stage 9, made in a copy and shown as a film. The game does not have them yet.
What the owner said to them:

- The clear ice with the morning world in its frame "looks great".
- The gold that melted wide into the water: no. Its outline was lost. The outline of the
  game as it is now is better, with finer edges and much less of a fade.
- The light on the water: the one in the game now, because it is quieter.
- Her raised hand: nothing said.

Looks shown after that, for the owner to choose from, and the answer of 2027-01-01:

- Edge of the gold where only the mirror ends (`edge_kind`): A layers of snow, B only the last
  finger's width fades, C cut by ice. "I think it's fine. I would prefer the B, but I do think we
  have potential to be better. Please ask around agents." Four agents gave ideas; see below.
- How far the light shows (`reach_kind`, 0 to 2 in the file): 1 it follows the land, as now; 2
  always the same length; 3 across the whole lake. "It's either 1 or 3. It's not gonna be 2 for
  sure." OPEN: the owner may want to play the stage before choosing.

The owner (2027-01-01): "These mock-ups are really nice. Let me think about it." Then, on the
clip, two faults to repair before the choice; the looks are shown again with both repaired:

- "the reflection should be bound by the mirror's dimension". The ice showed all of the land
  turned over, also an arm beside the mirror that is not reflected. Now it shows its morning water
  and only the land that comes out of it, as wide and as far as the mirror reaches. What is real
  behind it is not seen in it, but for her and the snow at her feet.
- "the existing structure just goes through the reflection". Now what is real comes first: while
  the mirror moves, the gold keeps a channel of water round the real land. Where that leaves it little
  room, it goes down into the lake, level and whole, and comes up again, no faster than an eye
  can follow. When the mirror rests it closes up, and where the two are one path its snow lies over
  the edge of the real bank (`apart`, `in_reach`, `sunk`, `over`). The image of a fir or a door near a real thing shrinks as a whole.
  Where the ice itself goes through a real thing, a thin light runs along. To build: `sunk` is one
  number for all the gold, and each piece of it needs its own.

An idea the owner wants kept for later: the mirror as a portal to a whole mirrored world, where the
ice shows also what does not come out of it. It was the fault above, made on purpose. To see it:
`git show b037b4a:docs/trials/stage9_looks.patch` (`picture()` in `stones/ice.gdshaderinc`).

**The better edge: what the agents found** (2027-01-01; an art director's, a naturalist's, a player's
and a shader artist's view, asked apart). All four named the same two things that hold B back:

- Top and side have one tone, so the outline is lost where it is read: at the lip. Keep the lip
  clear and lose the foot, not the other way round.
- The lake's lines turned along the cut as round a shore, and that says "the land ends here". Now
  they do not turn there: they run on for about half a place along the land that the mirror does
  not see, and fade (`beyond_cut` in `stones/lake.gdshaderinc`). They must stay short: longer,
  they looked like loose hooks, and the owner does not want land shown that is not reflected.

Two looks came out of it, shown beside B:

- D, pale lip (`edge_kind` 4, proposed): a clear cream lip, and under it an amber side that turns
  into the violet of the water until it cannot be told from it. An independent reviewer put it
  first: "keeps B's fade and adds a clear outline".
- E, hanging snow (`edge_kind` 5): the snow hangs over a little, and the side under it is in
  shade. The clearest from far off; more like a solid slab.
- Tried and dropped: snow that slopes down under the water (a cushion), a crisp amber side with
  only its reflection fading ("caramel"), a red line like a dried wash (bacon), and a real
  overhang in the mesh (it got table legs at its corners).

**Does the gold change its shape to meet real land?** (owner, 2027-01-01, OPEN): "the reflection
should really just be the exact same look and feel and size and outline of the original object [...]
But it can be because it's magic, right? [...] I'm just thinking which direction is better, like to
stay true to the reflection or not". Two things change it when the mirror comes to rest: its snow
reaches up to 0.46 of a place towards real land, and the channel round that land closes.

- Joined (`join_kind` 0, as in the game now): one way without a gap, but a new outline.
- Exact (`join_kind` 1, proposed): the outline of the land it shows, moving or not. A thin line of
  water stays between them, and she steps over it. Only real land takes something from it. The
  wave of light has to say more clearly that she can go there; not solved yet.

No look is chosen yet. The boards: [the edges](art/mockups/gold_edges.jpg), [the light](art/mockups/light_reach.jpg),
[the join](art/mockups/gold_join.jpg). The owner has a Mac app of stage 9 with a switch for each (2027-01-01).
How they were made: `docs/art/mockups.md`.

`docs/trials/stage9_looks.patch` holds the ice, the hand and all these looks with their
switches (`git apply`). Delete it once the choice is in the game.

Staying on the gold would stay allowed, but a puzzle would need it once at most. Stage 9
still needs it in three of four moves; its puzzle would be made again after the answer.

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
- Where the reflection is bounded, the lake says it (2027-01-01, ON TRIAL). Fine lines lie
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
| 8 | 3 | Stand on the image while the mirror slides along |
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
- Not known: how it feels in the hand, and its speed on a real phone or Mac. The container
  draws without a graphics chip.
