# Search for puzzles

Small C++ programs that know the rule of the stones (`docs/stones.md`) and play every position.
They never touch the game. Build them in a folder outside the project:

```bash
g++ -O2 -std=c++17 tools/puzzles/check.cpp -o $W/check
g++ -O2 -std=c++17 tools/puzzles/generate.cpp -o $W/generate
$W/check tools/puzzles/arrow_button.txt          # the six stages of the sketch
$W/generate 1 50 6 5 3 3 0 0 1 1 2 f             # the arguments are named at the top of generate.cpp
```

A stage: `width height mirrorX mirrorZ side rafts`, one line for each raft (`x z along places now`:
`along` is 0 for x and 1 for z, `now` is 0 or `places - 1`), then the rows. The mirror stands on a corner
between places, counted from 0, so it is the `mirror` of `stones/stages.json` plus a half. Side 0 looks
along z, 1 along x, 2 and 3 back.

Letters: `@` her, `#` land, `T` land with a tree or the door of stage 9, `<` `>` `^` `v` land with a button, `O` a way
out on land, which is mirrored (the ring of the present stages). Absolute, so never mirrored: `*` the way
out on stone, `S` a stone.

`check` prints the fewest moves of the mirror, then the same with one thing changed: `C` the gold slides
under her when the mirror moves (without it she falls, so she waits until she is on land: the owner has
not decided), `noreal` the real button does nothing, `always` the mirror turns every arrow, `noflip` it
turns none, `still` the raft never moves, `notree` no trees; -1 is "no way". `try` is how many moves a player needs
who only tries, `dead` the percentage of positions from which there is no way any more, `odd` 1 when a raft would
run over her somewhere, `idle` the land that the stage does not need. Then the way; `!` is where the raft moves.

`generate` prints only stages that cannot be solved without a turned arrow and need the same number of moves
with and without `C`. Most are dull. Play them in your head and keep the few with one clear thought.

## Finer stops of the mirror (proposed)

`finer_rule.h` is the same rule with half steps through the glass and turns of 45 degrees ("Finer moves of
the mirror" in `docs/stones.md`). It knows stones and trees, but no buttons and rafts. `a` is her on a stone.

```bash
g++ -O2 -std=c++17 tools/puzzles/finer_check.cpp -o $W/finer_check
$W/finer_check tools/puzzles/finer_moves.txt     # the nine stages of the sketch, with each set of stops
g++ -O2 -std=c++17 tools/puzzles/finer_count.cpp -o $W/finer_count       # how many random stages each set opens
g++ -O2 -std=c++17 tools/puzzles/finer_generate.cpp -o $W/finer_generate # stages that need the finer stops
```

`island.cpp` looks for stages in which one island is every bridge, and `finer_ride.cpp` tells how many moves a stage
takes when the gold carries her (`ride`) or slides under her as in the game (`slide`). Both are built in the same way.

A stage there: `width height x z side`, then the rows. The middle of the glass is counted as in
`stones/stages.json`, and `side` in turns of 45 degrees, 0 along z and 2 along x.
