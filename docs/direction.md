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

## On trial: the isles (2026-12-29)

The owner: "Can we build one stage around this to try it out? Need to figure out
how the puzzle element would work". `levels/25_isles.json`, drawn in the Two lights
look; start with `godot --path . -- --meet=25_isles`. All of this is the agent's
proposal. That the ring is the goal is still open; here it is only the place where
the trial ends.

It replaces the first try, "the landings" (Git history). The owner on that one:

- "The puzzle looks weird now": while the mirror moved she hung over empty water,
  and her reflection walked to her and vanished when she passed the glass. "Maybe we
  should not have her reflection. And we will need better visual and translation to
  visually explain the stage to the players."
- "We don't have absolutes to anchor the stage around." There everything past the
  mirror could change, the ground under her too; only the ring stayed.

**One rule that can be seen: land stays, bridges are reflected.** Islands of rock
with snow and pines are absolute. No mirror changes them; past the mirror they only
stand in the morning's light. What people built, the three stone bridges, is what the
mirror changes: past it the real bridges are gone and the images of the others are
there. The mirror divides the whole place and has no edge.

**She stands only on land.** A tap on a bridge takes her to its other end, and the
mirror moves only while she stands still. So nothing goes from under her, she never
falls here, and the bridges in the mirror can follow the finger while she and the
land hold still. She has no reflection.

**The mirror stands only on two islands,** first and middle. The finger slides it
between them, and it glides to the nearer one when it is let go. It always looks up
the picture. There are no knobs: one button raises it, on the one of the two that is
nearest to her, and takes it down.

```text
   top  ---  far
                       --- a bridge that stands. All three lie the same way.
   ring    middle  ---  side

           first  ---  start
```

| Mirror | Where she can go |
| --- | --- |
| down | start and first; middle and side; far and top |
| on first | start, first and middle: the image of the first bridge |
| on middle | middle, side and far: the image of the second; top and ring: the image of the first |

- The way: walk to first; raise, and cross to middle; slide to middle, and cross to
  far. The ring has a bridge now, but from top, and the mirror has taken the bridge
  between far and top. So take the mirror down, walk to top, and raise it again.
  The bridge to the ring is the one that she crossed first.
- What the puzzle is: a real bridge is there only while the mirror does not reach
  it. She has to give up what the mirror makes to get past, and then ask for it
  again from the other side.
- By the rules it takes four changes of the mirror, no fewer, and there is one way
  with four. Trying without a plan takes about 23 on average
  (`tests/meeting_tests.gd` holds the four and the one).
- What helps to see it, without words: the view starts close at the ring and draws
  back to her. Then a faint arch of light stands where the mirror would go if it were
  raised now, and, while a finger holds it, where else it can go. Only the first bridge has
  lamps, and it keeps her steps; so has its image. When the mirror stops, a ring of
  light runs out over the bridges that lead on and over what they are images of. What
  she can walk to is solid, the rest pale. Light washes softly over land; bridges go
  and come.

An agent that had not seen the stage and was told nothing played it by touches. It was
at the ring after 10, with none wasted. Its rule after the second touch: "Behind the
mirror, the real bridges disappear and you get the reflection of the bridges in front
of it. Islands, trees, slots and the ring never change." At the fifth it had planned
the rest. The best moment was when that came true, and then that the first bridge is
the last one. What it missed: it did not know that the mirror can be raised from far
away (the arch of light is there since then), and there is no tempting wrong way: who
walks to each new island and presses the button gets through without the rule. That is
for the next stage. It took the mirror down and raised it again where others slide it.

Not known: whether a person sees the same as quickly. No one has played it by hand yet.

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
