# Contributing

## Overview

The game is made with [Godot] 4.6.2 (.NET), in GDScript for the game and C# for the vision, as described in [DESIGN.md](DESIGN.md) ("Technical design") and in the guideline of [distilled-experience](../distilled-experience/README.md).

* **The game** lives in `scenes/`; for now, only the entry point `scenes/main/` (it shows the title).
* **The development tools** live in `dev/`, which Godot ignores (`dev/.gdignore`), so that they are never released with the game.

We are prototyping: until the game is playable end to end, the checks are only the formatting, the lint and the types (see "Checks before a pull request").
The tests, the translations and the saves come once the game works (DESIGN.md, "Order of work").

[Godot]: https://godotengine.org

## Setting up

You need [Git LFS], the .NET 8 SDK, the **.NET** build of Godot 4.6.2 and Python 3.10+.

```
export GODOT=~/apps/Godot_v4.6.2-stable_mono_linux_x86_64/Godot_v4.6.2-stable_mono_linux.x86_64
git lfs install && git lfs pull
python3 -m venv venv && touch venv/.gdignore
venv/bin/pip install -r dev/requirements.txt
dotnet build SkiLioness.sln
$GODOT --headless --path . --import
```

**Do not skip the `.gdignore`!**
Without it, Godot imports the whole virtual environment.

[Git LFS]: https://git-lfs.com

## Running the game

```
$GODOT --path .
```

Escape quits.

## Trying the stance with the camera

The controls (DESIGN.md, section 5) are read by `SkiStanceMeter` in
`scenes/vision/core/`. Try them with:

```
$GODOT --path . --script dev/stance/record_stance.gd -- --plan
```

It shows the mirrored camera picture with the skeleton, the steer and the
tuck as bars, a lamp for every jump, a small slope to ski on, and the signals
over the last ten seconds. `--plan` calls about a minute and a half of moves
(stand, lunges, tucks, a slalom, jumps, quick stand-ups, hands up) with a
beep. Without it, move as you like; Space marks a moment;
Escape quits. There is no calibration: the meter adapts to the player on the fly. `--log-pose` also prints the stance into the log.

The tool records only numbers (the key points and the signals) into
`~/Downloads/stance_recordings/`; `--no-record` records nothing. Check a
recording with:

```
venv/bin/python dev/stance/analyze.py ~/Downloads/stance_recordings/<file>.jsonl --plot out.png
```

It prints for every move what the vision read and whether that is right
(e.g., a lunge to the left steers left without a tuck, a jump counts once).

To see what a change of the stance meter does to real poses before playing, replay recordings through the meter of the game as it is now (no Godot, no camera):

```
dotnet run --project dev/stance/replay -- [--every 6] [--no-legs] [--set SpineShare=0 ...] tests/data/stance/<file>.jsonl.gz
```

`--set` overrides a tuning number of `SkiStanceMeter` (compare a reading with and without a change), and `--no-legs` drops the knees and the ankles, as a laptop camera often misses them.
Recordings are never committed.

## Panoramas of the mountains

The horizon of every mountain is painted over from a free photo (CC0, CC BY or CC BY-SA, never ND).
The photos lie in `dev/backdrops/photos/<mountain>/`, their sources and licences in `dev/backdrops/SOURCES.md`, and the strip cut out of each in `dev/backdrops/panoramas.json`.
To paint them again (e.g., after changing a strip or adding a photo):

```
venv/bin/python dev/backdrops/paint_backdrops.py dev/backdrops/photos scenes/run/view/backdrops
```

It writes the painted panoramas, `scenes/run/view/backdrops/credits.json` (the credit the mountain screen shows) and `CREDITS.md`; a new picture needs `mipmaps/generate=true` in its `.import`.
With `--all` it paints every photo whole into another folder, to choose from.

## Checks before a pull request

`dev/continuous_integration/precommit.py` is the one entry point for every check, locally and in CI.
While prototyping, run:

```
venv/bin/python dev/continuous_integration/precommit.py --prototype [--overwrite]
```

