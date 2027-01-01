# Search for puzzles

Small C++ programs that know the rule of the stones (`docs/stones.md`) and play every position.
They never touch the game. Build them in a folder outside the project:

```bash
g++ -O2 -std=c++17 tools/puzzles/solve.cpp -o $W/solve
g++ -O2 -std=c++17 tools/puzzles/generate.cpp -o $W/generate
$W/solve stage.txt way                 # the fewest moves, and the way
$W/generate 1 50 7 5 2 1 4 4 2 t       # seed, seconds, width, height, fresh, trees, banks, biggest bank, fewest moves, kind
```

A stage for `solve`: `width height mirrorX mirrorZ side`, then the rows. The mirror stands on a corner
between places, counted from 0, so it is the `mirror` of `stones/stages.json` plus a half. Side 0 looks
along z, 1 along x, 2 and 3 back. Letters: `@` her, `*` the way out, `#` land, `T` a tree or the door,
`f` fresh snow (a proposal). `core.h` names a few more that were tried.

For each stage `solve` tells three results, for the question that the owner has not decided, what
happens when the mirror moves while she stands on gold: **A** she falls, so she waits until she is on
land; **B** it carries her; **C** it slides under her, as in the game now. `dead` is the share of
positions from which the way out cannot be reached any more; `try` is how many moves a player needs who only
tries. Ignore the part after "land stops": an idea in which real land stops the ice, not used.

`generate` prints only stages that look one move easier than they are, cannot be solved without the
gold of fresh snow, and have the same fewest moves for A and C. Most are dull. Play them in your head
and keep the few with one clear thought.
