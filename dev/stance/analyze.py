#!/usr/bin/env python3
"""
Study a recording of dev/stance/record_stance.gd: did the vision read the stance right?

For a recording with --plan, check every called move against what it should read
(a lunge to the left steers left without a tuck, a tuck tucks without steering, a
jump counts once, standing up quickly is no jump, ...), and print a verdict per
move. For a free recording, print the signals between the marks.

Every recording also tells how well the vision saw the player: how many poses a
second, and how often the hips and the knees were seen.

  venv/bin/python dev/stance/analyze.py <recording.jsonl[.gz]> [--player 0] [--plot out.png]
"""

import argparse
import dataclasses
import gzip
import json
import math
import pathlib
import statistics
import sys
from typing import Callable, Dict, Final, List, Optional, Sequence, Tuple

#: The key points of COCO, in the order of the recording.
KEYPOINTS: Final[Tuple[str, ...]] = (
    "nose",
    "left eye",
    "right eye",
    "left ear",
    "right ear",
    "left shoulder",
    "right shoulder",
    "left elbow",
    "right elbow",
    "left wrist",
    "right wrist",
    "left hip",
    "right hip",
    "left knee",
    "right knee",
    "left ankle",
    "right ankle",
)

#: As in the vision: a key point counts from this score on.
THRESHOLD: Final[float] = 0.3

#: The value of the status "Ready" (see StanceStatus in SkiStanceMeter.cs).
READY: Final[float] = 5.0

#: The player needs this long to react to a call, in seconds; we judge the rest of the move.
REACTION: Final[float] = 1.2


@dataclasses.dataclass(frozen=True)
class Sample:
    """The values of one player on one pose."""

    t: float
    values: Dict[str, Optional[float]]
    keypoints: List[Optional[float]]

    def get(self, name: str) -> float:
        """Return the value, or NaN if it is unknown."""
        value = self.values.get(name)
        return math.nan if value is None else float(value)

    def score(self, index: int) -> float:
        """Return the score of the key point [index], 0 if it is unknown."""
        value = self.keypoints[index * 3 + 2]
        return 0.0 if value is None else float(value)


@dataclasses.dataclass(frozen=True)
class Segment:
    """A called move (or the time between two marks) and the samples in it."""

    label: str
    start: float
    end: float
    samples: List[Sample]

    def judged(self) -> List[Sample]:
        """The samples after the player had the time to react."""
        settle = self.start + min(REACTION, 0.4 * (self.end - self.start))
        return [sample for sample in self.samples if sample.t >= settle]


@dataclasses.dataclass(frozen=True)
class Recording:
    """What a recording holds for one player."""

    note: str
    samples: List[Sample]
    seen: int
    poses: int
    duration: float
    segments: List[Segment]


def read(path: pathlib.Path, player: int) -> Recording:
    """Read the recording at [path] for the [player]."""
    note = ""
    samples: List[Sample] = []
    poses = 0
    marks: List[Tuple[float, str]] = []
    first = math.nan
    last = math.nan
    opened = (
        gzip.open(path, "rt", encoding="utf-8")
        if path.suffix == ".gz"
        else path.open(encoding="utf-8")
    )
    with opened as handle:
        for number, line in enumerate(handle, start=1):
            line = line.strip()
            if not line:
                continue
            try:
                record = json.loads(line)
            except json.JSONDecodeError as exception:
                raise ValueError(f"{path}:{number}: not JSON: {exception}") from exception
            t = float(record["t"])
            first = t if math.isnan(first) else first
            last = t
            if record["kind"] == "start":
                note = record.get("note", "")
            elif record["kind"] == "mark":
                marks.append((t, record["name"]))
            elif record["kind"] == "pose":
                poses += 1
                players = record["players"]
                if player < len(players) and players[player] is not None:
                    entry = players[player]
                    samples.append(Sample(t, entry["signals"], entry["keypoints"]))

    steps = [(t, name.removeprefix("step:")) for t, name in marks if name.startswith("step:")]
    if steps:
        bounds = steps + [(last, "")]
        segments = [
            Segment(label, start, end, [s for s in samples if start <= s.t < end])
            for (start, label), (end, _) in zip(bounds, bounds[1:])
        ]
    else:
        cuts = [first] + [t for t, _ in marks] + [last]
        names = ["start"] + [name for _, name in marks]
        segments = [
            Segment(name, start, end, [s for s in samples if start <= s.t < end])
            for name, start, end in zip(names, cuts, cuts[1:])
            if end > start
        ]

    return Recording(
        note=note,
        samples=samples,
        seen=len(samples),
        poses=poses,
        duration=0.0 if math.isnan(first) else last - first,
        segments=segments,
    )


