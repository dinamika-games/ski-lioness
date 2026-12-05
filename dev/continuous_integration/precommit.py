#!/usr/bin/env python3
"""
Run the checks before a commit; CI runs the same.

Without --overwrite, nothing is written: the steps only check. With --overwrite,
the fixable steps (the formatting, the translation files) fix what they can,
and then still check.

While prototyping, run with --prototype: only the formatting, the lint and the
types (see DESIGN.md, "Order of work", and the guideline, section 1).

  venv/bin/python dev/continuous_integration/precommit.py [--prototype] [--overwrite]
  venv/bin/python dev/continuous_integration/precommit.py --select format lint --overwrite
  venv/bin/python dev/continuous_integration/precommit.py --skip e2e_tests
"""

import argparse
import concurrent.futures
import os
import pathlib
import re
import shlex
import subprocess
import sys
import time
from typing import Callable, Dict, Final, List, Pattern, Sequence, Set, Tuple, TypeVar

REPO_ROOT: Final[pathlib.Path] = pathlib.Path(__file__).resolve().parent.parent.parent
SOLUTION: Final[str] = "SkiLioness.sln"

# NOTE (mristin):
# Godot reports some errors only on the output, but still exits with zero.
# Any error fails: fix the leaks at exit instead of filtering them.
GODOT_ERROR_RE: Final[Pattern[str]] = re.compile(r"^(SCRIPT ERROR|ERROR|Parse Error)", re.MULTILINE)

#: The folders of the GDScripts which we format, lint and type-check.
GDSCRIPT_DIRS: Final[Tuple[str, ...]] = ("scenes", "tests", "dev")

#: The folders which hold no code of ours.
FOREIGN_DIRS: Final[Set[str]] = {"venv", "venv-ml", "addons", ".godot", ".git", ".cache"}

#: The extensions of the binaries, which must go into Git LFS.
BINARY_SUFFIXES: Final[Set[str]] = {
    ".onnx",
    ".png",
    ".jpg",
    ".jpeg",
    ".webp",
    ".gif",
    ".ogg",
    ".gz",
    ".wav",
    ".mp3",
    ".glb",
    ".blend",
    ".ttf",
    ".otf",
    ".dll",
    ".so",
    ".dylib",
}


def run(cmd: Sequence[str], timeout: float = 1800.0) -> Tuple[int, str]:
    """Run the command in the repository; return its exit code and its output."""
    try:
        completed = subprocess.run(
            list(cmd),
            cwd=REPO_ROOT,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
            errors="replace",
            timeout=timeout,
        )
    except FileNotFoundError as exception:
        return 127, f"Could not run {cmd[0]}: {exception}"
    except subprocess.TimeoutExpired as exception:
        output = exception.stdout or ""
        if isinstance(output, bytes):
            output = output.decode("utf-8", errors="replace")
        return -1, f"{output}\nTimed out after {timeout} seconds."

    return completed.returncode, completed.stdout


def run_and_report(cmd: Sequence[str], timeout: float = 1800.0) -> bool:
    """Run the command; print its output if it failed; return whether it passed."""
    print(f"Executing: {' '.join(shlex.quote(part) for part in cmd)}", flush=True)
    code, output = run(cmd, timeout)
    if code != 0:
        print(output, file=sys.stderr)
        print(f"Failed with the exit code {code}.", file=sys.stderr)
        return False
    return True


def godot_failed(code: int, output: str) -> bool:
    """Tell whether a Godot run failed, also when it exited with zero."""
    return code != 0 or GODOT_ERROR_RE.search(output) is not None


def gdscripts() -> List[pathlib.Path]:
    """List the GDScripts of the game, the tests and the development tools."""
    return sorted(
        path
        for directory in GDSCRIPT_DIRS
        if (REPO_ROOT / directory).exists()
        for path in (REPO_ROOT / directory).rglob("*.gd")
        if not FOREIGN_DIRS & set(path.relative_to(REPO_ROOT).parts)
    )


def existing(directories: Sequence[str]) -> List[str]:
    """Keep only the [directories] which exist (the tests come after the prototype)."""
    return [directory for directory in directories if (REPO_ROOT / directory).exists()]


def missing(path: str, comes_with: str) -> bool:
    """Report that [path] does not exist yet, and fail."""
    print(
        f"{path} does not exist yet; it comes with {comes_with} (see DESIGN.md, "
        f"'Order of work'). Run with --prototype, or --skip this step, until then.",
        file=sys.stderr,
    )
    return False


def format_code(args: argparse.Namespace) -> bool:
    """Format, or only check the formatting of, the GDScript, C# and Python code."""
    check = [] if args.overwrite else ["--check"]
    ok = run_and_report(
        [sys.executable, "-m", "gdtoolkit.formatter", *check, *existing(GDSCRIPT_DIRS)]
    )
    ok &= run_and_report(
        ["dotnet", "format", SOLUTION, *([] if args.overwrite else ["--verify-no-changes"])]
    )
    ok &= run_and_report([sys.executable, "-m", "black", "--line-length", "100", *check, "dev"])
    return ok


