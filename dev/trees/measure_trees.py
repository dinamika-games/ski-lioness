"""
Measure where the painted trees and rocks stand on the snow.

The rules hit a skier against a tree (or a rock) only as wide as its picture
is low down, where the skis and the boots are; and the view draws each
picture with that part centred on the spot of the tree. This writes, into
``data/trees.json``, for every picture ``<kind>_<n>.png`` in
``scenes/run/view/trees/``: the middle and the half width of its lowest
``REACH`` metres, in metres across, for a tree of the usual size, measured
from the middle of the picture (not mirrored).

The heights of the trees and the width of the rocks, as drawn, are read from
the same file.

Usage::

    python dev/trees/measure_trees.py
"""

import json
import pathlib
import re
import sys
from typing import Dict, List

import numpy as np
from PIL import Image

REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
TREES_DIR = REPO_ROOT / "scenes" / "run" / "view" / "trees"
DATA = REPO_ROOT / "data" / "trees.json"

#: An alpha above this is the tree.
SOLID = 128

#: The skier meets a tree this high above the snow, in metres.
REACH = 1.5


def measure() -> None:
    """Measure every picture and write the footprints."""
    data = json.loads(DATA.read_text(encoding="utf-8"))
    heights: Dict[str, float] = data["heights"]
    rock_width = float(data["rock_width"])

    pictures: Dict[str, List[pathlib.Path]] = {}
    for path in TREES_DIR.glob("*.png"):
        match = re.fullmatch(r"(.+)_(\d+)\.png", path.name)
        if match is None:
            continue
        pictures.setdefault(match.group(1), []).append(path)

    footprints: Dict[str, List[List[float]]] = {}
    for kind in sorted(pictures):
        if kind != "rock" and kind not in heights:
            print(f"{kind}: no height in {DATA.name}, left out", file=sys.stderr)
            continue
        numbered = sorted(pictures[kind], key=lambda p: int(p.stem.rsplit("_", 1)[1]))
        footprints[kind] = []
        for path in numbered:
            alpha = np.array(Image.open(path).convert("RGBA"))[:, :, 3] > SOLID
            height, width = alpha.shape
            metre = rock_width / width if kind == "rock" else heights[kind] / height
            rows = alpha[max(0, height - int(round(REACH / metre))) :]
            columns = np.nonzero(rows.any(axis=0))[0]
            assert columns.size > 0, f"{path}: nothing at the foot"
            left = (columns[0] - width / 2) * metre
            right = (columns[-1] + 1 - width / 2) * metre
            footprints[kind].append([round((left + right) / 2, 3), round((right - left) / 2, 3)])

    data["footprints"] = footprints
    DATA.write_text(dumps(data), encoding="utf-8")
    print(f"{DATA.relative_to(REPO_ROOT)}: {sum(len(v) for v in footprints.values())} pictures")


def dumps(data: Dict[str, object]) -> str:
    """Write the data with one picture a line."""
    text = json.dumps(data, indent=2)
    # Put every [middle, half width] on one line.
    text = re.sub(
        r"\[\s+(-?[\d.]+),\s+(-?[\d.]+)\s+\]", lambda m: f"[{m.group(1)}, {m.group(2)}]", text
    )
    return text + "\n"


def main() -> int:
    """Execute the main routine."""
    measure()
    return 0


if __name__ == "__main__":
    sys.exit(main())