def finite(values: Sequence[float]) -> List[float]:
    """Keep the values which are not NaN."""
    return [value for value in values if not math.isnan(value)]


def mean(values: Sequence[float]) -> float:
    """Return the mean of the known values, or NaN."""
    known = finite(values)
    return statistics.fmean(known) if known else math.nan


def extreme(values: Sequence[float], pick: Callable[[List[float]], float]) -> float:
    """Return the min or the max of the known values, or NaN."""
    known = finite(values)
    return pick(known) if known else math.nan


def jumps_in(segment: Segment) -> int:
    """Count the jumps the meter saw during the segment."""
    counts = finite([sample.get("jumps") for sample in segment.samples])
    return int(max(counts) - min(counts)) if counts else 0


@dataclasses.dataclass(frozen=True)
class Reading:
    """What the meter read during the judged part of a move."""

    steer_mean: float
    steer_min: float
    steer_max: float
    tuck_mean: float
    tuck_max: float
    jumps: int
    ready: float
    hands_up: bool


def reading(segment: Segment) -> Reading:
    """Summarize what the meter read in the [segment]."""
    judged = segment.judged()
    steer = [sample.get("steer") for sample in judged]
    tuck = [sample.get("tuck") for sample in judged]
    ready = [sample.get("status") == READY for sample in judged]
    return Reading(
        steer_mean=mean(steer),
        steer_min=extreme(steer, min),
        steer_max=extreme(steer, max),
        tuck_mean=mean(tuck),
        tuck_max=extreme(tuck, max),
        jumps=jumps_in(segment),
        ready=sum(ready) / len(ready) if ready else 0.0,
        hands_up=any(sample.get("hands_up_held") == 1 for sample in judged),
    )


#: What each move of the plan should read: a list of (what, check) by label.
EXPECTATIONS: Final[Dict[str, List[Tuple[str, Callable[[Reading], bool]]]]] = {
    "stand": [
        ("no steer", lambda r: abs(r.steer_mean) < 0.15),
        ("no tuck", lambda r: r.tuck_max < 0.15),
        ("no jump", lambda r: r.jumps == 0),
    ],
    "lunge_left": [
        ("steers left", lambda r: r.steer_mean < -0.5),
        ("no tuck", lambda r: r.tuck_max < 0.2),
        ("no jump", lambda r: r.jumps == 0),
    ],
    "lunge_right": [
        ("steers right", lambda r: r.steer_mean > 0.5),
        ("no tuck", lambda r: r.tuck_max < 0.2),
        ("no jump", lambda r: r.jumps == 0),
    ],
    "lunge_left_small": [
        ("steers left a little", lambda r: -0.8 < r.steer_mean < -0.05),
        ("no tuck", lambda r: r.tuck_max < 0.2),
    ],
    "lunge_right_small": [
        ("steers right a little", lambda r: 0.05 < r.steer_mean < 0.8),
        ("no tuck", lambda r: r.tuck_max < 0.2),
    ],
    "tuck": [
        ("tucks", lambda r: r.tuck_mean > 0.5),
        ("no steer", lambda r: abs(r.steer_mean) < 0.2),
        ("no jump", lambda r: r.jumps == 0),
    ],
    "tuck_lunge_left": [
        ("steers left", lambda r: r.steer_mean < -0.5),
        ("tucks", lambda r: r.tuck_mean > 0.3),
    ],
    "tuck_lunge_right": [
        ("steers right", lambda r: r.steer_mean > 0.5),
        ("tucks", lambda r: r.tuck_mean > 0.3),
    ],
    "slalom": [
        ("steers both ways", lambda r: r.steer_min < -0.5 and r.steer_max > 0.5),
        ("no jump", lambda r: r.jumps == 0),
    ],
    "jump": [("one jump", lambda r: r.jumps == 1)],
    "tuck_up_fast": [("no jump", lambda r: r.jumps == 0)],
    "hands_up": [("hands up held", lambda r: r.hands_up)],
}


def number(value: float, signed: bool = False) -> str:
    """Format the [value] for the table."""
    if math.isnan(value):
        return "    ?"
    return f"{value:+5.2f}" if signed else f"{value:5.2f}"


