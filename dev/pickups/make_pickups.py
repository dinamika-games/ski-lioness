"""
Cut painted pick-ups, markers and other things into the pictures the game draws.

The game draws the boosters, the gingerbread hearts, the stars, the slalom
flags and the edge poles from ``scenes/run/view/pickups/<name>.png`` when
there is one (see ``Drawings``), and in code otherwise. A painting holds the
things side by side; it is cut where the columns are empty, and each thing,
from the left, gets the next of the names. Other things (the plane of the world
map, the hut of the feast) go to their own folders with ``--out``.

Usage::

    python dev/pickups/make_pickups.py ~/Downloads/boosters.png --count 5 \\
        booster_wax booster_edges booster_springs booster_mitten booster_magnet
    python dev/pickups/make_pickups.py ~/Downloads/heart.png heart
    python dev/pickups/make_pickups.py ~/Downloads/markers.png flag_red flag_blue edge_pole -
    python dev/pickups/make_pickups.py ~/Downloads/planes.png --out scenes/world_map \\
        plane_top plane_side
"""

import argparse
import pathlib
import sys
from typing import List, Tuple

import numpy as np
from PIL import Image

REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
OUT_DIR = REPO_ROOT / "scenes" / "run" / "view" / "pickups"

#: An alpha above this is the thing.
SOLID = 8

#: The game draws a thing at most about this big on the screen, in pixels.
SIZE = 384

#: A gap between two things is at least this wide, in pixels.
GAP = 3


def columns(alpha: np.ndarray) -> List[Tuple[int, int]]:
    """Find the columns of the things side by side in a painting."""
    filled = alpha.any(axis=0)
    spans = []
    start = None
    empty = 0
    for x, full in enumerate(filled):
        if full:
            if start is None:
                start = x
            empty = 0
        elif start is not None:
            empty += 1
            if empty >= GAP:
                spans.append((start, x - empty + 1))
                start = None
                empty = 0
    if start is not None:
        spans.append((start, alpha.shape[1]))
    # Drop crumbs, e.g., a lone flake of snow.
    biggest = max(b - a for a, b in spans)
    return [(a, b) for a, b in spans if b - a > biggest * 0.15]


def main() -> int:
    """Execute the main routine."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("painting", type=pathlib.Path, help="the painting")
    parser.add_argument("names", nargs="+", help="the names of the things, from the left; - skips")
    parser.add_argument(
        "--out",
        type=pathlib.Path,
        default=OUT_DIR,
        help="the folder of the pictures, from the root of the repository",
    )
    parser.add_argument(
        "--size", type=int, default=SIZE, help="the longest side of a picture, in pixels"
    )
    parser.add_argument(
        "--count",
        type=int,
        default=0,
        help="cut the things, which touch, into this many equal parts of their box",
    )
    args = parser.parse_args()

    image = Image.open(args.painting).convert("RGBA")
    alpha = np.array(image)[:, :, 3] > SOLID
    if args.count > 0:
        xs = np.nonzero(alpha.any(axis=0))[0]
        left, width = int(xs[0]), int(xs[-1]) + 1 - int(xs[0])
        spans = [
            (left + k * width // args.count, left + (k + 1) * width // args.count)
            for k in range(args.count)
        ]
    else:
        spans = columns(alpha)
    if len(spans) != len(args.names):
        print(f"{args.painting}: {len(spans)} things, but {len(args.names)} names", file=sys.stderr)
        return 1
    out_dir = REPO_ROOT / args.out
    out_dir.mkdir(parents=True, exist_ok=True)
    for (left, right), name in zip(spans, args.names):
        if name == "-":
            continue
        part = image.crop((left, 0, right, image.height))
        box = part.getchannel("A").point(lambda a: 255 if a > SOLID else 0).getbbox()
        assert box is not None, f"{args.painting}: an empty thing"
        part = part.crop(box)
        scale = args.size / max(part.size)
        if scale < 1.0:
            size = (max(1, round(part.width * scale)), max(1, round(part.height * scale)))
            part = part.resize(size, Image.Resampling.LANCZOS)
        target = out_dir / f"{name}.png"
        part.save(target, optimize=True)
        print(f"{target.relative_to(REPO_ROOT)}: {part.width}x{part.height}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
