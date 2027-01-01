"""
Turn an animated GIF of an animal into the strip the game draws.

The game draws a painted animal from ``scenes/run/view/animals/<id>.png``: its
frames side by side, facing right (see ``Drawings._painted_animal``).

The frames of a generated GIF wander: the feet go up and down by a few pixels
and the body drifts sideways, so the animal trembles in the game. This script
steadies every frame before it cuts the strip:

* a walker keeps its feet on one line, and its body (the upper part, without
  the swinging legs) at one place across;
* a bird keeps the tip of its beak at one place (only the wings beat);
* a bird seen from behind keeps the top of its head at one place;
* a hopper keeps its body at one place across, but hops up and down.

A buddy (an animal which skis along, seen from behind; ``--buddy``) is
steadied as a walker: its body stays calm and its skis swing under it.
(Keeping the skis in place instead let the body slide over them by up to a
third of its width, like rubber.)

Usage::

    python dev/animals/make_strip.py ~/Downloads/chamois.gif chamois
    python dev/animals/make_strip.py ~/Downloads/raven.gif raven --kind bird
    python dev/animals/make_strip.py ~/Downloads/hare.gif hare --kind hopper

Some GIFs come with clouds of snow around the animal (the rosella): with
``--alone``, only the part which holds the middle of the frame is kept.
"""

import argparse
import pathlib
import sys
from typing import List, Tuple

import numpy as np
from PIL import Image

REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
OUT_DIR = REPO_ROOT / "scenes" / "run" / "view" / "animals"

#: The buddies (the animals skiing along, seen from behind) go here.
BUDDY_DIR = REPO_ROOT / "scenes" / "run" / "view" / "buddies"

#: The game expects this many frames (``Drawings.ANIMAL_FRAMES``).
FRAMES = 12

#: An alpha above this is the animal.
SOLID = 8


def anchor(alpha: np.ndarray, kind: str) -> Tuple[float, float]:
    """Find the point of a frame that must not move, in pixels (x, y)."""
    ys, xs = np.nonzero(alpha)
    top, bottom = ys.min(), ys.max()
    left, right = xs.min(), xs.max()
    if kind == "bird_behind":
        # A bird seen from behind spreads its wings to both sides: keep the
        # top of its head, in the middle third, in place.
        middle = (xs >= left + (right - left) / 3) & (xs <= right - (right - left) / 3)
        head_top = ys[middle].min()
        crown = middle & (ys <= head_top + 0.1 * (bottom - top))
        return float(xs[crown].mean()), float(head_top)
    if kind == "bird":
        # The tip of the beak: the front of the bird. (The front quarter
        # held the tips of the wings in some frames of the condor.)
        tip = xs >= right - 6
        return float(right), float(ys[tip].mean())
    # The body: the upper 60 %, without the legs, which swing.
    upper = ys <= top + 0.6 * (bottom - top)
    x = float(xs[upper].mean())
    if kind == "hopper":
        return x, float("nan")
    return x, float(bottom)


def alone(frame: Image.Image) -> Image.Image:
    """Keep only the solid part which holds the point nearest the middle."""
    pixels = np.array(frame)
    solid = pixels[:, :, 3] > SOLID
    ys, xs = np.nonzero(solid)
    middle = np.array(solid.shape) / 2.0
    nearest = np.argmin((ys - middle[0]) ** 2 + (xs - middle[1]) ** 2)
    part = np.zeros_like(solid)
    part[ys[nearest], xs[nearest]] = True
    while True:
        grown = part.copy()
        grown[1:, :] |= part[:-1, :]
        grown[:-1, :] |= part[1:, :]
        grown[:, 1:] |= part[:, :-1]
        grown[:, :-1] |= part[:, 1:]
        grown &= solid
        if (grown == part).all():
            break
        part = grown
    pixels[~part] = 0
    return Image.fromarray(pixels)


