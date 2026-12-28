# Two lights: a proposal for the look

The owner on the proof below: "I love the style" (2026-12-28). It began as the
agent's proposal, after the owner asked for the visuals first and for an
approach with no limits. `STYLE.md` holds for the stages that are not yet drawn
this way. The four pictures in `two-lights/` are drafts painted by
Gemini Flash. They show the aim, not the game, and are not exact reflections.

**The rule.** Her side of the mirror is blue dusk. The other side is the same
place, with the same shapes and the same snow, in the first sun of morning.
Warm light exists only through the mirror. It reaches as far as the mirror
does, so the light shows what the mirror changes.

- **Places, not blocks.** Each stage is one modelled set: a bridge, a stair, a
  greenhouse, a pond. The walkable grid is under it, unseen.
- **The mirror is an object.** Her silver hand mirror, grown tall, with a
  frame and a real reflection.
- **She is seen.** The camera is nearer: about 1/8 of the frame height, not
  1/20. The 30 degree lens stays.
- **Baked light.** Cycles computes each set twice, dusk and morning; the
  mirror decides which of the two shows where.

Changes these decisions if the owner agrees: the copy as cool glass
(2026-11-17), and warm light only for the goal and the lit window.

A modelled place also stands alone on the water: the garden and the pond of
the other stages are not drawn round it. And in this stage the mirror changes
4 by 4 units and reaches 7.4 (elsewhere 3 by 3 and 3, owner, 2026-11-19), so
that it makes the whole bridge.

Keeps: her design, the story, the lens, the mirror's geometry and rules.

## The proof: the bridge, in the engine

The owner answered "Try it. Try your best" (2026-12-28). One stage is built,
`levels/24_bridge.json`; start with `-- --meet`. Pictures from the game's own
camera are `two-lights/built-before.jpg` and `two-lights/built-mirror.jpg`,
to judge beside `1-before.jpg` and `2-mirror.jpg`. They show the first
version, before "The glass" below.

How it is made:

- `art_sources/bridge/sculpt.py` makes the stone and the snow as one solid
  shape; `low.py` thins it to about 92,000 faces; `bake.py` bakes the colour
  and the two lights; `export.py` multiplies them into `dusk.webp` and
  `morning.webp` in `assets/sets/bridge/`. A full run takes about 5 minutes on
  4 cores. `preview.py` shows a sculpture from the game's camera in seconds.
- `art_sources/hand_mirror/build.py` makes the silver mirror.
- `world/two_lights.gd` draws a level that has `"set"`: the place, its
  reflection, the mirror, both girls, the water and the light in the air.
  `world/two_lights.gdshaderinc` holds what its shaders share. No real lights
  and no shadow maps are used in such a place.
- The boxes of the level still decide where she walks and what the mirror
  does. `"view"` lists the points that the camera must show; `"reach"` in
  `mirror` sets how far the mirror reaches there.

## The glass: a mirror has a size

ON TRIAL (agent's proposal, 2026-12-28). The owner asked for a finer change
from the small mirror to the tall one, for a true reflection in the small one,
and for a better answer to this: a mirror with a size seems to show a world
without end. The first version made that worse: the glass was drawn 1.2 by
1.86, and the rule changes 4 by 4.

**Only in the glass is the morning whole.** Around the glass the same place is
a memory in the mist: its shape can be read, its light is not there. It is real
where she walks. The rule's box does not change; its far edges thin out in the
mist and are not cuts.

- The reflection is exact at every moment, in her hand, on the way and
  standing: the place and she are mirrored by the plane that the glass has in
  that frame, and are drawn only where the eye's ray goes through the glass
  (`through_glass`). No second camera and no texture is used.
- In her hand it first shows her as she is, in the dusk. While she looks, the
  first light comes into it (`GLEAM`). As it grows, the sun rises in it. She
  turns her head to it (`Look`), so that her reflection looks back at us.
- It swings out past her, turns, and stands down: snow flies up along its foot
  and a ring runs over the water. Then the memory grows out of it, from the
  ground up.
- She turns from dusk to morning as she passes through the glass.

- The memory is thin and warm: the dusk shows through it, less near the glass.
  The water keeps little of it and stays dark.

Her left eye was inside out in `girl.blend`, so the game drew a thin ring and
not a dot. The mirror showed it. It is turned in the `.blend` and exported
again; nothing else in the file changed. `build_blockout.py` still makes it
wrong, so do not build her again from that script.

Tried and not kept: the morning as wide as what she sees in the glass from
where she stands (true, but it lights half the picture with a hard edge), and
the morning as far as the glass's light carries (a bridge that ends in the
air). The first of the two could be a rule of play: near the glass she sees
much in it, from farther away little.

Pictures: `two-lights/glass-steps.jpg` (the whole change; the last two steps go
past the end of this stage, to show her on the other side) and
`two-lights/glass-trials.jpg` (the three ways to give the morning an end).

## Checks and open points

An agent that did not make it compared the captures with the paintings twice
and said "nearly", the second time "clearly closer". After the second look the
shadows under both girls, the warm light on her sister's face and round the
small glass, and the foot of the frame were worked on; it has not seen those.
Open from its list: the water under the light is still brown, one length of
snow on the ledge is too smooth, the top half of the first picture is empty.

A third look, at the glass and its change, said "nearly": the tall mirror's
reflection is right, inside against outside "reads at once", but the memory was
a cold grey, the water looked like mud, the small glass had lost its glow and
one of her eyes, and her light changed in hard patches as she crossed. All
five were worked on; it has not seen that. Open from it: there is no moment
in which she lets the mirror go.

Known and left: a mirror that is turned here cuts the stone in odd places; the
stage was only composed for the mirror across the bridge.

On this container's software renderer a frame takes 86 ms with the mirror up,
against 104 ms for "Halfway" (`20_halfway`); that is not a phone.

Not known: how fast it runs on a phone (two 4096 textures, about 21 MB each;
the place is drawn up to four times), and how it plays by hand.
