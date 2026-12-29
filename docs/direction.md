# Direction: meet her at the glass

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

## On trial: the landings (2026-12-29)

The owner: "Can we build one stage around this to try it out? Need to figure out
how the puzzle element would work". `levels/25_landings.json`, drawn in the Two
lights look; start with `godot --path . -- --meet=25_landings`. All of this is the
agent's proposal. That the ring is the goal is still open; here it is only the
place where the trial ends.

**One rule that can be seen: the mirror divides the whole place.** What is past it
is what lies before it, and it has no edge. So the light and the rule say the
same, and there is no small mirror that shows a world without end.

**It stands only on the landings.** The finger slides it, the far side changes
while it slides, and it glides to the nearest landing when it is let go. It always
looks up the picture. There are no knobs: one button raises it and takes it down.

Five small landings stand in the water. Two of the bridges between them stand, the
others have fallen. One landing, at the top, is not there at all.

```text
  (top)      far
              |         a line is a bridge that stands
  ring      middle

            first --- start
```

| Mirror at | What it makes |
| --- | --- |
| first | first to middle: the first bridge, seen in the mirror |
| far | the landing at the top, and the bridge to it |
| middle | top to ring: the first bridge again, swung round |
| ring, or far | the ring is whole (the two lie on one line) |

- The way: raise at the first landing and cross; slide the mirror far and walk to
  the top, where there is no way on; slide it back, and the bridge that she crossed
  first now leads to the ring. When she stands there, the glass comes to her by
  itself and the two meet.
- What the puzzle is: the last bridge she needs is the first one she crossed. She
  has to move the mirror while she stands in what it makes.
- The mirror at the ring opens nothing from the start. A search through every
  order of moves finds no way to the ring with fewer than three changes of the mirror
  (`tests/meeting_tests.gd`).
- She keeps her place in the world when the mirror slides (owner, 2026-11-19). If
  no ground is left under her she falls, and the move is taken back.
- What helps to see it, without words: her steps stay in the snow of the first
  bridge, and the middle of its rails is gone, so its image can be known again.
  Beyond the mirror, ground she can walk to is solid and the rest is pale. She turns
  her head to a place she cannot reach.

An agent that had not seen the stage before played it by touches (it knew only that
a mirror can move). It got to the ring at its touch 18. What it said:

- The best moment was the slide while she stands beyond the glass: a new bridge
  comes in under her feet. "Must not be lost."
- The harmless fall taught it that the ground there hangs on the mirror.
- The end was weak: it stood at the ring and nothing happened. So the glass now
  comes by itself, and a tap on the glass means the place where it stands.
- "Mixed": more trying than thinking at the two moments that matter.

Not known: whether a person thinks of the slide back, or finds it by trying. No one
has played it by hand yet, and no one has played it since those changes.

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
