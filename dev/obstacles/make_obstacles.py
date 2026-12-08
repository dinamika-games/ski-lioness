"""
Cut painted logs into the pictures the game draws.

The game draws a fallen log from ``scenes/run/view/obstacles/log_<n>.png``
(see ``Drawings.fallen_log``): one log, lying across the run, cut to its
box. A painting holds several of them one above the other; it is cut where
the rows are empty. The kicker stays drawn in code and the streams are
painted into the snow by the slope shader, so both keep their shape in
depth.

Usage::

    python dev/obstacles/make_obstacles.py log ~/Downloads/logs-1.png ~/Downloads/logs-2.png
    python dev/obstacles/make_obstacles.py log ~/Downloads/logs.png --skip 1

The obstacles of a kind are numbered from 0, in the order of the paintings
and from the top down; the old pictures of the kind are removed first.
"""

import argparse
import pathlib
import sys
from typing import List, Tuple

import numpy as np
from PIL import Image

REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
OUT_DIR = REPO_ROOT / "scenes" / "run" / "view" / "obstacles"

#: An alpha above this is the obstacle.
SOLID = 8

#: The game draws an obstacle at most about this wide on the screen, in pixels.
WIDTH = 768

#: A gap between two obstacles is at least this high, in pixels.
GAP = 4


def rows(alpha: np.ndarray) -> List[Tuple[int, int]]:
    """Find the rows of the obstacles one above the other in a painting."""
    filled = alpha.any(axis=1)
    spans = []
    start = None
    empty = 0
    for y, full in enumerate(filled):
        if full:
            if start is None:
                start = y
            empty = 0
        elif start is not None:
            empty += 1
            if empty >= GAP:
                spans.append((start, y - empty + 1))
                start = None
                empty = 0
    if start is not None:
        spans.append((start, alpha.shape[0]))
    # Drop crumbs, e.g., a lone flake of snow.
    biggest = max(b - a for a, b in spans)
    return [(a, b) for a, b in spans if b - a > biggest * 0.2]


def obstacles(path: pathlib.Path) -> List[Image.Image]:
    """Cut the obstacles out of one painting, each to its box."""
    image = Image.open(path).convert("RGBA")
    alpha = np.array(image)[:, :, 3] > SOLID
    out = []
    for top, bottom in rows(alpha):
        part = image.crop((0, top, image.width, bottom))
        box = part.getchannel("A").point(lambda a: 255 if a > SOLID else 0).getbbox()
        assert box is not None, f"{path}: an empty obstacle"
        part = part.crop(box)
        if part.width > WIDTH:
            height = max(1, round(part.height * WIDTH / part.width))
            part = part.resize((WIDTH, height), Image.Resampling.LANCZOS)
        out.append(part)
    return out


def main() -> int:
    """Execute the main routine."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("kind", choices=["log"], help="the kind of the obstacles")
    parser.add_argument("pictures", type=pathlib.Path, nargs="+", help="the paintings")
    parser.add_argument(
        "--skip",
        type=int,
        nargs="*",
        default=[],
        help="leave out these obstacles, counted from 0 over all the paintings",
    )
    args = parser.parse_args()

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for old in [*OUT_DIR.glob(f"{args.kind}_*.png"), *OUT_DIR.glob(f"{args.kind}_*.png.import")]:
        old.unlink()
    found = 0
    number = 0
    for picture in args.pictures:
        for obstacle in obstacles(picture):
            found += 1
            if found - 1 in args.skip:
                continue
            target = OUT_DIR / f"{args.kind}_{number}.png"
            obstacle.save(target, optimize=True)
            print(
                f"{target.relative_to(REPO_ROOT)}: "
                f"{obstacle.width}x{obstacle.height} from {picture.name}"
            )
            number += 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