The steps run in a fixed order, the fast ones first:

| Step | Checks | With `--overwrite` |
|---|---|---|
| `format` | gdformat, `dotnet format`, black | re-formats |
| `lint` | gdlint | |
| `lfs`, `assets` | the binaries are in Git LFS; every painting has its prompt | |
| `translations` | the POT/PO files are up to date (comes with the translations) | re-extracts, merges |
| `build`, `import`, `check_scripts` | `dotnet build`; the Godot import; `--check-only` on every GDScript | |
| `unit_tests` | `dotnet test` (comes with the tests) | |
| `smoke_scenes` | the main scene and every test scene start without an error | |
| `godot_tests`, `e2e_tests` | the headless Godot tests and the end-to-end bot (come with the tests) | |

`--prototype` runs `format`, `lint`, `build`, `import` and `check_scripts`.
Without `--overwrite` nothing is written: CI never passes it, so an unformatted file fails CI instead of being fixed there.
Choose the steps with `--select <step>...` or `--skip <step>...`, e.g., `--select format lint --overwrite`.

The GitHub workflow `.github/workflows/ci.yaml` runs the same script on every push to `main` and every pull request.

## Recording the game

Play and record the screen (GNOME on Wayland; `apt install python3-gi gstreamer1.0-pipewire gstreamer1.0-plugins-ugly`); the recording stops when you quit the game:

```
dev/recording/record_game.sh ~/Videos/ski-lioness.mkv --fresh
```

`--fresh` starts a new tour and leaves your saved one alone.
Then cut the best bits, in seconds, into the GIF of the README (6–7 MB):

```
BLUR=140:76:1023:28 WIDTH=560 SPEED=1.25 \
  dev/recording/make_gif.sh ~/Videos/ski-lioness.mkv docs/gameplay.gif "48.5 51.5" "65.5 78.7"
```

`BLUR` hides the face in the camera picture; the box does not follow the head, so check every frame, also for other people in the room.

## Packaging

Package the game for Linux, Windows and macOS with:

```
venv/bin/python dev/package.py [--platforms linux windows macos]
```

It needs the export templates of Godot 4.6.2 .NET (Editor → Manage Export Templates).
The script exports the presets of `export_presets.cfg` into `build/`, adds our license, the credits and the third-party licenses, copies the camera extension next to the Windows executable, and zips everything into `dist/ski-lioness-<version>-<platform>.zip`.
Export with the script rather than from the editor, or the Windows package has no camera.
It fails if Godot reports an error (Godot exits with zero even if it fails to build the C# part) or a package misses ONNX Runtime.

## Releasing

1. Set the version in `project.godot` (`config/version`) and in the macOS preset of `export_presets.cfg` (`application/short_version` and `application/version`); `dev/package.py` fails if they differ.
2. Try out the packaging and the notarization: start the workflow `.github/workflows/publish.yaml` by hand on the Actions tab, without a tag (GitHub offers this only once the workflow is on `main`).
3. Publish a GitHub release with the tag `v<version>` (e.g., `v1.0.0`).
   The workflow packages the game and attaches the zips to the release; it fails if the tag does not match the version.
   Then it signs the macOS app with the Developer ID of Dinamika Games, notarizes it with Apple, staples the ticket and replaces the macOS zip of the release, with the shared workflow `notarize-macos.yml` of [dinamika-games/.github](https://github.com/dinamika-games/.github) (the certificate and the API key are secrets of the organization).

## Coding rules

* **Classes, not positional arrays**; no dictionaries as records.
* **Game time** for the game logic and the UI, never the wall clock.
* **The vision and the rules are Godot-free** and unit-tested; one bridge node (`Vision`) connects them to the game.
* **Static types everywhere** in GDScript (`project.godot` treats an untyped declaration as an error); `Nullable`, the analyzers and warnings as errors in C#.
* Doc comments state the units: pixels, normalized, body units, seconds, degrees.
* `NOTE (mristin):` comments say why, where the reason is not obvious.
* Every text a player sees goes through `tr()`, as a whole sentence with named placeholders.
