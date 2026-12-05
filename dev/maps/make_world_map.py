#!/usr/bin/env python3

"""
Make the vector map of the world map from the real coastlines of the world.

We download the land polygons of Natural Earth (1:50m, public domain, see
https://www.naturalearthdata.com/about/terms-of-use/), pinned by their SHA-256,
simplify them to about a quarter of a degree, drop the tiny islands, and write
them in degrees (longitude, latitude) to scenes/world_map/world_map.json. The
game projects them itself, so that the map can wrap around east to west
(DESIGN.md, 7.5). No borders between countries.

    venv/bin/python dev/maps/make_world_map.py
"""

import argparse
import hashlib
import json
import pathlib
import sys
import urllib.request
from typing import List, Sequence, Tuple

import numpy as np

REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
URL = "https://raw.githubusercontent.com/nvkelso/natural-earth-vector/v5.1.2/geojson/ne_50m_land.geojson"
SHA256 = "e874b27a51d146452be360cafb3cc50c86001074a67d534113e6534682f9826b"
OUTPUT = REPO_ROOT / "scenes" / "world_map" / "world_map.json"

#: Simplify to this many degrees.
TOLERANCE = 0.25

#: Drop the land smaller than this many square degrees.
MIN_AREA = 0.6

#: Drop Antarctica below this latitude: the map ends there.
SOUTH = -62.0

Point = Tuple[float, float]


def download(cache: pathlib.Path) -> bytes:
    """Download the land, or read it from the cache, and check its SHA-256."""
    if cache.exists():
        data = cache.read_bytes()
    else:
        print(f"Downloading {URL} ...", file=sys.stderr)
        with urllib.request.urlopen(URL, timeout=120) as response:
            data = response.read()
        cache.parent.mkdir(parents=True, exist_ok=True)
        cache.write_bytes(data)
    digest = hashlib.sha256(data).hexdigest()
    if digest != SHA256:
        raise RuntimeError(f"Unexpected SHA-256 of {URL}: {digest}, expected {SHA256}")
    return data


def simplify(points: Sequence[Point], tolerance: float) -> List[Point]:
    """Simplify an open polyline (Douglas-Peucker)."""
    if len(points) < 3:
        return list(points)
    a, b = np.array(points[0]), np.array(points[-1])
    middle = np.array(points[1:-1])
    ab = b - a
    length = float(np.hypot(*ab))
    if length < 1e-9:
        distances = np.hypot(*(middle - a).T)
    else:
        distances = np.abs(ab[0] * (middle[:, 1] - a[1]) - ab[1] * (middle[:, 0] - a[0])) / length
    index = int(np.argmax(distances))
    if distances[index] <= tolerance:
        return [points[0], points[-1]]
    split = index + 1
    left = simplify(points[: split + 1], tolerance)
    right = simplify(points[split:], tolerance)
    return left[:-1] + right


def simplify_ring(points: List[Point], tolerance: float) -> List[Point]:
    """Simplify a closed ring, split at its two farthest-apart points."""
    if len(points) < 8:
        return points
    array = np.array(points)
    second = int(np.argmax(np.hypot(*(array - array[0]).T)))
    a = simplify(points[: second + 1], tolerance)
    b = simplify(points[second:] + points[:1], tolerance)
    return a[:-1] + b[:-1]


def self_intersects(points: Sequence[Point]) -> bool:
    """Check whether any two non-adjacent edges of the closed ring cross."""
    array = np.array(points, dtype=float)
    a = array
    b = np.roll(array, -1, axis=0)
    count = len(array)
    for i in range(count):
        p, q = a[i], b[i]
        # NOTE (mristin):
        # Skip the edge itself and its two neighbours, which share a corner.
        others = np.array(
            [j for j in range(count) if j not in (i, (i - 1) % count, (i + 1) % count)]
        )
        if len(others) == 0:
            continue
        r, t = a[others], b[others]

        def side(u: np.ndarray, v: np.ndarray, w: np.ndarray) -> np.ndarray:
            return (v[..., 0] - u[..., 0]) * (w[..., 1] - u[..., 1]) - (v[..., 1] - u[..., 1]) * (
                w[..., 0] - u[..., 0]
            )

        d1 = side(r, t, np.broadcast_to(p, r.shape))
        d2 = side(r, t, np.broadcast_to(q, r.shape))
        d3 = side(np.broadcast_to(p, r.shape), np.broadcast_to(q, r.shape), r)
        d4 = side(np.broadcast_to(p, r.shape), np.broadcast_to(q, r.shape), t)
        if np.any((d1 * d2 < 0) & (d3 * d4 < 0)):
            return True
    return False


def simplify_valid(points: List[Point], tolerance: float) -> List[Point]:
    """Simplify the ring, less and less until it does not cross itself.

    The game triangulates the land, and drops a ring which crosses itself
    (the Americas did, and were missing from the map).
    """
    while tolerance > 0.01:
        simple = simplify_ring(points, tolerance)
        if len(simple) >= 3 and not self_intersects(simple):
            return simple
        tolerance *= 0.5
    return points


def area(points: Sequence[Point]) -> float:
    array = np.array(points)
    x, y = array[:, 0], array[:, 1]
    return 0.5 * abs(float(np.dot(x, np.roll(y, -1)) - np.dot(y, np.roll(x, -1))))


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--cache",
        type=pathlib.Path,
        default=REPO_ROOT / ".cache" / "maps" / "ne_50m_land.geojson",
        help="Where to keep the download",
    )
    args = parser.parse_args()

    land = json.loads(download(args.cache))
    rings: List[List[float]] = []
    for feature in land["features"]:
        geometry = feature["geometry"]
        polygons = (
            [geometry["coordinates"]] if geometry["type"] == "Polygon" else geometry["coordinates"]
        )
        for polygon in polygons:
            ring = [(float(lon), max(float(lat), SOUTH)) for lon, lat in polygon[0]]
            if max(lat for _, lat in ring) <= SOUTH:
                continue
            if area(ring) < MIN_AREA:
                continue
            simple = simplify_valid(ring[:-1] if ring[0] == ring[-1] else ring, TOLERANCE)
            if len(simple) < 3:
                continue
            rings.append([round(v, 2) for point in simple for v in point])

    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT.write_text(
        json.dumps(
            {
                "_comment": (
                    "Generated by dev/maps/make_world_map.py from the land polygons of "
                    "Natural Earth (1:50m, public domain), in degrees: longitude, latitude."
                ),
                "source": URL,
                "land": rings,
            },
            separators=(",", ":"),
        )
        + "\n",
        encoding="utf-8",
    )
    print(f"Wrote {len(rings)} rings into {OUTPUT}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
