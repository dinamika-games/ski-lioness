#!/bin/bash
# Play the game and record the screen until you quit it, e.g., for the GIF of the README (GNOME on Wayland):
#
#     dev/recording/record_game.sh ~/Videos/ski-lioness.mkv [<arguments of the game>, e.g., --fresh]
#
# The whole screen is recorded, with the camera picture of the game, without sound, for at most 15 minutes.
#
# GNOME's recording gets no frames of a game in exclusive full screen, so an override.cfg in the repository (ignored by
# Git, removed at the end) keeps the game in the plain full screen while we record.
set -euo pipefail
if [ $# -lt 1 ]; then
  sed -n '2,5p' "$0" >&2
  exit 1
fi
out=$(realpath -m "$1")
shift
cd "$(dirname "$0")/../.."
if [ -e "$out" ]; then
  echo "$out exists already; choose another name." >&2
  exit 1
fi
if [ -e override.cfg ]; then
  echo "There is an override.cfg already; move it away first." >&2
  exit 1
fi

recorder=""
cleanup() {
  rm -f override.cfg
  if [ -n "$recorder" ]; then
    kill -TERM "$recorder" 2>/dev/null || true
    wait "$recorder" || true
  fi
}
trap cleanup EXIT

printf '[display]\n\nwindow/size/mode=3\nwindow/size/always_on_top=true\n' > override.cfg
/usr/bin/python3 dev/recording/record_screen.py "$out" 900 &
recorder=$!
"${GODOT:?Set GODOT to the Godot executable.}" --display-driver x11 --path . ${SCENE:+"$SCENE"} -- "$@"