def lint(args: argparse.Namespace) -> bool:
    """Lint the GDScripts against the style guide (the types are checked by Godot)."""
    return run_and_report([sys.executable, "-m", "gdtoolkit.linter", *existing(GDSCRIPT_DIRS)])


def lfs(args: argparse.Namespace) -> bool:
    """Fail if a file matching an LFS pattern was committed as a plain blob."""
    return run_and_report(["git", "lfs", "fsck", "--pointers"])


def assets(args: argparse.Namespace) -> bool:
    """Check that every binary goes through LFS, and that every painting has its prompt."""
    ok = True

    attributes = (REPO_ROOT / ".gitattributes").read_text(encoding="utf-8")
    patterns = {line.split()[0] for line in attributes.splitlines() if "filter=lfs" in line}
    code, output = run(["git", "ls-files"])
    if code != 0:
        print(output, file=sys.stderr)
        return False
    for name in sorted(output.splitlines()):
        suffix = pathlib.Path(name).suffix.lower()
        if suffix in BINARY_SUFFIXES and f"*{suffix}" not in patterns:
            print(f"{name}: add *{suffix} to the LFS patterns in .gitattributes", file=sys.stderr)
            ok = False

    prompts = REPO_ROOT / "dev" / "pictures" / "prompts"
    for painting in sorted((REPO_ROOT / "dev" / "pictures" / "painted").glob("*.png")):
        stem = painting.stem.removesuffix("_GOOD")
        if not (prompts / f"{stem}.md").exists():
            print(
                f"{painting.relative_to(REPO_ROOT)}: commit its prompt as "
                f"dev/pictures/prompts/{stem}.md",
                file=sys.stderr,
            )
            ok = False

    return ok


def translations(args: argparse.Namespace) -> bool:
    """Check that the POT and PO files are up to date, and check the translations."""
    extract = "dev/translations/extract.py"
    if not (REPO_ROOT / extract).exists():
        return missing(extract, "the translations")
    ok = run_and_report([sys.executable, extract, *([] if args.overwrite else ["--check"])])
    return ok and run_and_report([sys.executable, "dev/translations/check.py"])


def build(args: argparse.Namespace) -> bool:
    """Build the C# part of the game (and its tests), so that Godot can load it."""
    return run_and_report(["dotnet", "build", SOLUTION, "--nologo"])


def godot_import(args: argparse.Namespace) -> bool:
    """
    Import the project.

    The import also refreshes the cache of the global class names, which the
    type-checks and the tests rely on.
    """
    cmd = [args.godot, "--headless", "--path", ".", "--import"]
    print(f"Executing: {' '.join(shlex.quote(part) for part in cmd)}", flush=True)
    code, output = run(cmd, timeout=600.0)
    if godot_failed(code, output):
        print(output, file=sys.stderr)
        return False
    return True


def check_scripts(args: argparse.Namespace) -> bool:
    """Type-check every GDScript with Godot, in parallel."""

    def one(script: pathlib.Path) -> Tuple[str, bool, str]:
        code, output = run(
            [args.godot, "--headless", "--path", ".", "--check-only", "--script", str(script)],
            timeout=120.0,
        )
        return str(script.relative_to(REPO_ROOT)), not godot_failed(code, output), output

    return parallel(one, gdscripts(), args.jobs)


def unit_tests(args: argparse.Namespace) -> bool:
    """Run the unit and property-based tests of the Godot-free core."""
    tests = REPO_ROOT / "tests" / "SkiLioness.Tests"
    if not tests.exists():
        return missing("tests/SkiLioness.Tests", "the tests")
    return run_and_report(["dotnet", "test", str(tests), "--nologo"])


def smoke_scenes(args: argparse.Namespace) -> bool:
    """Start the main scene and every test scene, and fail on any error."""
    scenes = ["res://scenes/main/main.tscn"] + [
        "res://" + path.relative_to(REPO_ROOT).as_posix()
        for path in sorted((REPO_ROOT / "scenes" / "tests").rglob("*.tscn"))
    ]

    def one(scene: str) -> Tuple[str, bool, str]:
        code, output = run(
            [
                args.godot,
                "--headless",
                "--path",
                ".",
                "--quit-after",
                "120",
                scene,
                "--",
                "--no-camera",
                "--mute",
            ],
            timeout=300.0,
        )
        return scene, not godot_failed(code, output), output

    return parallel(one, scenes, args.jobs)


def godot_test_scripts(end2end: bool) -> List[pathlib.Path]:
    """List the headless Godot tests, either the end-to-end ones or the others."""
    folder = REPO_ROOT / "tests" / "godot"
    return sorted(
        path
        for path in folder.rglob("test_*.gd")
        if ("end2end" in path.relative_to(folder).parts) == end2end
    )


