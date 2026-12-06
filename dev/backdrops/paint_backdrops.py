"""
Paint photos of the mountains over in the look of the game.

The game is painted: flat patches of colour, cool blue shadows, bright snow
and soft dark outlines. A photo on the horizon would clash with that, so
every photo is painted over: with broad strokes (a Kuwahara filter, which
flattens the texture and keeps the edges), pulled towards the cool light of
the snow, and outlined at its strong edges, the skyline and the ridges.

Usage::

    python dev/backdrops/paint_backdrops.py dev/backdrops/photos scenes/run/view/backdrops

cuts the panorama of every mountain out of its photo, as
``dev/backdrops/panoramas.json`` says (the photo ``<id>_<n>`` lies in
``<photos>/<id>/``), paints it, joins it with its mirror image (so that it
repeats without a seam as it slides in the curves) and saves it as
``out_dir/<mountain>.jpg``; the credits of the photos, from
``dev/backdrops/SOURCES.md``, go to ``out_dir/credits.json`` (for the game)
and to ``CREDITS.md`` at the root of the repository. The game reads
both from ``scenes/run/view/backdrops/``.
With ``--all``, it paints every photo whole instead, to choose from. Only
Pillow and numpy are needed.
"""

import argparse
import json
import re
import pathlib
import sys
from typing import Dict, Tuple

import numpy as np
from PIL import Image, ImageFilter

#: The painted picture is at most this wide, in pixels.
WIDTH = 1600

#: The shadows turn towards this blue, and the light towards this white
#: (the colours of the snow in slope.gdshader).
SHADOW = np.array([0.24, 0.32, 0.52])
LIGHT = np.array([0.97, 0.98, 1.0])

#: The bands of light of the cel shading.
BANDS = 6

#: The outlines.
INK = np.array([0.12, 0.17, 0.3])


def box_mean(values: np.ndarray, size: int) -> np.ndarray:
    """The mean over every box of size x size starting at each pixel."""
    padded = np.pad(values, ((0, size), (0, size)) + ((0, 0),) * (values.ndim - 2), mode="edge")
    table = np.cumsum(np.cumsum(padded, axis=0), axis=1)
    table = np.pad(table, ((1, 0), (1, 0)) + ((0, 0),) * (values.ndim - 2))
    height, width = values.shape[:2]
    total = (
        table[size : size + height, size : size + width]
        - table[:height, size : size + width]
        - table[size : size + height, :width]
        + table[:height, :width]
    )
    return total / (size * size)


def kuwahara(rgb: np.ndarray, radius: int) -> np.ndarray:
    """Paint with a brush of [radius]: every pixel takes the mean colour of
    the calmest of the four boxes around it (the Kuwahara filter), which
    flattens the texture into strokes and keeps the edges sharp."""
    size = radius + 1
    luminance = rgb @ np.array([0.299, 0.587, 0.114], dtype=np.float32)
    means = box_mean(rgb, size)
    spreads = box_mean(luminance**2, size) - box_mean(luminance, size) ** 2
    height, width = luminance.shape
    best = np.full((height, width), np.inf, dtype=np.float32)
    out = np.zeros_like(rgb)
    pad = ((radius, radius), (radius, radius))
    means = np.pad(means, pad + ((0, 0),), mode="edge")
    spreads = np.pad(spreads, pad, mode="edge")
    for dy in (0, radius):
        for dx in (0, radius):
            # The box from (y - radius + dy, x - radius + dx).
            mean = means[dy : dy + height, dx : dx + width]
            spread = spreads[dy : dy + height, dx : dx + width]
            calmer = spread < best
            best = np.where(calmer, spread, best)
            out = np.where(calmer[..., None], mean, out)
    return out


def recolour(rgb: np.ndarray) -> np.ndarray:
    """Pull the colours towards the cool light of the snow in the game."""
    luminance = rgb @ np.array([0.299, 0.587, 0.114])
    grey = luminance[..., None]
    # A touch more colour, as in a picture book.
    rgb = grey + (rgb - grey) * 1.1
    # The shadows a little bluer, the light whiter, and everything a bit
    # lighter, as if seen through the haze of the distance.
    shade = (1.0 - luminance)[..., None] ** 2
    light = np.clip((luminance - 0.65) / 0.35, 0.0, 1.0)[..., None]
    rgb = rgb * (1.0 - shade * 0.3) + SHADOW * shade * 0.3
    rgb = rgb * (1.0 - light * 0.3) + LIGHT * light * 0.3
    rgb = rgb * 0.9 + 0.1
    return np.clip(rgb, 0.0, 1.0)


def cel(rgb: np.ndarray) -> np.ndarray:
    """Shade in a few soft bands of light, as a painter would, keeping the
    hue: the light of every pixel is drawn halfway to its band."""
    luminance = rgb @ np.array([0.299, 0.587, 0.114], dtype=np.float32)
    level = luminance * BANDS
    step = np.floor(level)
    # A soft edge between two bands, not a hard step.
    band = (step + np.clip((level - step - 0.5) / 0.2 + 0.5, 0.0, 1.0)) / BANDS
    target = luminance + (band - luminance) * 0.6
    ratio = (target + 0.02) / (luminance + 0.02)
    return np.clip(rgb * ratio[..., None], 0.0, 1.0)


