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
  turns her head to it, so that her reflection looks back at us.
- **It never tilts** (owner, 2026-12-28). She holds it upright, in the plane
  that it will stand in. To place it is to move it and to make it larger. So
  the reflection stays where it is and only the opening grows.
- **One breath, 一氣呵成** (owner, 2026-12-28). There is no wait between the
  reflection and the real place. The morning runs out over the glass's own
  edge while the glass still grows (`SPILLS`), and the whole place is there
  about 1.7 seconds after the press. To close it is the same, backwards.
- No words ask for it (owner, 2026-12-29). While she holds it up, one warm light
  lies round the small mirror and round the button that raises it, and both
  breathe in the same rhythm (`calls`). It goes out as the mirror leaves her.
- She lets it go from her hand and lowers the arm ("Give"). When it comes back
  she lifts the hand to take it.
- She turns from dusk to morning as she passes through the glass. Her
  reflection thins out just before it, whole in shape, so there are never two
  of her beyond the glass (`MEETS`, `ONE`, `two_lights_thin.gdshader`).
- **The mirror lights the snow** most at its own foot, and less outward
  (`spill`). The snow behind her stays blue.
- The glass keeps some of the morning's air when the mirror stands (`WARM`).
- The memory is thin and warm: the dusk shows through it, less near the glass.
  The water keeps little of it and stays dark.

Tried and not kept: the morning as wide as what she sees in the glass from
where she stands (true, but it lights half the picture with a hard edge), and
the morning as far as the glass's light carries (a bridge that ends in the
air). The first of the two could be a rule of play: near the glass she sees
much in it, from farther away little.

Pictures: `two-lights/glass-steps.jpg` (the whole change; the last step goes past
the end of this stage, to show her on the other side) and
`two-lights/glass-trials.jpg` (the three ways to give the morning an end).

## The snow

