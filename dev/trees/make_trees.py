"""
Cut painted trees and rocks into the pictures the game draws.

The game draws a painted tree from ``scenes/run/view/trees/<kind>_<n>.png``
(see ``Drawings.tree``), and a rock from ``rock_<n>.png`` there
(``Drawings.rock``): one tree, standing on the bottom edge of the picture,
cut to its box. A picture may hold one tree or a row of them; a row is cut
where the columns are empty (or into equal parts with ``--count``).

Usage::

    python dev/trees/make_trees.py larch ~/Downloads/larch-1.png ~/Downloads/larch-2.png
    python dev/trees/make_trees.py birch ~/Downloads/birch_row.png --count 4
    python dev/trees/make_trees.py rock ~/Downloads/rocks.png

The trees of a kind are numbered from 0, in the order of the pictures; the
old pictures of the kind are removed first. Then ``measure_trees.py``
measures where every picture stands on the snow.
"""

import argparse
import pathlib
import sys
from typing import List, Tuple

import numpy as np
from PIL import Image

import measure_trees

REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
OUT_DIR = REPO_ROOT / "scenes" / "run" / "view" / "trees"

#: An alpha above this is the tree.
SOLID = 8

#: The game draws a tree at most about this tall on the screen, in pixels.
HEIGHT = 512

#: A gap between two trees of a row is at least this wide, in pixels.
GAP = 4


def columns(alpha: np.ndarray, count: int) -> List[Tuple[int, int]]:
    """Find the columns of the trees side by side in a picture."""
    width = alpha.shape[1]
    if count > 0:
        return [(k * width // count, (k + 1) * width // count) for k in range(count)]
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
        spans.append((start, width))
    # Drop crumbs, e.g., a lone flake of snow.
    biggest = max(b - a for a, b in spans)
    return [(a, b) for a, b in spans if b - a > biggest * 0.2]


def trees(path: pathlib.Path, count: int) -> List[Image.Image]:
    """Cut the trees out of one picture, each to its box."""
    image = Image.open(path).convert("RGBA")
    alpha = np.array(image)[:, :, 3] > SOLID
    out = []
    for left, right in columns(alpha, count):
        part = image.crop((left, 0, right, image.height))
        box = part.getchannel("A").point(lambda a: 255 if a > SOLID else 0).getbbox()
        assert box is not None, f"{path}: an empty tree"
        part = part.crop(box)
        if part.height > HEIGHT:
            width = max(1, round(part.width * HEIGHT / part.height))
            part = part.resize((width, HEIGHT), Image.Resampling.LANCZOS)
        out.append(part)
    return out


def main() -> int:
    """Execute the main routine."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("kind", help="the kind of the trees, as in Mountain.TREES, or rock")
    parser.add_argument("pictures", type=pathlib.Path, nargs="+", help="the painted trees")
    parser.add_argument(
        "--count",
        type=int,
        default=0,
        help="cut every picture into this many equal parts (0: cut where it is empty)",
    )
    args = parser.parse_args()

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for old in [*OUT_DIR.glob(f"{args.kind}_*.png"), *OUT_DIR.glob(f"{args.kind}_*.png.import")]:
        old.unlink()
    number = 0
    for picture in args.pictures:
        for tree in trees(picture, args.count):
            target = OUT_DIR / f"{args.kind}_{number}.png"
            tree.save(target, optimize=True)
            print(
                f"{target.relative_to(REPO_ROOT)}: {tree.width}x{tree.height} from {picture.name}"
            )
            number += 1
    measure_trees.measure()
    return 0


if __name__ == "__main__":
    sys.exit(main())