def steady(frames: List[Image.Image], kind: str) -> List[Image.Image]:
    """Shift each frame so that its anchor lies where the first one's does."""
    alphas = [np.array(frame)[:, :, 3] > SOLID for frame in frames]
    anchors = [anchor(alpha, kind) for alpha in alphas]
    goal_x = float(np.mean([x for x, _ in anchors]))
    ys = [y for _, y in anchors if not np.isnan(y)]
    goal_y = float(np.mean(ys)) if ys else 0.0
    out = []
    for frame, (x, y) in zip(frames, anchors):
        dx = int(round(goal_x - x))
        dy = 0 if np.isnan(y) else int(round(goal_y - y))
        moved = Image.new("RGBA", frame.size)
        moved.paste(frame, (dx, dy))
        out.append(moved)
    return out


def strip(frames: List[Image.Image]) -> Image.Image:
    """Cut all frames to the box which holds every one, side by side."""
    box = None
    for frame in frames:
        b = frame.getchannel("A").point(lambda a: 255 if a > SOLID else 0).getbbox()
        if b is None:
            continue
        box = (
            b
            if box is None
            else (
                min(box[0], b[0]),
                min(box[1], b[1]),
                max(box[2], b[2]),
                max(box[3], b[3]),
            )
        )
    assert box is not None, "Every frame is empty"
    width, height = box[2] - box[0], box[3] - box[1]
    sheet = Image.new("RGBA", (width * len(frames), height))
    for k, frame in enumerate(frames):
        sheet.paste(frame.crop(box), (k * width, 0))
    return sheet


def wobble(frames: List[Image.Image], kind: str) -> Tuple[float, float]:
    """Report how far the anchors still wander, in pixels (across, up)."""
    anchors = [anchor(np.array(frame)[:, :, 3] > SOLID, kind) for frame in frames]
    xs = [x for x, _ in anchors]
    ys = [y for _, y in anchors if not np.isnan(y)]
    return max(xs) - min(xs), (max(ys) - min(ys)) if ys else 0.0


def main() -> int:
    """Execute the main routine."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("gif", type=pathlib.Path, help="the animated GIF")
    parser.add_argument("id", help="the id of the animal, as in data/mountains/*.json")
    parser.add_argument(
        "--kind",
        choices=["walker", "bird", "bird_behind", "hopper"],
        default="walker",
        help="how to steady the frames",
    )
    parser.add_argument(
        "--buddy",
        action="store_true",
        help="the animal skis along, seen from behind (scenes/run/view/buddies/)",
    )
    parser.add_argument(
        "--alone",
        action="store_true",
        help="drop whatever does not touch the animal (clouds of snow)",
    )
    args = parser.parse_args()

    image = Image.open(args.gif)
    frames = []
    for k in range(image.n_frames):
        image.seek(k)
        frames.append(image.convert("RGBA"))
    if args.alone:
        frames = [alone(frame) for frame in frames]
    if len(frames) != FRAMES:
        # Spread the cycle over the frames the game plays: each of its frames
        # shows the frame of the GIF at the same share of the cycle.
        print(f"{args.gif}: {len(frames)} frames, spread over {FRAMES}")
        frames = [frames[k * len(frames) // FRAMES] for k in range(FRAMES)]

    before = wobble(frames, args.kind)
    frames = steady(frames, args.kind)
    after = wobble(frames, args.kind)
    sheet = strip(frames)
    out_dir = BUDDY_DIR if args.buddy else OUT_DIR
    out_dir.mkdir(parents=True, exist_ok=True)
    target = out_dir / f"{args.id}.png"
    sheet.save(target)
    print(
        f"{target.relative_to(REPO_ROOT)}: {sheet.width // FRAMES}x{sheet.height} a frame; "
        f"the wobble went from {before[0]:.0f}x{before[1]:.0f} px to "
        f"{after[0]:.0f}x{after[1]:.0f} px (across x up)"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
