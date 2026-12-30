# Direction: meet her at the glass

Since 2026-12-30 the puzzle has a new rule that the owner approved in a sketch and asked
to build: `docs/stones.md`. What follows is the direction before it. Her sister and the
half ring are not part of the new rule; whether they come back is open.

ON TRIAL (owner, 2026-12-28: "try it"), after the owner asked the agent to
review the whole game from the ground up and to point the direction. Three
places are built and wait for the owner's play. The other stages and
`GAME_DESIGN.md` keep the old rules until the owner decides.

## What is wrong today

- The mirror is a tool that copies stone to cross a gap. The sister, who is
  the story, is in no puzzle.
- "Some things reflect and some do not" is an exception that must be
  explained. Each look tried for it (band, piers, another stone, joints)
  was a label for the exception. The owner refused the last one.
- The goal is a ring that means nothing.

## The rule

What stands before the glass appears behind it. No stone is exempt: there
are no absolutes. The reach of the mirror (3 units) is what lets ground stay.

One thing has no reflection: her. In the story she is the one who died.

## The goal

A ring cut in half. The cut shows where the mirror must stand and which way
it must look. When the mirror makes the ring whole, her sister appears on the
other side and does what she does, mirrored. The stage ends when the two meet
at the glass.

So each stage asks one question: how do I get to where I can meet her? The
mirror is needed twice, to make the way and to meet, and it can do only one
at a time.

## The arc

| Chapter | The new idea |
| --- | --- |
| The Garden | Make the ring whole; cross, then meet |
| The Storm | Look back; let go of the way behind her |
| If Only | Turn the mirror; the half ring faces another way |
| Beneath | The mirror lies flat: her sister is below, upside down |
| Thaw | Two mirrors: an endless line of the two of them |

## Built on trial

Start with `godot --path . -- --meet`, or pick a place in the debug panel. The
three follow each other and are not in the play order or the saved progress.

| Place | What it asks |
| --- | --- |
| `20_halfway` | Slide the mirror to the cut, walk to her |
| `22_the_corner` | Bridge the gap and cross; the ring is cut across, so turn the mirror 45 degrees |
| `23_the_turn` | Cross one gap, turn the mirror there so that the bridge swings to the ring, cross, slide it into the cut |

- `world/meeting.gd` draws the half ring and her sister and holds the rule
  (`aligned`, `met`). `meet` in a level file is the way the ring looks.
- The half ring has a live reflection, as each stone has.
- In these places each raise stands the mirror in front of her, the way she
  looks; at the half ring it stands in the cut. Elsewhere a raise still puts
  the mirror back where it stood.
- `tests/meeting_tests.gd` solves the three with the player's controls.

Not built: the flat mirror, two mirrors. Not known: how it feels in the hand,
and whether a player finds "lower, then raise again" alone.

## Refused: the landings and the isles (2026-12-29)

Two stages in which the mirror divides the whole place and stands only on some spots
(`levels/25_isles.json`; the rule and the maps are in Git history). The owner:

- The landings: "The puzzle looks weird now"; she hung over empty water while the mirror
  moved. "We don't have absolutes to anchor the stage around."
- The isles: "Visually it still looks weird. There looks like no clear logic in the
  reflection since there is no indication on the absolute. Lets rethink the puzzle from the
  ground up."
- On the sketches after that: islands "too crowded and bulky"; carrying the mirror with her
  "is hard to convey"; a mirror that stands only on set spots makes its sideways move
  useless, and "might as well be a giant mirror across the screen".

What came of it is the rule of the stones, which the owner loves: `docs/stones.md`.

## What makes a puzzle here

The owner saw (2026-12-28) that "Look back" had none: the mirror could go to
the ring from the start, and that one placement was also the bridge. It is
removed. Each stage after the first now has to pass these:

1. The mirror in the cut does not open the way from the start.
2. No single bridge does it either. `tools/shortcut_check.gd` tries every
   upright place, eight ways round. (Not tried: tilted or lifted mirrors.)
3. Each move has its own reason. A wide straight gap is not a puzzle: she can
   creep over any width by half steps. A change of direction half way is one.

"The turn" passes 1 and 2 (1,278 places). "The corner" is a lesson in turning,
not a puzzle: one bridge is enough.
