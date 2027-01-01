"""Puts the pictures of several looks on one lettered board or into one clip.

    python3 tools/mockups/board.py SPEC.json PICTURES OUT

SPEC is a list. PICTURES is the folder that render.sh filled. Needs Pillow, and ffmpeg for a clip.
A board: {"file": "x.jpg", "columns": 2, "width": 760, "crop": [x0, y0, x1, y1],
          "pictures": [["folder/shot.png", "caption"], ...]}
A clip:  {"file": "x.mp4", "width": 720, "crop": [...], "clips": [["folder", "caption"], ...]}
         One under the other, at the same moment. With "back": true it also runs back to the start;
         without it the finger should bring the mirror back, which shows more.
"crop" is in dots of the picture, the same for all. "quality" can be set for a board.
"""
import glob
import json
import os
import subprocess
import sys
import tempfile

from PIL import Image, ImageDraw, ImageFont

NIGHT, INK, GAP, BAR = (14, 20, 31), (226, 232, 242), 14, 64
FONTS = ("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", "/System/Library/Fonts/Helvetica.ttc")


def sheet(pictures, captions, columns):
    """All pictures have one size. An empty caption leaves the bar empty."""
    font = ImageFont.truetype(next(f for f in FONTS if os.path.exists(f)), 32)
    wide, high = pictures[0].size
    rows = (len(pictures) + columns - 1) // columns
    board = Image.new("RGB", ((wide + GAP) * columns - GAP, (high + BAR + GAP) * rows - GAP), NIGHT)
    draw = ImageDraw.Draw(board)
    for i, (picture, caption) in enumerate(zip(pictures, captions)):
        x, y = i % columns * (wide + GAP), i // columns * (high + BAR + GAP)
        draw.text((x + 18, y + BAR / 2), caption, font=font, fill=INK, anchor="lm")
        board.paste(picture, (x, y + BAR))
    return board


def cut(path, spec):
    x0, y0, x1, y1 = spec["crop"]
    size = (spec["width"], round(spec["width"] * (y1 - y0) / (x1 - x0)))
    return Image.open(path).convert("RGB").crop((x0, y0, x1, y1)).resize(size, Image.LANCZOS)


def clip(spec, pictures, out):
    runs = [sorted(glob.glob(os.path.join(pictures, folder, "f*.jpg"))) for folder, _ in spec["clips"]]
    count = min(map(len, runs))
    if count == 0:
        sys.exit("no moving pictures: run render.sh with EVERY=1")
    order = list(range(count))
    if spec.get("back"):
        order += [count - 1] * 18 + order[::-1] + [0] * 14
    with tempfile.TemporaryDirectory() as folder:
        made = {}
        for n, i in enumerate(order):
            if i not in made:
                made[i] = sheet([cut(run[i], spec) for run in runs], [c for _, c in spec["clips"]], 1)
                made[i] = made[i].crop((0, 0, made[i].width // 2 * 2, made[i].height // 2 * 2))
            made[i].save(f"{folder}/{n:05d}.jpg", quality=94)
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-framerate", "30", "-i", f"{folder}/%05d.jpg",
                        "-vf", "format=yuv420p", "-c:v", "libx264", "-crf", "20", "-movflags", "+faststart", out],
                       stdin=subprocess.DEVNULL, check=True)


def main():
    spec_file, pictures, out = sys.argv[1:4]
    os.makedirs(out, exist_ok=True)
    for spec in json.load(open(spec_file)):
        path = os.path.join(out, spec["file"])
        if "clips" in spec:
            clip(spec, pictures, path)
        else:
            board = sheet([cut(os.path.join(pictures, p), spec) for p, _ in spec["pictures"]],
                          [c for _, c in spec["pictures"]], spec["columns"])
            board.save(path, quality=spec.get("quality", 87))
        print(path, os.path.getsize(path) // 1024, "KB")


if __name__ == "__main__":
    main()
