"""
Cut the painted things of a mountain's story into the pictures the game draws.

The game draws the thing the skier collects on a mountain from
``scenes/run/view/items/<mountain>.png`` and its hidden souvenir from
``<mountain>_hidden.png`` there (see ``Items.painting``). One painting
holds both, side by side: the thing on the left, the souvenir on the right
(as the prompts ask). Each is cut to its box and scaled down.

Usage::

    python dev/items/make_items.py davos ~/Downloads/cowbells.png
"""

import argparse
import pathlib
import sys
from typing import List, Tuple

import numpy as np
from PIL import Image

REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
OUT_DIR = REPO_ROOT / "scenes" / "run" / "view" / "items"

#: An alpha above this is the thing.
SOLID = 8

#: The game draws a thing at most about this big on the screen, in pixels.
SIZE = 256


def halves(alpha: np.ndarray) -> List[Tuple[int, int]]:
    """Find the columns of the two things: split at the widest empty gap."""
    filled = alpha.any(axis=0)
    xs = np.nonzero(filled)[0]
    assert xs.size > 0, "an empty picture"
    best, split = 0, -1
    for a, b in zip(xs[:-1], xs[1:]):
        if b - a > best:
            best, split = b - a, int(a) + 1
    assert best > 1, "the two things touch: no empty column between them"
    return [(int(xs[0]), split), (split, int(xs[-1]) + 1)]


def cut(image: Image.Image, left: int, right: int) -> Image.Image:
    """Cut one thing to its box and scale it down."""
    part = image.crop((left, 0, right, image.height))
    box = part.getchannel("A").point(lambda a: 255 if a > SOLID else 0).getbbox()
    assert box is not None, "an empty thing"
    part = part.crop(box)
    scale = SIZE / max(part.size)
    if scale < 1.0:
        size = (max(1, round(part.width * scale)), max(1, round(part.height * scale)))
        part = part.resize(size, Image.Resampling.LANCZOS)
    return part


def main() -> int:
    """Execute the main routine."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mountain", help="the id of the mountain, as in data/mountains/")
    parser.add_argument(
        "picture", type=pathlib.Path, help="the painting: thing left, souvenir right"
    )
    args = parser.parse_args()

    image = Image.open(args.picture).convert("RGBA")
    spans = halves(np.array(image)[:, :, 3] > SOLID)
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for (left, right), suffix in zip(spans, ["", "_hidden"]):
        thing = cut(image, left, right)
        target = OUT_DIR / f"{args.mountain}{suffix}.png"
        thing.save(target, optimize=True)
        print(f"{target.relative_to(REPO_ROOT)}: {thing.width}x{thing.height}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
