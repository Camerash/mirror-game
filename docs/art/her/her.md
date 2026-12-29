# Her, in the game

Made again from the drawing `beanie_b.jpg` (decided by the owner, 2026-10-31)
after the owner's word of 2026-12-28: "the character clearly need much more
work", and "smooth and natural motions that blends naturally across all her
animations and states". `built.jpg` shows her beside the drawing. Waiting for
the owner's approval. The owner on her in the game (2026-12-29): "The new look
of her in game is superb."

One thing differs from the drawing on purpose: the red mitten is on her left
hand (`docs/VISION.md`). Her sister is her mirror image.

## Her shape

- `art_sources/her/her.blend` is the model. Work on it. The scripts beside it
  made it from nothing and would write over an edit made by hand. After an edit,
  `python export.py` alone takes it to the game.
- One mesh of 18,916 triangles, 33 joints, 0.8 high (`export.py` allows 20,000). Her colours and the relief
  of the knit, the wool and the hair are two pictures of 2048 by 2048, painted
  by where each dot lies on her (`paint.py`).
- Vertex colour red says what a place is made of (cloth, wool, hair, skin, eyes,
  leather), so that the two kinds of light in the game can treat each
  differently.
- The skirt has four bones, a quarter for each leg in front and behind, so the
  legs do not come through the coat.
- Her face (owner, 2026-12-28: "particularly about the detail in her face"):
  a nose with a tip and a bridge, a fold over each eye, brown eyes with a
  light in them, and skin that is warm in the shade. Two bones for the brows
  and two for the corners of the mouth move the skin itself. The bob follows
  her cheeks, grows thin toward her face and turns in under them. The fringe
  is one sheet with three short notches. Her brows are higher at their inner
  ends: from the game's high camera a level brow looks cross. The drawing has no light in the eyes;
  it is ours, for a face that lives.

To make her from nothing (about a minute, needs bpy, numpy and scipy):

```bash
cd art_sources/her
python build.py DIR && python motion.py DIR/her.blend && python export.py DIR
python look.py DIR/her.blend OUT.jpg 24 body    # beside the drawing; or: head
python strip.py DIR/her.blend Walk OUT.jpg      # a motion, frame by frame
```

## Her motions

No joint may jump in one frame. In `motion.py` a limb gives way softly before
it is straight, and `even` takes the corners out. `her.glb` must be imported at
60 frames a second (`animation/fps` in its `.import` file; Godot's default is
30, which puts a corner on every second frame).

`motion.py` keys them; a foot on the ground and a hand that holds are solved, so
they stay where they are. Stand, walk (1.1 u/s), raise the mirror and hold it,
give it away, reach for her sister, lower, fall, land, lift the hand mirror from
the ice, wave, wake.

**Her arm** (owner, 2026-12-29: the elbow was "not natural" when it came down).
An arm is not led by its wrist: a path of the wrist pushes the elbow out like a
wing. `Arm` in `motion.py` says it as an arm moves: the way of the upper arm, how
far the elbow is bent, where the elbow points, and the hand. In `lowering` she
lowers it herself: shoulder, elbow and hand in one move that stops where the arm
rests, with no swing past and none back (owner, 2026-12-29: "controlled", no
"inertia swinging"). It takes 0.57 seconds: "Speed is right" (owner, the same
day). `rising` folds the elbow near her side first. The elbow points back when the
arm hangs and down when it reaches forward (`elbow_way`); up to 32 degrees from
there to her side while the hand is up. Hanging, it is bent 5 degrees.

How one motion becomes the next is not in the clips. `world/her_motion.gd` does
it at run time, in every state in the same way:

- **No cut and no cross-fade.** She keeps the pose, the speed and the push that
  she has, and what is left of them dies away inside the new motion. What is
  left is measured one frame back, where both motions are known: measured in
  the new frame, her whole body went back for one frame at every join (the
  owner saw it, 2026-12-29). The arms take longer than the legs. A motion can
  be broken off at any moment. `put()` writes her pose again in the frame in
  which a motion starts: the engine shows the bare new motion there.
- **Her last step** begins 0.16 seconds before she stops and ends where she
  will stand, just after. Her pace over the ground still changes at once; her
  body follows her feet within two centimetres (`FOLLOWS`) and slows down
  evenly (`SLOWS`).
- **Feet.** While she stands, a foot stays where it is until she has turned or
  moved away from it; then it takes a step. For a small one her weight hardly
  moves. A walk begins with the foot that is free.
- **Giving the mirror** is one slow bow, there and back, and she turns in it.
  When the mirror stands she is still (owner, 2026-12-29: "a bit of body
  wobble").
- **Weight.** She leans into a start, a stop and a turn. Her head turns first.
- **Loose things.** Hair, pompom, hood and hem hang on springs.
- **Alive.** She breathes in every held pose, blinks, and can look at a thing
  (`look_at`); at the bridge she looks at the mirror. Her eyes shut with lids
  that end in one bowed stroke of lashes (`shut_eye` in the figure's shader; the
  owner, 2026-12-29: the flat slit before it "looks weird"). `shape.by_eye`
  tells the shader where a point lies from her eye, so a new model needs it.
- **Her face** (`FACES`, `_move_face`). Her eyes go to a thing before her head
  does. Her brows lift when she looks into the glass. As the morning comes
  out she smiles a little (`glad`): the corners of the mouth, and the eyes too.

Her walking pace is still constant, with no ease (owner's decision).