def outlines(rgb: np.ndarray) -> np.ndarray:
    """Find the strong edges (the skyline, the ridges, the trees against the
    snow) as a soft mask of 0..1, not the soft steps of the sky."""
    grey = Image.fromarray(
        (np.clip(rgb @ np.array([0.299, 0.587, 0.114]), 0, 1) * 255).astype(np.uint8)
    )
    grey = grey.filter(ImageFilter.GaussianBlur(1.2))
    edges = np.asarray(grey.filter(ImageFilter.FIND_EDGES), dtype=np.float32) / 255.0
    mask = np.clip((edges - 0.05) / 0.1, 0.0, 1.0)
    # The border of the picture is no edge: an outline there would show as a
    # seam where the panorama meets its mirror image.
    mask[:3, :] = 0.0
    mask[-3:, :] = 0.0
    mask[:, :3] = 0.0
    mask[:, -3:] = 0.0
    line = Image.fromarray((mask * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.6))
    return np.asarray(line, dtype=np.float32) / 255.0


PANORAMAS = pathlib.Path(__file__).resolve().parent / "panoramas.json"
SOURCES = pathlib.Path(__file__).resolve().parent / "SOURCES.md"
REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent.parent


def credit(photo: str) -> Dict[str, str]:
    """Read the credit of the [photo] from SOURCES.md."""
    text = SOURCES.read_text(encoding="utf-8")
    match = re.search(
        r"^### [^/\n]+ / " + re.escape(photo) + r"\.jpg\n(.*?)(?=^### |\Z)", text, re.M | re.S
    )
    assert match is not None, f"{photo}: not in {SOURCES}"
    fields = dict(re.findall(r"^- ([^:]+): (.*)$", match.group(1), re.M))
    licence, _, licence_url = fields["Licence"].partition(" — ")
    return {
        "author": re.sub(r"\s*\(.*$", "", fields["Author (as to be credited)"]).strip(),
        "licence": licence.strip(),
        "licence_url": licence_url.strip(),
        "source": fields["Source page"].strip(),
        "non_commercial": fields.get("NonCommercial", "no").strip().lower().startswith("yes"),
    }


def credits_markdown(credits: Dict[str, Dict], panoramas: Dict) -> str:
    """List the photos of the panoramas, as their licences ask."""
    lines = [
        "# Credits",
        "",
        "## Photos of the mountains",
        "",
        "The panoramas behind the runs (`scenes/run/view/backdrops/`) are painted after the photos",
        "below: cropped, scaled down, blurred, painted over in the look of the game",
        "(`dev/backdrops/paint_backdrops.py`) and joined with their mirror image.",
        "Each painted panorama is under the licence of its photo.",
        "",
        "| Mountain | Photo | Author | Licence |",
        "|---|---|---|---|",
    ]
    for mountain, entry in credits.items():
        photo = panoramas[mountain]["photo"]
        licence = (
            f"[{entry['licence']}]({entry['licence_url']})"
            if entry["licence_url"]
            else entry["licence"]
        )
        lines.append(
            f"| {mountain} | [{photo}]({entry['source']}) | {entry['author']} | {licence} |"
        )
    lines += [
        "",
        "The full records (the original files, the sizes, the notes) are in `dev/backdrops/SOURCES.md`.",
        "",
    ]
    return "\n".join(lines)


def paint(path: pathlib.Path, box: Tuple[float, float, float, float] = (0, 0, 1, 1)) -> Image.Image:
    """Paint the [box] of one photo over, in fractions of its size."""
    image = Image.open(path).convert("RGB")
    left, top, right, bottom = box
    image = image.crop(
        (
            round(left * image.width),
            round(top * image.height),
            round(right * image.width),
            round(bottom * image.height),
        )
    )
    if image.width > WIDTH:
        height = round(image.height * WIDTH / image.width)
        image = image.resize((WIDTH, height), Image.Resampling.LANCZOS)
    rgb = np.asarray(image, dtype=np.float32) / 255.0
    rgb = kuwahara(kuwahara(rgb, 5), 3)
    # Soften the square corners of the strokes.
    soft = Image.fromarray((rgb * 255.0 + 0.5).astype(np.uint8)).filter(ImageFilter.MedianFilter(5))
    rgb = np.asarray(soft.filter(ImageFilter.GaussianBlur(0.8)), dtype=np.float32) / 255.0
    line = outlines(rgb)[..., None] * 0.7
    rgb = recolour(cel(rgb))
    rgb = rgb * (1.0 - line) + INK * line
    return Image.fromarray((rgb * 255.0 + 0.5).astype(np.uint8))


def main() -> int:
    """Execute the main routine."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("photos", type=pathlib.Path, help="the folder of the photos, by mountain")
    parser.add_argument("out", type=pathlib.Path, help="the folder for the painted pictures")
    parser.add_argument(
        "--all", action="store_true", help="paint every photo whole, to choose from"
    )
    args = parser.parse_args()

    args.out.mkdir(parents=True, exist_ok=True)
    if args.all:
        for path in sorted(args.photos.glob("*/*.jpg")):
            target = args.out / path.name
            paint(path).save(target, quality=85, optimize=True)
            print(target)
        return 0

    panoramas = json.loads(PANORAMAS.read_text(encoding="utf-8"))
    credits = {}
    for mountain, panorama in panoramas.items():
        if mountain.startswith("_"):
            continue
        photo = str(panorama["photo"])
        place = photo.rsplit("_", 1)[0]
        picture = paint(args.photos / place / f"{photo}.jpg", tuple(panorama["box"]))
        both = Image.new("RGB", (picture.width * 2, picture.height))
        both.paste(picture, (0, 0))
        both.paste(picture.transpose(Image.Transpose.FLIP_LEFT_RIGHT), (picture.width, 0))
        target = args.out / f"{mountain}.jpg"
        both.save(target, quality=85, optimize=True)
        credits[mountain] = credit(photo)
        print(f"{target}: {both.width}x{both.height} from {photo}")
    (args.out / "credits.json").write_text(
        json.dumps(credits, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
    )
    (REPO_ROOT / "CREDITS.md").write_text(credits_markdown(credits, panoramas), encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main())