The owner sent a reference for snow (2026-12-28,
https://x.com/wobsobby/status/2137306964044697632). It builds snow up in
layers; these are now in the bridge (`two_lights_set.gdshader`):

- **Blue shade, cream sun.** What the sun does not reach is lit by the sky. Snow
  in the sun is cream and the stone is clearly darker, so the two never merge.
- **Her steps** (`world/snow_prints.gd`). A real footfall presses the snow,
  with a rim, and drifting snow fills it after 9 seconds, over 26 more. Steps on
  her side show in the reflection too; steps beyond the glass are only there.
  They show only where the snow lies deep, not on the swept stones.
- **Light through thin edges, grain, and crystals** that catch the sun.
- **Loose snow** runs over the deck in bent wisps and gusts, a little powder flies from her
  boots, and a cloud from the foot of the mirror when it lands.
- **Falling snow** in three sizes. A flake turns from blue to gold as it drifts
  into the morning (`two_lights_flake.gdshader`).

`art_sources/bridge/snow.py` writes into the mesh where the snow lies, where it
is thin and where it can take a step, closes the end of the rail (`mend`), marks
the iron of the lamps, and writes `deep.png`: powder flies from her boots only
where the snow is deep. Run it after `export.py`.
Not taken from the reference: the ice halo round the sun (the sun is not in the
picture), and real displaced snow (the ground is one mesh; the steps are light
and shade only).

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
five were worked on. Its last open point, that there is no moment in which she
lets the mirror go, is answered by "Give".

A fourth look, at the straight mirror, the one breath and the new girl, by an
agent that did not make them: "no tilt: met", "one breath: met", the girl and
her motions "nearly". It found no shadow under her in the morning, a dotted
edge on the arriving morning, teeth on the rim of the small glass, a memory
like plain clay, holes beside her neck, a seam down her hat, and a stiffer jaw,
bob, fringe, cuff and boot than in the drawing. Its second look: motions "met",
the girl "nearly, and closer", most of the list gone, and two new faults: a
silver without shine, and a reflection that broke into dots as she stepped
through. Both are put right, the place near the glass has more stone and gold,
and her jaw is rounder; it has not seen that. Left from its list: her sleeves
are a little wider at the cuff, and the hat's shadow a little deeper, than in
the drawing.

A fifth look, at her face and the snow, by an agent that did not make them, in
two rounds. Worked on after the first: a fringe like planks, thick hair tips,
a smirk, tan snow in the sun, straight bands of blown snow, a spike at the end
of the rail. After the second: her hair turned brown in the lit air beyond the
glass (the air before her is clear now), the hand mirror's light did not reach
the ground, she stood 2 cm above the stones, swirls in the shaded snow, and a
sharp nose; it has not seen those. Left from its list: the gold half ring ends
in square stubs, a blue end of the frame's bar beside the warm post, footprints
have no dark inner wall, and the pompom could sit further back.

**The final review (2026-12-29)**, asked for by the owner: nine agents in a
workflow, six views (the look, light, motion, a player, the direction, the next
places), then sceptics, then a verdict. All six said "nearly"; the verdict: the
direction is right, "yes, after" seven repairs: the twitch, snow lit on the
wrong side, the other girl gone in a cut, the torn rail end and the mirror's
foot, water that did not read as water, a morning that went grey, snow like
beads. A tenth agent then looked at the repairs: the light, the joints and the
twitch "fixed", the crossing and the water not. Both were made again, and the
foot of the mirror is one metal now; it has not seen that. Keep, in the
reviewers' words: blue dusk against cream morning, the two girls face to face,
her shape and face, the arched silver frame, blue shade in sunny snow, the
quiet dark above her.

Left from the lists: the water shows a dark mass under the bridge but not the
arch; the stones are more blotchy than in the painting; the sunbeam is softer;
one length of snow on the ledge is too smooth; her back boot goes through the
bar of the mirror for a few frames; the ends of the ring; the hand mirror has
no handle.

Known and left: a mirror that is turned here cuts the stone in odd places; the
stage was only composed for the mirror across the bridge.

On this container's software renderer a frame takes 86 ms with the mirror up,
against 104 ms for "Halfway" (`20_halfway`); that is not a phone.

Not known: how fast it runs on a phone (two 4096 textures, about 21 MB each;
the place is drawn up to four times), and how it plays by hand.

## The second place: the isles (refused as a puzzle)

The owner refused this place (2026-12-29); it stays only as a record of how it was drawn.
The stones (`docs/stones.md`) are the next place in this look.

`levels/25_isles.json`, `SETS["isles"]`. What it is as a puzzle is in
`docs/direction.md`.

- **Two kinds of things, and they never look alike.** Land that no mirror changes:
  round islands of rock under deep snow, with pines and boulders, nothing made by
  hand but the ring. What the mirror changes: cut stone with posts, rails and lamps.
  They are two models (`land/` and the bridges), each closed by itself, so a bridge
  can go without a hole in the land.
- `art_sources/isles/` holds only what is new: the shapes (`sculpt.py`; `PART` is
  `land` or `bridges`) and the scene. `make.py` runs the bridge's own scripts on them, so the
  stone, the snow, the lamps and both lights are the same. The bridge's files are not
  changed.
- **One sun.** It stands square to the mirror, so it comes from the same side
  whether or not a thing is mirrored.
- Land past the mirror is drawn where it is, in the morning's light, always solid.
  When the morning comes, it washes softly over the land (`risen` in
  `two_lights_set.gdshader`).
  Images of bridges are not drawn inside an island (`lands`), so while they glide
  they go behind the land and not through it.
- The bridges in the mirror follow it while it slides. When it stops, those she can
  walk to become solid (`sures`) and a wave of light runs over them (`echo`); the
  rest stay pale (`firm`).
- Less of the morning hangs in the air than at the bridge (`haze`), or the far
  islands would be pale too, as if they were images.
- She is smaller here (about 50 of 844 points high), so that the whole puzzle is in
  the picture. The mirror is 0.88 of the bridge's (`mirror_size`).
- The first bridge can be known again in its image: only it has lamps, on the two posts
  where it begins (far from the mirror, or an image would stand right behind its lamp),
  and fresh snow that keeps her steps for the whole stage (`steps_stay`; a bridge and
  its image share them).
- The baked picture of the rock is too soft for its size on the screen: the shader adds
  cracks, beds and grain (`rock`), a dark foot and a thin edge of ice at the water.
- Bridges have one way to come and go: a clean end that glows. An image that glides is
  open where its bridge would meet the land (`ends`, `glides`) and grows onto it where
  the mirror stops. The real bridges on the other side draw back from their middle into
  the land in about 0.8 s (`leaves`), and close again when the mirror goes down. Posts
  and lamps come and go whole. No dots, no loose pieces.
- She has no reflection. The ring is whole and lies on its own island.
- At the ring the morning comes from it over everything (`fill`); no shape changes.
- No words. A faint arch stands where the mirror would go now, and while a finger
  holds it, where else it can go (`two_lights_stand.gdshader`). At a tap that leads nowhere she looks to the place
  and stays.
- From one drawn place to the next the morning fills the picture
  (`_pass_through_light` in `game.gd`).

## Rules for the next places (proposal, not decided)

From the final review, for the time when the owner asks for the next place:

- Her side is blue dusk; warm light comes only through the mirror and is
  strongest at its foot. One sun, one direction.
- The morning's snow is always clearly brighter than the dusk's; check it in a
  grey, blurred picture. From light to dark on both sides: snow, stone, iron,
  water. Water or ice always shows a dark, calm image of what stands on it.
- Strong red is only her mitten. The mirror is always the same silver arch.
- Nothing comes or goes in a single frame; check every frame of a run.
- Judge each place in the same three moments (before, mirror up, beyond) at
  the size of a phone, and in one wide PC picture.
- One model file and one line of settings (`SETS`) for each place.

Only the owner can say: whether the
view and the mirror still turn freely in a drawn place; whether "never tilts"
also means never flat (the painting of the pond shows it lying on the ice).
