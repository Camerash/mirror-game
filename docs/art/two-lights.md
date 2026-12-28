# Two lights: a proposal for the look

ON TRIAL (agent's proposal, 2026-12-28), after the owner asked for the visuals
first and for an approach with no limits. `STYLE.md` holds for the other
stages until the owner approves the proof below. The four pictures in `two-lights/` are drafts painted by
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
to judge beside `1-before.jpg` and `2-mirror.jpg`. **The owner has not
approved the look yet.**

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
- At the ring she lifts her small glass, and the morning shows in it. When it
  is raised it grows from her hand, and the light comes out of it.

An agent that did not make it compared the captures with the paintings twice
and said "nearly", the second time "clearly closer". After the second look the
shadows under both girls, the warm light on her sister's face and round the
small glass, and the foot of the frame were worked on; it has not seen those.
Open from its list: the water under the light is still brown, one length of
snow on the ledge is too smooth, the top half of the first picture is empty.

Known and left: a mirror that is turned here cuts the stone in odd places; the
stage was only composed for the mirror across the bridge.

On this container's software renderer a frame takes 86 ms with the mirror up,
against 104 ms for "Halfway" (`20_halfway`); that is not a phone.

Not known: how fast it runs on a phone (two 4096 textures, about 21 MB each;
the place is drawn up to four times), and how it plays by hand.