def report_vision(recording: Recording) -> None:
    """Print how well the vision saw the player."""
    rate = recording.poses / recording.duration if recording.duration > 0 else 0.0
    print(f"Note: {recording.note or '(none)'}")
    print(
        f"{recording.duration:.1f} s, {recording.poses} poses ({rate:.1f} a second), "
        f"the player in {recording.seen} of them"
    )
    if recording.samples:
        print("Seen key points (score >= %.1f):" % THRESHOLD)
        for index in (5, 6, 11, 12, 13, 14, 15, 16):
            seen = sum(1 for s in recording.samples if s.score(index) >= THRESHOLD)
            print(f"  {KEYPOINTS[index]:<15} {100.0 * seen / len(recording.samples):5.1f} %")
        statuses = [s.get("status") for s in recording.samples]
        names = [
            "Absent",
            "HipsHidden",
            "NoHeadroom",
            "TooFar",
            "NarrowStance",
            "Ready",
            "TooClose",
        ]
        shares = ", ".join(
            f"{name} {100.0 * statuses.count(float(i)) / len(statuses):.0f} %"
            for i, name in enumerate(names)
            if statuses.count(float(i)) > 0
        )
        print(f"Status: {shares}")
    print()


def report_segments(recording: Recording) -> int:
    """Print what the meter read in every segment; return how many checks failed."""
    print(
        f"{'move':<18} {'s':>5} {'ready':>6} {'steer':>6} {'min':>6} {'max':>6} "
        f"{'tuck':>6} {'max':>6} {'jumps':>5}  verdict"
    )
    failed = 0
    checked = 0
    for segment in recording.segments:
        r = reading(segment)
        verdicts = []
        for what, check in EXPECTATIONS.get(segment.label, []):
            checked += 1
            if check(r):
                verdicts.append(f"ok {what}")
            else:
                verdicts.append(f"FAIL {what}")
                failed += 1
        print(
            f"{segment.label:<18} {segment.end - segment.start:5.1f} {100 * r.ready:5.0f}% "
            f"{number(r.steer_mean, True):>6} {number(r.steer_min, True):>6} "
            f"{number(r.steer_max, True):>6} {number(r.tuck_mean):>6} {number(r.tuck_max):>6} "
            f"{r.jumps:>5}  {', '.join(verdicts)}"
        )
    if checked:
        print()
        print(f"{checked - failed} of {checked} checks passed.")
    return failed


def plot(recording: Recording, path: pathlib.Path) -> None:
    """Draw the main signals over time with the moves into a PNG at [path]."""
    import matplotlib

    matplotlib.use("Agg")
    import matplotlib.pyplot as plt

    names = ["offset", "steer", "drop", "tuck", "hip_rise", "shoulder_rise", "unit"]
    figure, axes = plt.subplots(len(names), 1, figsize=(16, 2.2 * len(names)), sharex=True)
    times = [s.t for s in recording.samples]
    for axis, name in zip(axes, names):
        axis.plot(times, [s.get(name) for s in recording.samples], linewidth=1.2)
        axis.set_ylabel(name)
        axis.grid(alpha=0.3)
        for segment in recording.segments:
            axis.axvline(segment.start, color="red", alpha=0.3, linewidth=0.8)
    for segment in recording.segments:
        axes[0].text(segment.start, axes[0].get_ylim()[1], segment.label, fontsize=7, rotation=45)
    axes[-1].set_xlabel("t (s)")
    figure.tight_layout()
    figure.savefig(path, dpi=100)
    print(f"Plotted into {path}")


def main() -> int:
    """Execute the entry point."""
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument(
        "recording",
        type=pathlib.Path,
        help="The .jsonl of record_stance.gd, maybe gzipped (.jsonl.gz)",
    )
    parser.add_argument("--player", type=int, default=0, help="The player to study (0 or 1)")
    parser.add_argument("--plot", type=pathlib.Path, help="Draw the signals into this PNG")
    args = parser.parse_args()

    if not args.recording.exists():
        print(f"The recording {args.recording} does not exist.", file=sys.stderr)
        return 1

    try:
        recording = read(args.recording, args.player)
    except ValueError as exception:
        print(str(exception), file=sys.stderr)
        return 1

    if not recording.samples:
        print(f"The player {args.player} is never seen in {args.recording}.", file=sys.stderr)
        return 1

    report_vision(recording)
    failed = report_segments(recording)
    if args.plot is not None:
        plot(recording, args.plot)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
