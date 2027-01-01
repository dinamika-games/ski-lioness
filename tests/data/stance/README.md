# Stance test data

Short pieces of one run of `dev/stance/record_stance.gd` on 2026-12-05,
gzipped and kept in Git LFS, with one adult player in front of a laptop camera (640×480, not mirrored). They hold
only numbers (the key points and the signals of the meter at the time), no
pictures. The first line of each file is the `start` record of the run, with
`t`, `label` and `note` set to the piece. Each piece starts cold: the meter
sees the player for the first time.

The steer is positive to the player's right, which is the smaller frame x.

| File | What happens | What the meter should read |
|---|---|---|
| `close_start.jsonl.gz` | The player stands too close (unit about 250 px, the shoulders near the top), leaves, comes back and steps back to about 125 px. | NoHeadroom while close, then Ready. |
| `lunge_left_then_right.jsonl.gz` | Lunge to the player's left (x to about 415), then to the right (x to about 262), then back to the middle. | Steer −1, then +1, then 0. |
| `stand_still.jsonl.gz` | Standing still in the middle. | Steer 0, no tuck. |
| `tuck.jsonl.gz` | A short squat (the hips drop about 0.5 units) and up again. | Tuck up to 1, then 0; steer 0. |
| `lunge_left_then_right_long.jsonl.gz` | A long lunge to the left (2 s), then to the right, then slowly back. | Steer −1, then +1, easing to 0. |
| `slalom_then_walk_out.jsonl.gz` | Small sways, then the player walks out of the picture to their right. | Steer within ±0.5 in the sways, then +1, then Absent. |

Replayed cold with the meter of 2026-12-05, `close_start` and
`lunge_left_then_right_long` each count one jump that did not happen: they are
known faults, not expectations.
