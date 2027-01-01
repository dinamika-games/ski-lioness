#!/bin/bash
# Make the GIF of the README from a recording of record_game.sh: cut out the bits given in seconds and join them.
#
#     dev/recording/make_gif.sh ~/Videos/ski-lioness.mkv docs/gameplay.gif "31 40" "62 70.5"
#
# We aim at 6-7 MB. Tune the size with the environment variables WIDTH (640 pixels), FPS (8 frames a second),
# COLORS (128) and SPEED (1; 2 plays twice as fast).
#
# BLUR=<width>:<height>:<x>:<y> blurs a box of the recording (1280 x 720), e.g., to hide the face in the camera
# picture. The box does not follow the head, so make it cover everywhere the head goes, and check every frame.
set -euo pipefail
if [ $# -lt 3 ]; then
  sed -n '2,10p' "$0" >&2
  exit 1
fi
in=$1
out=$2
shift 2
filters=""
inputs=""
n=0
for bit in "$@"; do
  read -r from to <<<"$bit"
  filters+="[0:v]trim=$from:$to,setpts=(PTS-STARTPTS)/${SPEED:-1}[s$n];"
  inputs+="[s$n]"
  n=$((n + 1))
done
filters+="${inputs}concat=n=$n:v=1:a=0[cut];"
if [ -n "${BLUR:-}" ]; then
  IFS=: read -r _ _ x y <<<"$BLUR"
  filters+="[cut]split[page][box];[box]crop=$BLUR,boxblur=10:3[face];[page][face]overlay=$x:$y[cut2];"
else
  filters+="[cut]null[cut2];"
fi
filters+="[cut2]fps=${FPS:-8},scale=${WIDTH:-640}:-2:flags=lanczos,split[gif][stats];"
filters+="[stats]palettegen=max_colors=${COLORS:-128}:stats_mode=diff[palette];"
filters+="[gif][palette]paletteuse=dither=none:diff_mode=rectangle"
ffmpeg -v error -y -i "$in" -filter_complex "$filters" "$out"
ls -lh "$out"
