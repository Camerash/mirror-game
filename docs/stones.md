# Stones: the rule, the stages and how they are built

The owner on the sketch of this rule (2026-12-30): "The rule plays great", then, with
the turning mirror: "This plays great. For the first time I think I am learning how the
mirror world works. Of course better puzzle design is needed. Lets build the sketch
first." It replaces the isles, which the owner refused (no clear logic, no absolutes).
The older stages and `GAME_DESIGN.md` keep their rules until the owner decides.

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

- The mirror sees only the blue stones straight before its glass, up to three deep.
  Their images are gold and stand on the other side. She can walk on them. There is no
  image where a real stone stands. The image of a blocked stone is blocked.
- She walks where stones touch by a side, also through the mirror, from either side of
  it. She has no reflection.
- When the stone under her goes, she falls, the picture goes dark, and she and the mirror
  are back at the move before. No move is refused. Undo and Start again are always there.
- The stage ends when she stands on the real ring. OPEN by the owner's word: whether to
  complete the ring is the goal of the game.

Proposal of the agent, built: if the mirror slides along itself and the same image stays
under her, she keeps standing. In the sketch every move made her fall. It changes the
fewest moves of no stage.

![Stage 1 before and after the slide, the start of stage 2, and stage 7](art/two-lights/built-stones.jpg)

## The stages

`stones/stages.json`: maps in letters. The numbers are the fewest moves of the mirror
(`tests/stones_rule_tests.gd` holds them).

| Stage | Moves | What it is for |
| --- | --- | --- |
| 1 | 1 | New. Slide: the gold stone moves with the mirror until it closes the gap |
| 2 | 1 | New. Through: her own stones are the bridge, and she walks into the mirror |
| 3 | 1 | New. Turn: the stones to copy are at another side |
| 4 to 6 | 1 | From the sketch: a tree, the back of the mirror, turning the view |
| 7 to 9 | 2, 3, 4 | From the sketch: use one bridge, stand on something real, take it away |

These are the stages of the sketch, to feel the rule in the game. Better puzzles are the
next step (owner).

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
- While the mirror moves, the band of light on the water shows all that the glass sees and
  where images can stand.
- When a new way opens, a ring of light runs out from there (the ripple the owner loves).
- A touch on a tree shakes it; at a stone that she cannot reach she only looks.
- Every stone and image stays in the picture and clear of the buttons: when the mirror comes
  to rest and an image would be outside, the view glides aside a little. It never zooms.
- Blue stays blue behind the glass, so real and image are never mixed up; the back of the
  mirror is closed and dark, so it is clear which side sees. She is always seen: through the
  frame or a fir as a faint shape, through the back in a soft round window.

## How it is built

- `stones/rule.gd` is the rule alone, no picture. `stones/play.gd` is the controls, her
  walk, the fall and undo. `stones/place.gd` draws it, `stones/eye.gd` is the view.
- Everything is unshaded with baked light, as at the bridge. `set.gdshaderinc` draws stones
  and images; an image is cut live to what the glass sees, so a slide shows it growing.
  The glass is drawn twice (stencil): thick over water and air, thin over stones and her.
  `her_behind.gdshader` draws the part of her that something hides.
- `art_sources/stones/`: `sculpt.py` (the shapes), `make.py` (thin, bake and export),
  `frame.py` (the mirror). The files of the game are in `assets/sets/stones/`.
- Water, snowfall, her steps, her figure and her motion are the bridge's.
- Checks: `tests/stones_rule_tests.gd` (the rule, every stage solved by a search) and
  `tests/stones_play_tests.gd` (the stages played with a finger, falls, undo, pushes).

## Checked, and not

- Two agents that had not made it looked at pictures: one as a new player, one beside the
  sketch. What they found is worked in (2026-12-30).
- Not known: how it feels in the hand, and its speed on a real phone or Mac. The container
  draws without a graphics chip.
