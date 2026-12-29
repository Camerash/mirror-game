"""Makes the landings with the bridge's own scripts.

    python make.py sculpt MESH.npz [grid]
    python make.py low MESH.npz LOW.blend [faces]
    python make.py bake MESH.npz LOW.blend OUT.exr colour|dusk|morning [size] [samples]
    python make.py export LOW.blend BAKES_PREFIX OUT_DIR
    python make.py snow SET.glb DUSK.webp
    python make.py preview MESH.npz OUT.png dusk [height] [samples]

`sculpt`, `snow` and `preview` are this folder's; the others are
`../bridge/*.py`, which find this folder's `sculpt` and `scene`."""
import os
import runpy
import sys

here = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, here)
import sculpt  # noqa: E402

if __name__ == "__main__":
    what = sys.argv[1]
    if what == "sculpt":
        sculpt.build(sys.argv[2], float(sys.argv[3]) if len(sys.argv) > 3 else 0.0125)
    else:
        if what != "snow":
            import scene  # noqa: F401
        own = os.path.join(here, what + ".py")
        sys.argv = sys.argv[1:]
        runpy.run_path(own if os.path.exists(own) else os.path.join(here, "..", "bridge", what + ".py"), run_name="__main__")