def run_godot_tests(tests: List[pathlib.Path], args: argparse.Namespace) -> bool:
    """Run the headless Godot [tests] at a fixed frame rate, as fast as possible."""
    if not (REPO_ROOT / "tests" / "godot").exists():
        return missing("tests/godot", "the tests")

    def one(test: pathlib.Path) -> Tuple[str, bool, str]:
        # NOTE (mristin):
        # With the fixed frame rate, every frame advances the game by exactly
        # 1/60 s, so a seed replays the same on every machine.
        code, output = run(
            [
                args.godot,
                "--headless",
                "--fixed-fps",
                "60",
                "--path",
                ".",
                "--script",
                str(test),
                "--",
                "--no-camera",
                "--mute",
                f"--settings=user://tests/{test.stem}.cfg",
            ],
            timeout=900.0,
        )
        passed = "RESULT: OK" in output and not godot_failed(code, output)
        return str(test.relative_to(REPO_ROOT)), passed, output

    return parallel(one, tests, args.jobs)


def godot_tests(args: argparse.Namespace) -> bool:
    """Run the headless Godot tests outside of end2end/."""
    return run_godot_tests(godot_test_scripts(end2end=False), args)


def e2e_tests(args: argparse.Namespace) -> bool:
    """Run the seeded end-to-end bot with its contracts."""
    return run_godot_tests(godot_test_scripts(end2end=True), args)


T = TypeVar("T")


def parallel(one: Callable[[T], Tuple[str, bool, str]], items: List[T], jobs: int) -> bool:
    """Run [one] on every item in parallel; print the output of the failed ones."""
    ok = True
    with concurrent.futures.ThreadPoolExecutor(max_workers=max(1, jobs)) as executor:
        for name, passed, output in executor.map(one, items):
            print(f"{'PASS' if passed else 'FAIL'} {name}", flush=True)
            if not passed:
                print(output, file=sys.stderr)
                ok = False
    return ok


#: The steps, in the order they run: the fast ones first, so that a typo fails in seconds.
STEPS: Final[Dict[str, Callable[[argparse.Namespace], bool]]] = {
    "format": format_code,
    "lint": lint,
    "lfs": lfs,
    "assets": assets,
    "translations": translations,
    "build": build,
    "import": godot_import,
    "check_scripts": check_scripts,
    "unit_tests": unit_tests,
    "smoke_scenes": smoke_scenes,
    "godot_tests": godot_tests,
    "e2e_tests": e2e_tests,
}

#: While prototyping: only the formatting, the lint and the types, to iterate fast.
#: (The import comes before the type-checks, which rely on its cache of the class names.)
PROTOTYPE_STEPS: Final[List[str]] = ["format", "lint", "build", "import", "check_scripts"]

#: The steps which --overwrite fixes; every other step only checks.
OVERWRITABLE: Final[Set[str]] = {"format", "translations"}

#: The steps which need Godot.
GODOT_STEPS: Final[Set[str]] = {
    "import",
    "check_scripts",
    "smoke_scenes",
    "godot_tests",
    "e2e_tests",
}


def main() -> int:
    """Execute the entry point."""
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument(
        "--overwrite",
        action="store_true",
        help="Apply the auto-fixes (the formatting, the POT/PO files) instead of only checking.",
    )
    parser.add_argument(
        "--prototype",
        action="store_true",
        help="Run only the formatting, the lint and the types: " + " ".join(PROTOTYPE_STEPS),
    )
    parser.add_argument(
        "--select", nargs="+", choices=list(STEPS), default=None, help="Run only these steps."
    )
    parser.add_argument("--skip", nargs="+", choices=list(STEPS), default=[], help="Skip these.")
    parser.add_argument(
        "--godot",
        default=os.path.expanduser(os.environ.get("GODOT", "godot")),
        help="The Godot 4.6.2 .NET executable (default: $GODOT, then godot on the path)",
    )
    parser.add_argument(
        "--jobs",
        type=int,
        default=os.cpu_count() or 2,
        help="How many Godot processes run in parallel",
    )
    args = parser.parse_args()

    selected: List[str] = args.select or (PROTOTYPE_STEPS if args.prototype else list(STEPS))

    # NOTE (mristin):
    # The steps always run in the order of STEPS, whatever the order on the
    # command line.
    steps = [step for step in STEPS if step in selected and step not in args.skip]

    if GODOT_STEPS & set(steps):
        code, output = run([args.godot, "--version"], timeout=60.0)
        if code != 0 or ".mono" not in output:
            print(
                f"Expected the .NET build of Godot 4.6.2 at {args.godot!r}, "
                f"but got: {output.strip()!r}. Pass --godot or set GODOT; see CONTRIBUTING.md.",
                file=sys.stderr,
            )
            return 1

    start = time.perf_counter()
    for step in STEPS:
        if step not in steps:
            continue
        print(f"=== {step}", flush=True)
        step_start = time.perf_counter()
        if not STEPS[step](args):
            fix = " Run again with --overwrite to fix it." if step in OVERWRITABLE else ""
            print(f"The step {step} failed.{fix}", file=sys.stderr)
            return 1
        print(f"The step {step} passed in {time.perf_counter() - step_start:.1f} s.", flush=True)

    print(
        f"All the selected steps passed in {time.perf_counter() - start:.1f} s: {' '.join(steps)}"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
