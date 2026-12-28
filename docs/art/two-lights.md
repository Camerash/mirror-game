# Two lights: a proposal for the look

PROPOSED (agent, 2026-12-28), after the owner asked for the visuals first and
for an approach with no limits. The owner has not agreed yet; until then
`STYLE.md` holds. The four pictures in `two-lights/` are drafts painted by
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
  mirror decides which of the two shows where. (Tested in the container: a
  small bake works with the `bpy` package. Not tested: both lights with a
  moving mirror in Godot, or on a phone.)

Changes these decisions if the owner agrees: the copy as cool glass
(2026-11-17), and warm light only for the goal and the lit window.

Keeps: her design, the story, the lens, the mirror's geometry and rules.

Next: one stage, the bridge, as a proof in the engine from the game's camera.
