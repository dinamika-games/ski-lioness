# Ski Lioness: Design

*Status: agreed in broad lines (2026-12-05); nothing built yet.
We prototype the stance meter first (section 5), then the first level at Hoch-Ybrig (section 7), before anything else.
Every number marked "(tune)" is a first guess, to be replaced by a number from a play test, with its date.*

**Ski Lioness (German: Ski-Löwin) is a downhill skiing game for children of about six to twelve (and everybody who likes the same things), played by standing in front of a webcam in a skier's stance: a lateral lunge to the left or right steers, going down with the hips into a tuck goes faster, standing up skis at a normal pace, and a real jump jumps.
Every run is a set of squats, lateral lunges and hops, so you train your legs while you ski.**

You are Leonie, a young lioness from Zurich, who learns to ski at Hoch-Ybrig and then flies around the world with her aunt Lina, a pilot, to ski the mountains of every continent: the Alps, the Balkans, Mount Parnassus, the cedars of Lebanon, the High Atlas, the Maluti Mountains, the desert, the Tian Shan, the Great Wall, Hokkaido, the Snowy Mountains, the Southern Alps, the Andes and the Rockies.
You choose where to fly.
Every mountain has five levels: you ski through the forest, around the trees and the rocks, past the animals of that mountain, over the jumps, find what the animals of the mountain lost (the chamois' mittens, the squirrel's pine cones, the stars that fell into the Andes), pick up boosters on the way, and ski through the fog.
After the fifth level you get the stamp of the mountain in your passport, and you choose what Leonie trains next: her speed, her turns or her jumps.
Then the little plane takes you on, wherever you like.

Nobody gets hurt.
A crash is a tumble into soft snow, a puff of white, and a laugh.

It is a much better version of [Ski Leu](https://github.com/mristin/ski-leu-desktop) (Python, pygame, MoveNet), rebuilt the way we build Dinamika games (see `../distilled-experience/README.md`, "the guideline" below).
The flights between the mountains work as in [Splash 'n' Splat](../splash-n-splat) (`scenes/travel_map/`).

---

# Game design

## 1. Pillars

1. **The stance is the controller.**
   Feet wide apart, as on skis.
   A lateral lunge to the left turns left, to the right turns right; standing in the middle goes straight; the deeper the lunge, the sharper the turn.
   Hips down into a tuck: faster.
   Standing up: the normal pace.
   A jump: the skier jumps.
   No buttons, no gestures to learn, nothing to remember while skiing.
2. **See it coming.**
   The danger is a tree you did not see in time, never a tree you could not see.
   The slope ahead is always visible for at least 3 s of skiing (tune), the obstacles are big and outlined, the jumps are announced 2 s ahead (tune), and the animals show where they will walk before they walk.
3. **Speed is a choice.**
   The tuck makes the skier fast, but fast is harder to steer, and a jump from speed flies farther.
   Small children ski standing and still reach the bottom; older ones tuck where the slope is clear and stand up before the forest.
   The exercise is in the choice: every tuck is a squat.
4. **Crashing is funny, not failing.**
   No lives, no game over.
   A crash costs a couple of seconds and a star at most; a run always ends at the bottom.
5. **Around the world, where you like.**
   Every mountain looks, sounds and feels different: its trees, its animals, its snow, its landmark, a fun fact about it.
   The players choose the next mountain on the world map; the reward of skiing well is the stamp in the passport and the next flight.
6. **Your skier grows with you.**
   After every mountain, the players choose what Leonie trains: speed, turns or jumps (section 9).
   Each is one of the three moves of the body, so the choice is also what the player wants to be good at.
7. **Short levels, rest in the plane.**
   A level takes 1 to 3 minutes; the flight to the next mountain is the rest (guideline 20: rest is part of the design).
   A session is two or three levels; a mountain takes about two sessions.
8. **Stars, not statistics.**
   After a level we show the stars, the things found, the jumps and the hearts, never the number of squats or calories.
9. **Offline and private**, like our other games.
   The webcam images stay in memory and never leave the computer.

## 2. Setting and tone

* **The world tour**: 22 real ski areas on six continents (section 7), visited in the order the players choose, each drawn as a children's picture book of the place: its mountains, its trees, its animals, its landmark, its snow.
  The names of the places are used; no logos, no brands of lift companies, hotels or shops, no real people.
* **Winter around the world**: in the north the winter is in January, in the south in July; the game always finds snow, and the fun facts tell why.
* **"Dangerous mountain forest"** means trees close together, rocks under the snow, fallen logs, ditches, and animals crossing the run: dangerous for the speed, never for the skier.
  There are no avalanches that bury, no cliffs to fall off, no wolves that hunt.
* **The animals** are friends: they cross the runs on their own errands, freeze when the skier comes close, and laugh when she tumbles.
  They are the animals that really live there in winter: the marmots sleep through the winter, and appear only on the spring runs; the bears sleep too.
* **The map** of the flights shows coastlines, lakes and mountain ranges, but no borders between countries (section 7.4).

## 3. Characters

* **Leonie**, the young lioness (the player; the second player is her cousin **Leo**, a young lion).
  The lions come from Zurich, whose coat of arms the lions hold.
  Ski suit and helmet in colours the players choose (later; section 9).
  The skier on the screen copies the player's stance at once: she leans when the player lunges, crouches when the player tucks and hops when the player jumps, so the players see that the game sees them.
* **Mrs. Ibex**, the ski teacher at Hoch-Ybrig, who teaches Leonie the stance and the first turns, sends her on the tour, and flies along to every training (section 9).
* **Aunt Lina**, the pilot, who flies the little propeller plane, knows a story about every mountain, and waits with hot chocolate (or mint tea, or yak-butter tea, or yerba mate) at the bottom.
* **The local friends**: at every mountain one of its animals welcomes the skiers and gives the stars at the bottom (a guanaco in Las Leñas, a kea on the Remarkables, a snow leopard on Shymbulak).

## 4. Modes

The start screen asks how many ski (one, or two side by side; section 8) and what to play:

* **World tour** (the main mode): the players choose a mountain on the world map, fly there, and ski its five levels (section 7), with the story of every mountain, things to find, jumps, boosters and stars; after the fifth level they train (section 9) and choose the next mountain.
* **Free ride** (for the smaller children): a wide, gentle run on any mountain the players have been to, with few trees, small jumps, plenty of boosters and things to find, and nothing to lose.
  Gingerbread hearts lie in the snow; ski over them to pick them up.
  A heart is drawn from a smooth picture made once (`Drawings.heart_shape`), not as a polygon, which was jagged.
  The boosters (a bubble each), the gingerbread hearts, the stars, the flags of the speed drill (red and blue, row by row) and the edge poles are painted (2026-12-08; `scenes/run/view/pickups/<name>.png`, cut with `dev/pickups/make_pickups.py`); each stays drawn in code while it has no picture. Aunt Lina's plane on the world map (seen from above in flight, from the side while it waits; `scenes/world_map/plane_top.png`, `plane_side.png`) and the hut of the feast (`scenes/feast/hut.png`) are painted too, cut with the same script (`--out`). So are (2026-12-10) the mitten of the hand cursor, open and pressing a card (`scenes/ui/hand_mitten.png`, `hand_mitten_press.png`), the stamp of a mountain with room for its name (`scenes/ui/stamp.png`; the training, the cards of the world map and the passport), Mrs. Ibex beside the stamp at the training (`scenes/training/mrs_ibex.png`) and the medals of the drills (`scenes/training/medal_<ability>.png`).
  At the bottom, they ski down again, as long as they like.
  The training of the skier counts here too, but nothing is trained or won.

## 5. Controls: the stance

### 5.1 What the camera sees

**The camera sees the player from the head to the knees; never the feet.**
The laptop stands at hip height (a chair or a low table), about 2–2.5 m away (tune), with room above the shoulders for a jump (at least 0.6 shoulder widths; tune). The head may be cut off: a laptop camera often cannot show the head and the knees at once, and the controls need only the shoulders and the hips; the knees are often missed, too, and are not needed (5.3).
Everything below is measured from the shoulders and the hips (and the head, when seen, for where the player is; the knees only for the hint "FEET WIDER").

### 5.2 What the player does

* **Stand** facing the camera, **feet wide apart**, as wide as feels good, knees soft.
  The how-to screen (and the start of every run) shows a silhouette in this stance, and the game waits until the player stands in it.
  The stance is the player's own: the game measures it at the start gate (5.4).
* **Steer**: a **lateral lunge**: the feet stay where they are, the hips (and the whole body) shift sideways over one foot, the knee of that leg bends, the other leg stays long and straight.
  As small or as big as the player likes; the further the hips go over the foot, the sharper the turn.
  The camera picture is mirrored, so a lunge to the right turns the skier to the right of the screen.
* **Tuck**: go down with the hips, both knees bending, as into a squat; the hands may go forward like a ski racer's.
  The lower, the faster, up to a depth where the thighs are about halfway to horizontal (tune); **deeper gives nothing more**, so that nobody is rewarded for deep squats on bad knees.
* **Stand up**: the normal speed.
  Standing up is never slower than normal, so a tired child can ski a whole run standing.
* **Jump**: a small hop with both feet, landing on soft knees.
  The skier jumps over a log (section 6.4); a kicker launches her by itself; on the flat she makes a little hop for fun.
* Tuck and steer combine: a skier can tuck and lunge at once, and turns a little less sharply while doing so (section 6).

### 5.3 The signals the game reads: the belly as a joystick

Three, and they do not compete (guideline 20: each level reads a few signals that do not compete).
**The belly is a joystick** (about the navel: 0.6 of the way from the middle of the shoulders down to the middle of the hips; tune), as the middle of the shoulders is in Baugenossen: to the side steers, down tucks, quickly up above standing jumps.
No model has a navel point; without the hips, the belly is placed from the shoulders by the torso as last seen (straight down 1.4 shoulder widths at first).
The camera panel shows it as a yellow dot, with two dashed lines up and down where the full steer is to each side, and two dashed lines across: the standing height (above it, a jump) and the full tuck. The lines show all the time, even before the player is seen, and all four stand still (2026-12-08): the steer and the tuck below are measured in a fixed unit of 0.18 of the picture height (the shoulder width of a child at the right distance; tune) rather than the player's own shoulder width, which moved the lines whenever the player came closer or stepped back. The jump stays in the player's own shoulder widths.
No skeleton: it only clutters.

| Signal | Range | Measured as | Dead zone | Notes |
|---|---|---|---|---|
| **Steer** | -1 (left) .. +1 (right) | How far the belly is beside the neutral, where the player stands lately (below), plus the lean of the spine: 15° from the player's upright adds half of the full steer (tune) | 0.12 of the full steer (tune) | Full steer at 0.5 shoulder widths (tune). Beyond the dead zone, the steer grows with the power 1.4 (tune): the sway of a player standing (about 0.2 shoulder widths, from the first trace of 2026-12-05) steers a little, a lunge fully, and every step in between a step more. *Why:* a dead zone of 0.25 with the square (2026-12-05: the sway steered the skier left and right) made a little steer impossible: half way to the line steered 3 %, then the skier went straight into a sharp turn (2026-12-08). The dead zone of the abilities on top is now 0.04, smaller with each step of Turns. The game follows the steer and the tuck of the camera with a time constant of 0.2 s (tune), so that the skier glides instead of twitching with every pose. |
| **Tuck** | 0 (standing) .. 1 (full tuck) | How far the belly is below the standing height (below) | 0.15 shoulder widths (tune) | Full tuck at 0.5 shoulder widths (tune). |
| **Jump** | an event | The shoulders (and the hips, when seen) rise by at least 0.25 shoulder widths over their lowest point of the last 0.5 s (tune), the belly above the standing height by at least 0.1 (tune) | | Standing up out of a tuck stops at the standing height: no jump. It counts at once, not on landing. |

* **Why the hips, and why not the knees.**
  The first pose logs (2026-12-05) showed the player steering by moving the whole body to the side, the knees with the hips, and going down wide: the hips between the knees barely moved, so the first measure (the hips against the middle of the knees) did not steer, and the thighs, which got shorter, read as a tuck for the rest of the run.
  The camera also misses the knees often; the hips it sees whenever it sees the player.
  The hips cannot go to the side nor down without the legs working, while the shoulders could just lean.
* **Why the belly, and not the hips alone** (2026-12-05): the hips are guessed under the clothes and jittered, and a table or the bottom of the picture hides them; the dot jumped.
  The shoulders are the steadiest key points and are seen most often; the share of the hips keeps the steer in the body, as a lean of the shoulders alone moves the belly only part of the way.
* **The lines stand still** (2026-12-08): the neutral of the steer is the middle of the player's part of the picture (the middle of the picture with one player, of each half with two), and the standing height lies at 0.53 of the picture's height, just below the belly of a child who stands with the upper body in view (tune). The child moves the dot around a fixed cross, as a joystick. *Why:* the lines which followed the player (below) drifted, and the children did not understand where to stand or what moved the skier. The learning below stays in `SkiStanceMeter` behind `FixedLines` for the experiment.
* **The neutral of the steer** (when it is learnt) is the middle of the feet: the middle of the ankles when both are seen (the recording of 2026-12-06 saw them, at a score of 0.96, steady within 5 px through every lunge), else from the knees (in the first log, 80 % of the time): the legs point to the feet. A straight leg runs on from the hip through the knee as far again (the shin is about as long as the thigh), and the thigh of the bent leg in a lunge stands over its foot, so the same rule puts that foot below the knee: each foot is 2 knee − hip, and their middle is 2 (the middle of the knees) − (the middle of the hips).
  Without the knees, where the player stands is the belly.
  **The neutral follows where the player stands only while they do not steer** (0.5 s with the knees, 2 s without; tune), **or once they stood still aside for 2.5 s** (the belly slower than 0.3 shoulder widths a second; then within 1 s; tune): that was a step aside, as a turn is shorter. A lunge with a bent knee (the belly 0.2 shoulder widths beside the feet; tune) never moves it.
  **Nor does a diagonal spine** (2026-12-06): while the spine (from the middle of the hips up to the middle of the shoulders) leans 6° or more from the player's upright (tune), that is a turn, and the neutral holds however long the turn lasts. The upright is learnt as the neutral is (the camera may hang askew: the recordings stood at about −3°); in the lunges of the recordings the spine leant 10° to 16°. *Why:* without the knees, a turn held longer than 2.5 s passed for a step aside, the neutral crept after the belly, the steer faded, and standing up again steered fully the other way (replayed with `dev/stance/replay`).
  *Why:* a neutral which followed all the time crept after every steer (players shift the whole body, the knees with the hips, so even the feet seem to move), and standing up straight again turned the skier the other way (2026-12-05). A simulation of a lunge, a shift of the whole body and a step aside, with and without the knees, gives the full steer while held and none after the return.
* **The standing height** follows the belly upwards within about 1.5 s (the player stood up straighter; not during a jump) and downwards over 8 s, only while the belly is less than half of the full tuck below it (a child standing with soft knees; tune), so that a held tuck stays a tuck.
  The usual rule of the guideline, "a position held longer than the slowest move is not a move", does not hold for the tuck: a tuck may be held for a whole open stretch on purpose.
* **Stepping closer or back** changes the picture: when the shoulder width changes by more than 15 % (tune), the standing height is learnt anew at once, and no jump counts while it changes (the first pose logs counted a jump when the player walked towards the camera).
* **Body units**: the distances are in shoulder widths, so the control works the same near and far from the camera, for a child and for a parent.
* **Smoothing**: the 1€ filter on the key points (guideline 7), with speeds in body units.
  The skier's lean, crouch and hop follow the filtered signals, so the player sees the steer, the tuck and the jump exactly as the game reads them.
* **When the shoulders are lost** (a short blink of a shoulder, a hip or a knee is held for 0.3 s): the skier goes straight on at the normal speed, the camera panel says "STEP BACK", and the game pauses after 2 s (5.5).

### 5.4 No calibration: the start gate

**There is no calibration.** Children do not stand still for one (the first pose logs: the player lunged and swayed at once, and a calibration that waited for 1 s of standing still never came; Baugenossen dropped its calibration for the same reason).
The neutral of the steer and the standing height stand still in the picture (5.3; 2026-12-08: learnt on the fly from the first pose on, they drifted, and the children did not understand them).
A short loss of the tracking keeps what was learnt; only nobody seen for 2 s starts anew (another player may step in).
A player who starts in a tuck reads no tuck until they stand up once.

The skier stands in the start gate.
The camera panel shows the player and one command word, in big letters, only as a hint of where to stand (the stance is read anyway):

* "STEP IN FRONT" (nobody seen), "STEP BACK" (the hips are not seen, the shoulders have less than 0.6 shoulder widths of room above them for a jump, or the shoulders to the hips take more than 0.45 of the picture height; tune), "COME CLOSER" (shoulders to hips smaller than 0.15 of the picture height; tune), "FEET WIDER" (only when the knees are seen, closer than one shoulder width; tune), "READY".
* **During the run**, too, a player who stands too far, too close or out of the picture for 1 s (tune) is told "COME CLOSER" or "STEP BACK" on the camera panel (2026-12-08), as the pose estimation reads the size of the body in the picture.
* At "READY", Mrs. Ibex (or the local friend) counts "3, 2, 1", and the gate opens; the player may move all the while.
  *Why the player's own stance and not a fixed one:* children and adults stand differently wide; one fixed number would make the steering twitchy for some and stiff for others.
  We decide the exact rule in the stance experiment, with real players (order of work, step 2).
* There is no practice of the moves at the start gate (2026-12-08: "Lunge left", "Lunge right", "Tuck", "Jump" felt like a calibration, which the game no longer has; the fixed lines on the camera panel show the moves instead).

### 5.5 Pause

* The game **pauses** when the player leaves the picture for 2 s, or the shoulders are lost for 2 s, and skis on by itself, from where it stopped, as soon as the player is seen again for 0.5 s (tune): no button to press. The pause menu shows meanwhile, for a player who wants to stop.
* Both hands above the head for 1 s (tune) opens the pause menu (go on, back to the mountain, quit), chosen with the hand cursor.
  A jump does not open it: it is over before the second.
  The hands are otherwise free during a run and never read.

### 5.6 The screens: hand cursor and dwell

All the screens (the language, the start, the world map, the mountain, the pause, the stars) are run with the hands, as in our other games (guideline 8, 9): every hand the detector finds moves its own cursor (a small ski glove), wherever it is (no hand counts as resting), found by YOLOX Body-Head-Hand, never by the wrists; a dark camera picture is brightened for the detector (at most 4 times), and a glove stays 0.8 s after its hand was lost; the buttons are sticky; holding a cursor on a button for 2 s lets frost creep around the card and snow pile up in it (`scenes/ui/dwell_frost.gdshader`, as the caution tape and the bricks of Baugenossen), and presses it (the ring around the glove was dropped, 2026-12-06: the frost shows the same, on the card).
At most four to six big buttons per screen, with pictures.
The cards are sheets of warm paper with rounded corners, a soft shadow and a pillow of snow on the top edge over the band of their colour; under a hand a card lifts, its rim glows gold and a gleam sweeps across it (`scenes/ui/card_face.gdshader`, 2026-12-10).
The players see themselves dimly, mirrored, behind the screens.

### 5.7 Keyboard and mouse

Always work too (guideline 1): left/right or A/D steer (held: full steer), down or S tucks, space jumps, Esc pauses; the mouse clicks the buttons.
`--no-camera` starts the game with these alone.

## 6. Skiing

### 6.1 The view: 2.5D, behind the skier

**2.5D, as in the pseudo-3D racers of the arcades and the home computers** (OutRun, Lotus): the camera rides behind the skier and a little above her, and looks down the run to the horizon.
The run is a band of snow that winds away into the distance, with its curves to the left and the right and its steeper and flatter parts; the trees, the rocks, the flags, the kickers and the animals are flat pictures standing on the snow, small in the distance and growing as they come closer.
Leonie is seen from behind, in the lower third of the screen, a little smaller than the width of a stretch's free path, so the run ahead fills the rest; the mountain of the level (its landmark, its peaks, its sky) stands at the horizon and slides sideways in the curves.

* **The look-ahead**: at least 3 s of skiing in view at top speed (tune), and every obstacle in view at least 2 s before the skier reaches it.
  The far snow fades a little into the haze, never into a fog that hides what matters (see "Why" below).
* **No blind crests**: a run may get flatter and steeper, but nothing stands just behind a crest, where it would pop up too late (the levels are checked for it; see the technical design).
* **Speed** shows as the stripes of the snow (the groomer's lines) rushing towards the camera, the trees rushing by, the spray of the snow, the wind lines in a tuck, and the camera dropping a little lower and the view widening at top speed.
* **Steering** shows as Leonie leaning and her skis turning, and the run sliding sideways under her; in a curve the horizon and the mountain slide the other way.
* **The horizon** (2026-12-06) is the real mountains of the place, painted over from a free photo (CC0, CC BY or CC BY-SA; `dev/backdrops/paint_backdrops.py`): broad strokes (a Kuwahara filter), the light pulled towards the cool snow of the game, a wide low strip (about 5:1) cut out of the photo with a third of sky above the peaks and nobody and nothing in front, joined with its mirror image so it slides without a seam. One strip spans the screen between the top and the horizon (about a third of the screen), its top fades into the sky of the game, the sun shines in front of it, and the drawn near hills and their trees stand before it. The mountain screen names the photographer under it, and `CREDITS.md` lists the sources and the licences. A mountain without a photo (the indoor slope of Dubai) keeps the drawn peaks. The near hills in front of the panorama are rolling snowy hills in two layers (hazy blue behind, snow in front, lit on the side of the sun, shaded blue on the other, a soft line on their crests), painted once per mountain into a picture which repeats without a seam (`Backdrop._hills_picture`, about 60 ms), so their edges are smooth (2026-12-10: drawn as a polygon, they were a jagged white zig-zag).
  *Why painted, not the photo:* a photo next to the painted trees and the toon skier looked pasted in; flat colours with outlines turned the skies into contour maps, so the strokes keep the soft gradients.
* **The fog** of a patch (the level in the fog, 7.2) is the air between the camera and each band of the slope: 1 − exp(−the fog on the way / 22 m), at most 96 %, so that a log or a tree still shows as a shadow; the far mountains and the sun fade behind a patch ahead, and inside one the air shader lays a veil with drifting wisps over everything near and drops the glare of the sun.
  The pictures (trees, rocks, logs, animals, the things of the story) wash out into it. The drawings (`Drawings`, `Trees`, `Items`) draw every picture through `Drawings.picture`, which draws it as it is, unless the canvas draws pictures its own way (`draw_picture`): RoadView draws them as polygons with their UV 4 down, which tells its slope shader that they are pictures, with the fog in the red of their corners. So the drawings know nothing of the shader, and the corner of the run and the feast draw the same pictures plainly. *Why:* a tint only multiplies a picture after the shader, so it could darken it but never whiten it (2026-12-08).
* **In the air** Leonie rises on the screen and her shadow stays on the snow, so the height of a jump is clear.
  **The jumps have air in them** (2026-12-08: they felt binary, up and down): near the top of the arc, while she rises or falls slower than 2.5 m/s, the gravity eases to 45 % of itself, the hang time of the arcade ski and snowboard games, while the take-off and the landing stay snappy. She pulls her knees up gradually as she rises, the ski tips follow the arc (up as she rises, down as she falls), and she lands into her knees, deeper after a higher jump. A hop on the flat rises about 0.4 m for about 0.65 s (it was 0.12 m for 0.28 s: too short to see).
* **Shadows** of everything on the snow (the skier, the buddies, the animals, the trees, the rocks, the hearts) are one soft blue shadow, darker where the thing touches the snow, made once as a picture and drawn stretched (`Drawings.shadow`); painting it in the slope shader for every shadow cost about two frames a second (2026-12-06).
* **The snow** (2026-12-06) is painted by a shader (`scenes/run/view/slope.gdshader`) from the world position of every pixel: skied snow on the piste, bumpy here and scraped to ice there, crossed by old tracks that come and go; drifts and wind ridges in the deep snow, in blue shade; a berm and a clear blue line at the edge of the run (the players must always see it); glitter near the skier; lit by the sun of the backdrop. Nothing regular: a corduroy of the groomer looked like a pattern, not like snow.
  The noise comes from tiling textures made once at the start: computing it per pixel took the game from 30 to 13 frames a second on Intel HD graphics; with the textures it costs about 3.
* **The air** (`sky_fx.gdshader`): falling snow, thick on powder mountains and none indoors, rushing past faster at speed and drifting with the curves; the glare of the sun; a soft vignette.
* **The skier is a 3D model** (2026-12-06; `scenes/run/view/models/leonie_ski.glb`, `skier_model.gd`): the model came as loose rigid parts without a skeleton, so the code groups them into limbs (feet with skis, shins, thighs, pelvis with the tail, chest, head, arms), merges each limb into one mesh, and poses the limbs from the steer, the tuck, the height and the tumble; it is rendered live into a small transparent picture with a toon look and a dark outline, and drawn where the skier stands. Leo is the same model in his colours. The start screen and the story at the start gate show Leonie painted instead (`scenes/ui/leonie_start.jpg`, 2026-12-08). The looks of the abilities (stripes, shining edges, springy boots) are not on the model yet. The ghost of the best run is the same model in a mint-green suit, a little see-through, heading and leaning where its trace goes (2026-12-10: drawn in 2D, a pale stranger beside the 3D skier, it looked eerie to the children).
* **The animals are painted** where a walk cycle exists (`scenes/run/view/animals/<id>.png`: 12 frames of 90 ms in a strip, facing right, mirrored when they walk left; frozen on the first frame when they stop); the others stay drawn in code.
* **The trees and the rocks are painted** (2026-12-06; `scenes/run/view/trees/<kind>_<n>.png` and `rock_<n>.png`, cut with `dev/trees/make_trees.py`): several pictures of each kind, picked by the place of the tree and mirrored every second round, so that the forest does not look uniform; with mipmaps, as they shrink far into the distance. A kind without pictures stays drawn in code. The painted trees drew faster than the drawn ones (about 38 against 25 frames a second on Hoch-Ybrig). A tree or a rock hits as wide as its picture is in its lowest metre and a half, where the skis and the boots meet it (a tree only 80% of it: the tips of the branches are soft), and that part of the picture stands centred on the spot of the tree; `dev/trees/measure_trees.py` measures every picture into `data/trees.json` (2026-12-08: the hit was 0.45 m to each side of the trunk for every tree, and she skied through the wide low branches of the spruces, the firs and the junipers, and past the off-centre trunks of the birches; and every mirrored tree stood a whole tree to the right of its hit, as a picture drawn a negative width wide is not mirrored in Godot, only moved). The fallen logs are painted too (`scenes/run/view/obstacles/log_<n>.png`, cut with `dev/obstacles/make_obstacles.py`); the kicker stays drawn in code, so that it keeps its shape in depth, and the slope shader paints the streams into the snow as a part of the ground: water flowing between overhanging banks, a rim of ice, snow-capped stones with foam, glints of the sun (a painted stream drawn on top looked flattened and was cut off by the nearer strips of the run).
* **The sun** is painted by the slope shader on its own square (its UV around -OFFSET): a white-hot disc with a warm rim, a corona of slowly turning rays and a soft halo; the other screens keep a plain disc.
* **A tumble** is posed on the model, in one of four falls (2026-12-08: thrown up upright she looked as if she jumped, and every fall was the same; after the wipeouts of the ski and snowboard games):
  * **Something low at her feet** (a log, a rock lower than 1 m, a small animal; tune) stops the skis while the body flies on: she is tossed up and thrown forward, head first. A rock or an animal catches one ski and turns her over that shoulder, as does a fast hit (tucked, some 12 m/s and more): she **rolls** as a judoka does a forward breakfall (mae mawari ukemi), in one flow, curling into it before she touches down: the leading arm reaches forward and down in a curve, the other tucks in, she rolls diagonally from that shoulder across her back to the other hip and comes up in a crouch on her feet. A log stops both skis at once: slower, she flies straight on with her arms ahead and her skis level, lands **on her tummy**, the tips dig in and her skis whip up behind her back; she slides and kicks. Caught off its middle, she twists over the shoulder on the free side.
  * **Snow dust** puffs up wherever her body meets the snow: where she lands, where she rolls over her hip, where she sits down or topples onto her side.
  * **Something tall** (a tree, a big rock, a tall animal) stops the body: head on, it jolts her **back onto her bottom** with the skis up; glancing, it spins her **onto her side**, away from it.
  * **Carving hard** (the skis more than 28° from the fall line; tune) into anything, she catches an edge and falls **onto her side**, to the outside of the turn.
  * **At a stream** the skis dig into the bank, and she lurches forward **onto her tummy**.
  * She **gets up** as a skier does: from the tummy, the legs down onto the snow, a push-up, then the feet under her; out of the roll, straight up from the crouch; from sitting, she leans forward over the skis and rises out of the crouch; from the side, through a deep crouch. She shakes the snow off her head on the way.
  * A little chance on top (by the place of the obstacle) varies the borders between the falls and how far she twists. A fall lasts 2 to 3 s, longer the faster she was (tune); `SkiRun._choose_fall` is the model. The poses are keys along the tumble (`SkierModel.ROLL_KEYS` and its siblings); `dev/bot/fall_poses.tscn` renders them into one picture, and `dev/bot/record_bot.tscn` records a run of a bot which skis into what it is told to.
  (The first model spun her around her middle like a wheel.)
* **The buddies are painted** too where a strip exists, every one as tall as the skier (1.5 m; a hare true to its size was a speck beside her) (`scenes/run/view/buddies/<id>.png`: seen from behind on red skis with the yellow scarf, swaying, steadied on the body so that the skis swing under it); a buddy carves S-turns to the left and the right beside the skier, leans into them and faces the way it turns (the picture is mirrored), and carves its own grooves and throws up powder like the skier (a little less); the birds fly along and leave nothing, except the pheasant, which skis.
* **The skis** (only once the run has started, not while she waits at the gate) carve two grooves behind the skier, deeper in a hard turn, and throw up soft puffs of powder with glittering crystals: a fan to the outside of a turn, a veil behind a fast tuck, a burst at every landing (`snow_trail.gd`).
* **Steady**: when the player stands still, Leonie does not move on the screen (`tests/godot/test_steady_skier.gd`). The camera rides exactly behind her: a camera which followed her with a delay let her drift to the side of the screen in a turn and slide back to the middle afterwards, which the player took for a turn the other way (2026-12-06).
  The curves are summed from the camera's exact place, and the things on the run are projected at their exact depth: the first view summed them from the next segment on, and Leonie jumped sideways four times a second (2026-12-05).

*Why 2.5D:* it feels like skiing down a mountain, the way a child sees a run from the skis, with the next trees coming at you; and it is cheap to draw (2D pictures scaled by the distance), so it runs on a school laptop beside the vision.
*Why not the top-down view of Ski Leu as it was:* the skier went up the screen with a fog around her (a clear circle of 130 px), which hid the trees until it was too late.

### 6.2 Speed and turning

* **The speed**: every stretch of a run has a slope; the skier's target speed is `slope speed × (1 + 1.4 × tuck)` (tune), and the speed eases towards it over about 0.8 s (faster when standing up than when tucking: braking is quicker than speeding up).
  The slope speed of a run is 10.5, 12 or 13.5 m/s on a slope of 1, by the snowflakes of the mountain (tune), and the top speed is capped at 2.4 times it.
  *Why these numbers* (2026-12-06): the game felt a bit slow, and a tuck did not speed up enough; it was 9, 10.5 and 12 m/s, a tuck +80 %, the cap 2.1 times. With +22 % and a cap of 2.5 times, the hardest runs reached 35 m/s, and even the test bot could not steer around the rocks; the turn rate now falls with the speed a little less, too (half at 28 m/s, it was 22).
* **Turning**: the steer turns the skier's heading towards up to ±60° from the fall line (tune), at a rate that falls with the speed (fast skiers turn wider); a turn bleeds a little speed (2 % per radian turned; carving; tune).
  Only half of the heading slows the way down the run (at 60°, she keeps cos 30° = 87 % of her speed down the run; tune), while she moves across the run with the whole heading: with the whole heading, a turn halved the speed down the run, and the player felt it as hard braking (2026-12-06). A strong turn on the run now keeps about 90 % of the speed down the run (it kept 66 %).
  In a full tuck the turn rate is about two thirds (tune).
  The skier never goes uphill and never stops on her own; at the side of the run, the snow gets deep and soft, slows her down, and pushes her gently back.
* **The curves of the run** (6.1) only bend the picture: they do not push the skier. A push outwards, as in a racing game, was tried and dropped (2026-12-05): the player could not see it coming, and the steering is the slalom between the things on the run. Without a steer, Leonie skis straight down the run.

### 6.3 Obstacles and crashes

* **Hits are forgiving**: every obstacle has a narrow hit area at its foot (the trunk, not the branches), across the run and along it; the skier's is her skis and boots.
  In the air, the skier passes over everything low (logs, small trees, rocks).
  A rock hits across the half of its painted width, and the rocks and trees beside the run hit too, when she leaves the run (2026-12-06: she skied through the rocks beside the run on the mountains without trees).
  Grazing a branch shakes snow off it, nothing more.
  *Why:* the pixel-perfect masks of Ski Leu counted a touch of a twig as a crash, which felt unfair.
* **A crash**: the skier tumbles, a puff of snow, the animal or the snowman says "oops"; she is thrown just past the obstacle and slides on down the snow, slowing to a stop (never into another tree); 2 s later (tune) she stands up there, at a low speed, with the way ahead clear (2026-12-08: she stopped dead at the obstacle).
  No obstacle can be hit twice in a row.
* **Never stuck**: after three crashes in 20 s (tune), the run gets wider gaps for the next stretch, without saying so.
* **The animals**: each crossing animal shows its path a moment before it walks (it looks across, its footprints appear in the snow), walks slowly across, and stops and freezes when the skier comes within about 1.5 s (tune), so a skier who steers around it always gets by.
* **Wild animals cross the run** on every level, about every 150 m (tune), never at a jump; sometimes a mother with one or two young behind her.
  Bumping into one is a crash, as into a tree: the skier tumbles, the animal leaps aside, and the skier says "Sorry, little one!" (2026-12-08: a bump which only slowed her looked as if she skied through the animal). A log or a rock tosses her up, some 1.4 m from where she hit it, so that she flies over it and lands beyond (2026-12-08: a small toss, put past the log, looked as if she went through it).
* **Animals ski with you**: the local friend of the mountain comes from behind first and skis beside the skier on little red skis with a yellow scarf, for about 16 s (tune), hopping over the jumps with her; then it waves and speeds off ahead, and after a pause of 8 s the next animal of the mountain comes along (birds fly along instead).
  They are only company: they hit nothing, nothing hits them, and they never block the way. None in the drills.

### 6.4 Jumps

* **Kickers** (ramps of snow) and **logs** (a fallen tree, a ditch, a little stream) lie across the run, marked by two blue poles and a jump sign, in view at least 2 s before the skier reaches them (tune). A kicker is a ramp of groomed snow lying on the run (2026-12-08; `SkiRun.ramp_at`): 4.5 m long up to its lip, rising in a concave curve to 0.8 m, wider at its foot, its shoulders rounding off into the snow, with the corduroy of the groomer and a blue line of dye below the lip; the slope shader paints it, strip by strip with the run, and its edges fade into the snow. The skier rides up it and takes off from the lip, so the flight starts 0.8 m up. (An upright face drawn on the snow looked flat.)
* **Kickers launch by themselves** (2026-12-06): the skier flies off every kicker she rides over, without a jump of the player; only the logs (the obstacles) need a jump. A jump of the player just before a kicker does nothing, so that a hop does not carry her over its lip.
* **Jump in time**: a jump of the player counts for a log if it is seen at most 1.2 s before the skier reaches it (tune); the skier then takes off 0.45 s before the log (tune), so that she flies over it near the top of her arc, some 1.4 m high (2026-12-08: she took off at the log, rose only 0.5 m, lower than the painted log, and crossed it on the snow). A jump seen after she reaches the log comes too late: she trips over it at once, tossed up a little into her tumble, never through the log (2026-12-08: a jump up to 0.3 s late still counted, so she skied through the log before she fell, and was put back at it).
  *Why the wide window:* from the sight of the log to a recognized jump takes the player and the vision about a second (guideline 20: judge "as seen minus the latency"); the game learns the latency of each player and shifts the window (clamped to 0–0.6 s).
* **Off a kicker**, the flight is longer the faster the skier came (the tuck before pays off); the skier floats over a gap (a stream, a row of small trees, a sleeping badger's snow cave) and lands; in the air she does not steer.
  Behind a kicker, things of the story float in the air: only a jump reaches them.
* **The stream** behind a kicker runs across the whole run, as the slope shader paints it: who reaches it on the snow (around the kicker) falls in, lands on the far bank and slides on; the friend says "Splash! Take the kicker!" (2026-12-08: she skied over it as if it were snow). A kicker flies her over it at any speed (from a crawl she lands 9.7 m past the kicker, the water ending at about 9.3 m).
* **Without a jump** at a log she falls over it, as into a rock, and slides on in the snow; the friend says "Jump over the logs!" (2026-12-08: a stumble, which only slowed her, looked as if she skied through the log).
* **On the flat**, a jump is a little hop, with a puff of snow: fun, and it shows the player that jumps are seen.
* **Not too many**: at most one marked jump every 5 s (tune), few on the green runs.
* **Quiet mode** (not on the start screen: the game is always with jumps; for now only the start option `--quiet`, later perhaps in the settings): no jumps are needed, every log jumps by itself as the kickers always do; for players who should not jump, and for flats with neighbours below.

### 6.5 The story of every mountain, and the things to pick up

**We are not making a sports simulation: no gates, no slalom poles, no race against the clock.**
Every mountain has a little story, told by its local friend: something the animals lost, scattered down the slopes, and Leonie finds it on the way down.

* **The things of the story**: the little chamois lost their mittens at Hoch-Ybrig, a storm blew the cowbells down at Davos, the squirrel cannot find her pine cones on Kopaonik, the donkey's oranges rolled down at Oukaïmeden, the cheeky keas dropped the skiers' gloves on the Remarkables, stars fell over the Laguna del Inca at Portillo, the wind blew away the maple leaves of sugar of the mountain goat at Whistler (2026-12-08: stones to collect made no sense in Canada; the stone man, the inukshuk, stays the hidden souvenir); one story per mountain, in its data.
  * The friend asks at the start gate ("Can you find them?") and thanks the skiers at the bottom; after the fifth level the story ends ("Warm paws again! Thank you, Leonie!").
  * The things lie along the free path, swinging a little to its sides, so the skier steers to pick them up: what the gates did, but as a treasure hunt; never beside a tree.
  * Some float in the air behind the kickers: only a jump reaches them.
  * The mountain screen shows how much of the story is done ("Found: 45 of 280"); each level keeps the most found.
* **Gingerbread hearts**: rows of them on the open snow, mostly on the easy levels and in the free ride.
* **The hidden thing** of every mountain (a lost mitten at Hoch-Ybrig, a feather of a kea on the Remarkables), off the obvious line, in one of its levels.
* **Boosters**: section 6.6.
* A thing missed is only missed (no penalty, no stopping); it counts against the stars.
* **Sounds**: the hiss of the skis rising with the speed, the wind in a tuck, the whoosh of a jump, a happy chime for every thing found, the "poof" of a crash, the chime of a booster, the animals of the mountain, and a short local tune at the start gate.

### 6.6 Boosters

Boosters float above the snow in shimmering bubbles; the skier picks one up by skiing through it.
Each lasts about 12 s (tune), shown as a glowing ring in its colour on the snow around the skier (painted in `slope.gdshader`): its lit arc shrinks as it runs out, sparks run around it, and it blinks in its last two seconds (no text, no timer on the HUD); a second booster of the same kind starts it again, boosters of different kinds add up.

| Booster | Looks like | Does | Helps |
|---|---|---|---|
| **Wax** | A golden block of ski wax | The skis glide faster: +25 % speed (tune) | Speed |
| **Sharp edges** | A shining ski edge | Sharper turns, no speed lost in turns | Turns |
| **Spring boots** | Boots on springs | Higher and longer jumps; every jump on the flat becomes a real one | Jumps |
| **Lucky mitten** | A red mitten | The next crash is a bounce: the skier bumps off, says "phew!", and skis on | Everyone |
| **Magnet** | A horseshoe magnet with a heart | Pulls the hearts, the hidden things and the other boosters nearby to the skier | Everyone |

* **Earned by skiing, not by chance** (guideline 20): the boosters lie at fixed places of a level, the same every time, often on the harder line (behind a jump, between close trees, at the edge of the free path), so that taking a risk pays.
  Two to four per level (tune); many in the free ride.
* A booster that runs out is never a loss: the skier just skis as before.
* Some mountains give their boosters a local look (the wax is chocolate in Bariloche, the lucky mitten is a felt mitten in Karakol); they do the same.
* The boosters are for one level; they are never kept or bought.

## 7. The world tour

### 7.1 The mountains

The tour starts at Hoch-Ybrig, where Mrs. Ibex teaches the stance.
After that, **the players choose where to fly** on the world map: every mountain is open, grouped by region below, and marked by how hard it is (one to three snowflakes; tune), so that the smaller children pick the easy ones and the bigger ones the steep ones.
The tour is done when the passport holds a stamp from every continent (section 7.6); the players may go on and collect all 22.

| # | Mountain | Country | What you see | Animals | Trees and snow | A fun fact |
|---|---|---|---|---|---|---|
| **Europe** | **At home in Switzerland** | | | | | |
| 1 | **Hoch-Ybrig** (the practice) | Switzerland | The Sihlsee below, the two peaks of the Mythen | Chamois, mountain hares, black grouse | Spruce; soft snow | Leonie learns here; it is an hour from Zurich. |
| 2 | **Davos** | Switzerland | The lake of Davos, the little red train on its bridges | Alpine ibex, red deer | Larch and stone pine | The ibex is on the coat of arms of Graubünden. |
| 3 | **Zermatt** | Switzerland | The Matterhorn | Chamois, Valais Blacknose sheep (in the village), a Saint Bernard dog | Larch and stone pine; glacier snow | No cars drive in Zermatt. |
| **Europe** | **The Balkans and Greece** | | | | | |
| 4 | **Kopaonik** | Serbia | Pančić's Peak with the tomb of the botanist Josif Pančić | Roe deer, red squirrels | Spruce and beech | Kopaonik has more sunny days than most ski mountains of Europe. |
| 5 | **Jahorina** | Bosnia and Herzegovina | Sarajevo in the valley below | Bosnian mountain horses, chamois | Spruce and fir | The women's ski races of the Winter Olympics of 1984 were held here. |
| 6 | **Parnassos** | Greece | The Gulf of Corinth, Delphi below | Red foxes, hares, ravens | Greek fir | In the old Greek stories, the Muses lived on Mount Parnassus. |
| 22 | **Sljeme** | Croatia | Zagreb below, the TV tower on the top | Roe deer, red squirrels, red foxes | Beech and fir | The necktie comes from Croatia: the French word cravate comes from the Croats. |
| **Asia, Africa** | **Arabia and Africa** | | | | | |
| 7 | **The Cedars** | Lebanon | The grove of the old cedars, the sea far away | Red foxes, a shepherd's goats | Cedars of Lebanon | The cedar is on the flag of Lebanon; you can ski in the morning and swim in the sea in the afternoon. |
| 8 | **Oukaïmeden** | Morocco | Toubkal, the highest mountain of North Africa; a Berber village | Barbary sheep, donkeys that carry the skis | Juniper; thin, sunny snow | Old rock carvings of animals lie near the slopes. |
| 9 | **Afriski** | Lesotho | The Maluti Mountains; a shepherd in a Basotho blanket and hat | Basotho ponies, bearded vultures | No trees; a white run on brown grass | All of Lesotho lies higher than 1,400 m. |
| 10 | **The indoor slope of Dubai** (five short levels) | United Arab Emirates | A slope under a roof; the desert and the tall towers outside | Penguins (behind their glass) | Snow made indoors | Outside it can be over 40 °C. |
| **Asia** | **The Silk Road** | | | | | |
| 11 | **Shymbulak** | Kazakhstan | Almaty below, the ice rink of Medeu | Snow leopards (shy, far away), golden eagles | Tian Shan spruce | The snow leopard is on the coat of arms of Almaty. |
| 12 | **Karakol** | Kyrgyzstan | The lake Issyk-Kul, yurts, a hunter with a golden eagle | Siberian ibex, Kyrgyz horses | Tian Shan spruce | Issyk-Kul means "warm lake": it never freezes. |
| **Asia** | **The Far East** | | | | | |
| 13 | **Chongli** | China | The Great Wall on the hills | Ring-necked pheasants, roe deer | Birch and larch | Beijing held the Summer Olympics in 2008 and the Winter Olympics in 2022, the first city to hold both. |
| 14 | **Niseko** | Japan | Mount Yōtei, a hot spring steaming at the bottom | Ezo red foxes, Ezo sika deer, flying squirrels | Birch; deep powder | The cold wind from Siberia brings the snow over the sea. |
| **Oceania** | **Down Under** | | | | | |
| 15 | **Thredbo** | Australia | Mount Kosciuszko, the highest of mainland Australia | Wombats, kangaroos, crimson rosellas | Snow gums (white, twisted eucalyptus) | Here it is winter in July. |
| 16 | **The Remarkables** | New Zealand | Lake Wakatipu, the old steamship on the lake | Keas (the only parrots of the mountains, cheeky), sheep | No trees; rocks | Keas like to pull at ski bags and car wipers. |
| **South America** | **The Andes** | | | | | |
| 17 | **Portillo** | Chile | The lake Laguna del Inca, Aconcagua far away, the Christ of the Andes on the pass | Andean condors, mountain viscachas | No trees; steep | Aconcagua is the highest mountain outside Asia. |
| 18 | **Las Leñas** | Argentina | The wide valley of Las Leñas | Guanacos, Andean condors | No trees; big open snow fields | "Las leñas" means "the firewood". |
| 19 | **Cerro Catedral** | Argentina | The lake Nahuel Huapi, the town of Bariloche | Austral parakeets, huemul deer, a Saint Bernard in the town | Lenga beech forest | Swiss settlers helped to build Bariloche, famous for its chocolate. |
| **North America** | **North America, and home** | | | | | |
| 20 | **Jackson Hole** | USA | The Grand Teton, the arches of antlers in the town | Moose, elk, bison | Lodgepole pine and spruce | Thousands of elk spend the winter in the valley. |
| 21 | **Whistler** | Canada | The stone man (inukshuk) on the peak | Mountain goats, snowshoe hares (white in winter), ravens | Hemlock and fir; wet, deep snow | Whistler is named after the whistle of the marmots, who sleep in winter. |
| | **Home: Hoch-Ybrig** | Switzerland | The last level of the tour, in the spring snow | The marmots are awake again | | The end of the tour: a feast at the hut with friends from every mountain. |

* Each fact is checked against a good source before it goes into the game, and its source is noted in `data/mountains/<nn>_<id>.json`.
* Sljeme came last and has the number 22, so that the levels of the others (seeded by the number) stay as they were; on the map it lies in the Balkans after Parnassos.
* Lebanon, Morocco and the United Arab Emirates count as Asia and Africa as on a globe: the Cedars and Dubai for Asia, Oukaïmeden and Afriski for Africa.
* **More mountains later**, each one entry in the data, a backdrop, its trees and its animals: e.g., Gudauri (Georgia), Erciyes (Turkey), Yongpyong (South Korea), Tiffindell (South Africa), Valle Nevado (Chile), Mzaar (Lebanon), Chamonix (France).
* The pictures of a mountain are made like all the others (guideline 14); a mountain without its own pictures yet shows the common trees and animals and its landmark only, so the tour is playable while the art grows.

### 7.2 Five levels per mountain

Every mountain has five levels, one after the other; a level opens when the skier reached the bottom of the one before (with any number of stars).
The levels get harder within a mountain, and the harder mountains are harder from the first level on.

Every level has jumps: jumping is the most fun, so no level goes without kickers.

| Level | Name | What it is about | Colour |
|---|---|---|---|
| 1 | **Warm-up** | A wide, easy run with hearts, many things of the story and the first jumps: learn the snow of this mountain | Green or blue |
| 2 | **Through the forest** | The things of the story between the trees, jumps in the clearings; the animals cross | Blue or red |
| 3 | **Jumps** | Kickers and logs, one after the other; boosters behind the jumps | Red |
| 4 | **In the fog** | Three patches of fog lie on the run (each 100 to 140 m, at about 15 %, 45 % and 75 % of it). A patch ahead comes as a white wall, the trees and the mountains fading into it; inside, she sees only some 20 to 30 m ahead, the run fading into white, wisps of fog drifting past; then she skis out into the clear again. The friend says "Into the fog! Look closely!" and "Out of the fog!". (2026-12-08: it was a snow cloud rolling down behind the skier, which looked like an avalanche.) | Red |
| 5 | **The summit run** | From the very top, past the landmark, all of it together: forest, the things of the story, jumps, animals; the longest level of the mountain | Red or black |

* The first level of every mountain is one a child who skis standing can finish; the fifth takes the training of a few mountains to get three stars on the hard mountains (section 9).
* Every level can be skied again for more stars.

### 7.3 Stars

Each level gives 1 to 3 stars: one for reaching the bottom (always), one for its goal (most of the things of the story, at least three quarters, tune), one for few crashes (at most two; tune).
The best time of every level is kept and shown as a **ghost**: Leonie in a mint-green suit, a little see-through, who skis the best run again beside the player, never in the way.

### 7.4 The next level

After a level, the players choose the next level (or one again) on the picture of the mountain, with the hand cursor. The mountain screen shows the fun fact of the mountain, told by its local friend, at the bottom. (2026-12-08: a lift ride up between the levels, with the mountain going by and its fun fact told, was dropped: it was only noise between the levels.)

### 7.5 The flights

As in Splash 'n' Splat: when the players have chosen a mountain on the world map, the little propeller plane of Aunt Lina flies there on an old map, leaving a dashed red line behind; it flies from the mountain where the players are; the map zooms so that every flight takes the same time on the screen (about 5 s; tune), a short hop like Kopaonik to Jahorina as long as Niseko to Thredbo; then the mountain is welcomed for 3 s with its name, its country and its local friend.
Within Switzerland (Hoch-Ybrig, Davos, Zermatt), the little red train goes instead.
**The flight is only watched**: nothing is read from the camera, and it is the rest between two mountains.

* **The world map** is where the players choose: the mountains as big buttons with their picture, their snowflakes, their five level marks and, once done, their stamp; the flights so far as red lines.
  It shows the coastlines, the big lakes and the mountain ranges of Natural Earth (public domain), as an old map with hatched mountains, the places of the tour as dots, and the flights so far as red lines.
  **No borders between countries**: the tour crosses places where borders are disputed, a ski game has no business drawing them, and the mountain ranges matter more here.
* The map **wraps around** east to west, so the plane takes the short way across the Pacific (Thredbo and the Remarkables to Portillo).
* `dev/maps/make_world_map.py` downloads the Natural Earth data (pinned by SHA-256), projects it, simplifies it and writes `scenes/travel_map/world_map.json`, as `make_travel_map.py` does in Splash 'n' Splat.

### 7.6 The passport and the end of the tour

* After the fifth level of a mountain, Leonie gets its **stamp in her passport** (the name, a picture of the landmark, the date of the game), then the **training** (section 9), then the world map.
* When the passport holds a stamp from **every continent** (Europe, Asia, Africa, Oceania, South America, North America), Aunt Lina flies the skiers home to Hoch-Ybrig for the last level of the tour in the spring snow, and the feast at the hut with friends from every mountain.
  After the feast, the tour goes on: the other mountains wait for their stamps.

### 7.7 A session

* A session is two or three levels: the next level of the mountain, then the next one; after about 15 minutes (tune) the local friend suggests a rest ("Hot chocolate at the bottom?").
* The players can stop after any level with one button; nothing is lost (section 11).

## 8. Two players

Two players ski side by side, **each in their half of the camera picture** (guideline 6.6: split the frame), each with their own skier, Leonie and Leo, on the same run.

* The run is wider, and every stretch has room for two lines; the jumps are double.
* **The screen is split** into a left and a right half, as the camera picture is: each half has its own 2.5D view behind its own skier (6.1), and each skier sees the other one on the run when she is near.
  *Why not one view for both:* behind the slower skier the faster one shrinks into the distance, and behind the faster one the slower one falls off the screen.
* The skiers never crash into each other: they pass through each other with a laugh.
* The things picked up and the stars belong to both; both jumping off a double kicker together gives a bigger cheer, which invites skiing together.
* Each skier has her own training (section 9) and chooses on her own after a mountain; with the screens split, each player points at her own choice.
* Each half of the camera picture has its own meter, which learns its player on its own (5.4); the game starts when both are ready, or one can start alone and the other drops in at the next level.

(One player first; two players after the first play test.)

## 9. Training the skier

As in *4D Sports Boxing*, the skier grows by training, and the players decide what she trains.
There are three abilities, one for each move of the body:

| Ability | The move | What it does, a step at a time (tune) |
|---|---|---|
| **Speed** | The tuck | +4 % top speed, a quicker tuck, a little more glide when standing |
| **Turns** | The lateral lunge | +5 % turn rate, less speed lost in turns, a smaller dead zone of the steer |
| **Jumps** | The jump | +8 % jump length and height, a wider jump window (+0.05 s), a safer landing (a bad landing only slows) |

* **After every mountain** (after its fifth level and its stamp), Mrs. Ibex asks: "What shall we train?"
  The players choose one of the three with the hand cursor.
* **The training is a short drill of that move**, about 45 s (tune), with Mrs. Ibex at the mountain just done:
  * Speed: hold the tuck down a straight, open slope, and stand up at the flags;
  * Turns: pick up the things of the story left and right, closer and closer;
  * Jumps: hop over a row of small logs.
  Nothing can fail: every drill gives one step of its ability; a drill done well gives a medal for the passport too.
* **Steps**: every ability starts at 1 and goes up to 10 (tune).
  The tour has 21 mountains after Hoch-Ybrig (22 trainings with it), not enough to fill all three: the players build their own skier, a racer, a carver or a jumper.
* **The mountains reward different skiers**: the wide snow fields of Las Leñas and Shymbulak the racer, the forests of Niseko and Cerro Catedral and the tight trees of Kopaonik the carver, the jump lines of Jackson Hole and Whistler the jumper.
  The world map shows, beside the snowflakes, which ability a mountain likes, so the training and the choice of the next mountain go together.
* **Every level can be finished without any training**: the training makes the stars easier, never the bottom reachable.
  The balance bots check it (technical design).
* The abilities show as three rows of pips on Leonie's card (on the world map and the mountain screen) and in her looks: the racer gets stripes on her suit, the carver shining edges, the jumper springy boots.
* **Retraining**: never needed and never offered; every step stays.

## 10. Looks and souvenirs (later)

* With the stars, the players unlock the colours of the ski suit, the helmet, the goggles and the skis.
* From every mountain Leonie brings home a **souvenir** (a cowbell from Davos, a Basotho hat from Lesotho, a felt kalpak from Karakol, a kea feather, a scarf in the colours of the Andes), shown in the plane and at home; the skier may wear them.
* Rewards are earned by skiing (guideline 20), never dropped at random.

## 11. Sessions and saving

* The game **auto-saves** (guideline 13) at the bottom of every level, after every training, after every flight and when it is closed: where the skiers are, the levels done and their stars, the stamps, the abilities of each skier, the best times (with the ghost of each), the souvenirs and medals, the language, the quiet mode, the looks.
  For now: the tour (where the skiers are, the stars, the stamps, the abilities, the best times and ghosts, the medals and the things found) is saved at the bottom of every level, after every training and when the game quits, to `user://save.dat`; `--fresh` starts a new tour and saves nothing.
* **Escape twice** within 0.5 s on any screen saves and quits; closing the window does too.
* A level cut short starts again from the top: it lasts only minutes.
  A training cut short is done again; its choice is kept.
* Several skiers (save slots) for several children of a family: later, if asked for.

## 12. Screens

* **Language** (the very first start only; later from the start screen).
* **Start**: world tour, free ride; one or two skiers.
* **How to stand**: a short animation of the stance, the lunge, the tuck and the jump, with the player's own picture beside it.
* **The world map**: the choice of the next mountain, the passport, the skier's card, and the flight (7.5).
* **The mountain**: its picture with the five levels in their colours and their stars, the fun fact told by the local friend, back to the world map.
* **The run**: the slope, the skier, the camera panel in the upper right corner (512x384, mirrored, the skeleton, the command word of 5.4; guideline 10), the things of the story and the hearts of this level in a small corner, nothing else.
* **The bottom**: the stars of the level (big, one after the other), the things found, the best time if beaten.
* **The stamp and the training**: the stamp of the mountain, the choice of the ability, the drill, the new pip on the card.
* **The choice of the next level** on the mountain screen.
* **Pause**.

### Presentation

* Readable from 2–3 m (guideline 20): calm, light snow; trees, rocks and animals with dark outlines and soft shadows on the white snow; the skier bright.
* The HUD never covers the skier, nor the slope just below her (guideline 10.1).
* **The player is always visible**: the camera panel during the runs; the dim, mirrored camera picture behind the screens, with the cursors on the hands.
* Pictures: generative AI on SVG sketches (guideline 14), in one painted, picture-book style for the whole game: the things on the run as flat pictures seen from the front and a little from above (as the skier sees them coming), the skier from behind; a simple version drawn in code first, so the game is playable before the art exists.
  Per mountain: the backdrop for the start and the welcome; the horizon of its run (its landmark, its peaks and its sky, in layers that slide at different speeds); its trees and its rocks; its animals walking across and freezing; Leonie from behind, leaning to each side, tucked, in the air and tumbling; its local friend.
  We paint new pictures; we do not reuse the sprites of Ski Leu.
* Sounds: CC0 or CC BY 4.0 from Freesound; music: MIDI rendered with FluidSynth (guideline 15), a short tune per leg of the tour in the spirit of its music.

## 13. What we dropped from Ski Leu, and why

| In Ski Leu | In Ski Lioness | Why |
|---|---|---|
| Steering by bending a knee to about 120°, read from the hips, the knees and the ankles | Steering by moving the hips to the side in a wide stance (a lateral lunge), read as a joystick from the middle of the hips (5.3) | The bent knee was hard to hold; the ankles are mostly out of the picture of a laptop camera; the lunge is big and clear. |
| Speed by lowering the wrists towards the ankles | Speed by the tuck (5.3) | Reaching down to the ankles bends the back; a tuck trains the legs and is what skiers do. |
| No jumps | Real jumps over logs and off kickers (6.4) | A third move, the most fun one, which does not compete with the other two. |
| One crash ends the game | A tumble, two seconds, and on (6.3) | Children should finish what they start (guideline 20: forgiving, never stuck). |
| Five random levels in one forest, no progression | 22 real mountains around the world, chosen by the players, five levels each, with stars, stamps and flights (7) | A child can learn a level, has a reason to come back, and learns about the world on the way. |
| A skier who never changes | Boosters on the slopes (6.6) and a skier trained in speed, turns or jumps (9) | Something to look forward to after every mountain, and a choice that is the player's own. |
| Top-down, the skier going up the screen in a fog | 2.5D behind the skier, as in the pseudo-3D racers, 3 s ahead in view (6.1) | The fog hid the danger; the view from behind feels like skiing. |
| Pixel-perfect collision masks | Small round hit areas at the foot (6.3) | A touched twig is not a crash. |
| MoveNet over TensorFlow, first person only | RTMO + RTMPose in C# on ONNX Runtime, the player picked by size and centre | Our shared, tested vision; robust against a parent in the background; two players. |
| Keyboard only to quit and restart | Keyboard and mouse play the whole game | Development, accessibility, and when the camera fails. |
| Wolves and boars | The animals of each mountain, all friendly | A friendly world, true to the places. |

## 14. Safety and accessibility

* **The setup**: the laptop at hip height, 2–2.5 m away (tune), seeing the player from the shoulders to the hips at least, better to the knees, with room above the shoulders for a jump; about 2.5 m × 2 m of clear floor.
  The README shows the setup with a picture.
* **Knees**: the tuck pays nothing beyond about halfway to horizontal thighs (5.2); the how-to screen says "knees over the toes, back straight" and "land on soft knees"; the jumps are small hops, at most one every 5 s; quiet mode switches them off.
* **Socks slip**: the README and the how-to say "barefoot or in shoes, not in socks on a smooth floor", because the stance is wide, the lunges are quick, and there are jumps.
* **Rest**: the flight after every mountain; the session suggests a rest after about 15 minutes.
* **Read aloud** (off by default, V toggles; guideline 20): the command words of the start gate, the buttons under a hand, the headings of the screens, the welcome and the fun fact of a mountain.
* Keyboard and mouse always work.
* Colour-blind safe: the things of the stories differ in shape, not only in colour, the jumps have their own sign, the hearts are hearts, the closed levels carry a lock.

---

# Technical design

As in the guideline, unless said otherwise here.

* **Godot 4.6.2 .NET**, .NET 8, GL Compatibility, 1920x1080, fullscreen; GDScript for the game, C# for the vision (`scenes/vision/`), copied from Drunken Vikings and adapted.
* **The camera** on Windows, macOS and Linux as in guideline 5 (CameraServerExtension on Windows, YCbCr on macOS, exposure priority off on Linux), 640x480.
  A camera which sends no pictures for 3 s is started again, with its format: another program may have held it at the start ("Cannot set format, error: 16" on Linux), or the permission came late.
* **The vision** (guideline 6):
  * **RTMO-t** detects the bodies only when a player slot is empty or lost; **RTMPose-t** tracks each player every frame (about 13 ms per player).
    We use 11 of the 17 key points: the nose, the eyes, the ears (the head, when seen, for where the player is), the shoulders, the hips and the knees.
    The ankles are never needed.
    The shoulders and the hips are held for 0.3 s when they blink out (tune).
  * **YOLOX Body-Head-Hand** runs only while a screen with buttons shows, for the hand cursor (the centre of the hand box, never the wrist).
  * The player is the closest and most surely seen person: the largest shoulder width times the confidence of the shoulders and the hips, penalized a little by the distance from the middle (guideline 6.6); **no head needed** (the player stands close and the camera cuts the head off; requiring the head picked a person far in the background). Several people are often in the room: while tracking, RTMO looks again every 1.5 s (tune) in the background, so that the tracking never waits for it (it took 300–400 ms on a 2-core laptop, and the dot jumped), and the tracker switches to a person at least 1.3 times as wide at the shoulders (tune); the stance meter starts over when the belly jumps by more than 1.5 shoulder widths between two poses (another person). With two players, the frame is split in halves.
  * The 1€ filter on the key points, speeds in body units (guideline 7).
* **`SkiStanceMeter.cs`** (Godot-free, `scenes/vision/core/`): from the key points of one player per frame to `Steer`, `Tuck`, the `Jumped` events, the joystick (the belly, the neutral and the standing height, for the camera panel), `Status` (`Absent`, `HipsHidden`, `NoHeadroom`, `TooFar`, `NarrowStance`, `Ready`; only a hint, the stance is read anyway) and `HandsUp`, as in 5.3–5.5.
  The bridge `VisionService.cs` (autoload `Vision`) exposes them as plain getters (`GetSteer(p)`, `GetTuck(p)`, `GetStanceStatus(p)`, `GetHands()`, `GetKeypoints(p)`) and the jumps as queued events (`TakeEvents()`), and the game reads the vision only through it.
  A keyboard controller with the same methods replaces it with `--no-camera`; the fake vision of the tests replaces it in the end-to-end bot.
* **The rules** are plain classes with `step(dt)` and no drawing (`scenes/run/rules/`): `SkiRun` (the skier's position, heading, speed and height from steer, tuck and jumps, scaled by the skier's abilities and the boosters; the stretches; hits, tumbles, jumps, the things of the story, boosters, pick-ups), `Abilities` (the steps of speed, turns and jumps, and what each step does, from `data/abilities.json`) and `Tour` (the levels done, the stars, the stamps, where the skiers are, when the tour is done), so that the bots play them headless.
  The rules know the run as a track: the distance down the run (`z`) and the position across it (`x`, 0 in the middle of the run), never the screen; a curve of the run is only a number per stretch, which the rules feel as the outward push of 6.2.
  The rendering (`scenes/run/`) only draws what the rules say.
* **The 2.5D view** (`scenes/run/view/`) is drawn as in the pseudo-3D racers, not with 3D meshes: the run is cut into segments of a few metres, each with its curve and its slope; every frame, the segments ahead of the camera (as far as the look-ahead) are projected onto the screen, the curves added up into the sideways shift and the slopes into the height, and drawn from the back to the front as bands of snow; the things on the run are 2D pictures (`Sprite2D`) at their segment, scaled by `1 / depth` and hidden behind a nearer crest.
  *Why not real 3D* (a mesh with billboards): the pictures stay 2D and painted, as in all our games; it runs with GL Compatibility on weak laptops beside the vision; and the track coordinates of the rules map straight onto the segments.
  A test scene draws a level from the data with the camera moved by the keys, to check the curves, the crests and the look-ahead.
  Game time everywhere (guideline 4.3).
* **The mountains and their levels** are data: `data/mountains/<nn>_<id>.json` (the name, the country, the place on the map, the trees, the animals, the landmark, the snow, the local friend, the fun fact with its source, the souvenir, its region on the world map, and its story: the thing the friend lost, its name, the ask and the thanks), its difficulty (snowflakes) and the ability it likes.
  The five levels are made from it by `LevelMaker`, seeded, after a template per kind of level (a row of stretches, each with its curve and its slope: open snow, forest edge, forest, narrow passage, a line of the things of the story, jump line, bumps, a field of hearts); a level may get its own stretches in the data later.
  Parsed at start into typed classes and validated (unknown fields, references, a free path at least 2.5 skier widths wide through every stretch, room before every jump, every obstacle in view at least 2 s ahead at top speed: no blind crests, no curve that hides it).
  The trees and the rocks are placed by a seeded generator, so a level is the same every time it is skied (a child can learn it).
* **The flights**: `scenes/travel_map/` from Splash 'n' Splat, with the world map of 7.4.
* **Translations** (guideline 11): **English and German first**, `translations/languages.json`, `messages.pot`, `de.po`; every text a whole sentence in `tr()` with named placeholders and `# TRANSLATORS:` comments with a length limit; the `.po` loaded by `Languages` without the fuzzy flags; `Grammar` for plural forms (`{count|gate|gates}`) and for addressing one or two skiers.
  * **German in Swiss spelling**: "ss", never "ß" (`check.py` fails on a "ß" in `de.po`).
  * **The title is translated**: "Ski Lioness" in English, "Ski-Löwin" in German (the window title, the start screen, the README).
  * The names of the mountains, the countries, the animals and the fun facts are in the data and extracted for translation, with their context (`{mountain@to}` for "to Davos", "nach Davos").
  * The German is a draft (fuzzy) until a native speaker reviewed it in the game.
    More languages later, each one entry in `languages.json`; the languages of the mountains (Serbian, Bosnian, Greek, Arabic, Kazakh, Kyrgyz, Chinese, Japanese, Spanish) are good candidates.
* **Tests** (guideline 12), written once the prototype plays (guideline 1):
  * **Unit tests** (xUnit, `tests/SkiLioness.Tests/`, linking `scenes/vision/core/*.cs`): the stance meter on synthetic stances (stand, lunge left/right, tuck, tuck and lunge, jump, rise out of a tuck, step out, come back, hands up) and on short pieces of consented recordings (`tests/data/stance/*.jsonl.gz`, numbers only, in Git LFS); the 1€ filter; the player picking.
  * **Property-based tests** (CsCheck): steer stays in [-1, 1] and tuck in [0, 1] for any input, also garbage (NaN, teleports, missing knees, missing hips); the signals do not depend on the distance to the camera (body units); a tuck straight down gives no steer; mirroring the pose negates the steer; **rising out of a tuck to standing is never a jump**; a jump is never counted twice.
  * **Headless Godot tests** (`tests/godot/`): `SkiRun` (speeds stay under the cap with every ability at 10 and every booster at once, a tumble always ends past the obstacle, every thing of the story, jump and booster is reachable, a jump in the window always clears its log, the level in the fog has its three patches, clear at the start and at the bottom), `Abilities` (each step only helps; the effects stay within their bounds), `Tour` (every mountain reachable from every other, a level opens after the one before, the tour is done exactly when every continent has a stamp), the mountains data (each level has a free path; every fact has a source), the text fit of every screen in English and German.
  * **The end-to-end bot** (`tests/godot/end2end/`, `--fixed-fps 60`, seeded): chooses the mountains in a random order and skis every level of each, and the free ride, through the fake vision (plausible steering towards the gaps, tucking on the open stretches, jumping at the marked jumps with a random latency, taking some boosters, some mistakes), takes every flight and every training with a random choice, chooses on every screen only through the fake hands and the dwell, switches between English and German, restarts the game halfway (once saves exist), and checks the contracts every frame: no text overflows, no GUI element overflows, the HUD never covers the skier, one cursor per hand, every text in the language of the game, and the rules (the skier on the run, speed within the cap, stars never decrease, a level always ends at the bottom, the abilities never decrease and stay within 1..10, a stamp comes exactly after the fifth level).
    Fails on any engine `ERROR`.
  * **Balance bots** (`dev/balance/`): skiers that always stand, always tuck, tuck where it is open (the careful one), never jump, and steer at random, each untrained, trained evenly, and trained in one ability only; they report the time of every level (target 1–3 min) and the stars, and check that an untrained skier who stands and never jumps reaches the bottom of every level, that "always tuck" is not faster than "careful" on the red and black levels, that each ability helps most on the mountains that like it, and that no single ability makes the others pointless.
  * **Test scenes per mechanic** (`scenes/tests/`): the stance meter with the live camera (the signals as bars and the jumps as flashes, for tuning), a stretch of trees, a jump line, the boosters, an animal crossing, the fog, each drill of the training, a flight.
* **Recording** (guideline 6.8): `--record` and `--replay` for the stance meter; recordings only with consent, of the children with their parents' consent; whole recordings are never committed, only short pieces as test data (numbers only, no pictures).
* **Development**: `dev/continuous_integration/precommit.py` (`--prototype` while prototyping), `dev/publish.py`, GitHub Actions for CI and the releases, Git LFS for every binary, `.gdignore` in every folder Godot must not import (guideline 2, 3, 16–18).
* **Documents**: README (players and parents, with the setup picture), CONTRIBUTING (developers), this DESIGN (designers), THIRD_PARTY_NOTICES (licenses, Natural Earth included).

## Order of work

1. The skeleton of the repository (guideline 22, 1–4): layout, LFS, `project.godot`, the `.csproj`, `precommit.py --prototype`, CI.
2. **The stance experiment**: the vision copied from Drunken Vikings, `SkiStanceMeter`, a test scene with the camera and bars for steer and tuck and flashes for the jumps; tune the numbers on adults and children (with consent), and decide how the player's own stance is measured and adapted (5.4). This decides whether the controls of section 5 hold.
3. The first level at Hoch-Ybrig with shapes drawn in code: the 2.5D view, steering, tuck, jumps, trees, a tumble, the mittens of the chamois, the bottom.
4. A play test with children; then the five levels of Hoch-Ybrig, the boosters, the stars, the fog, the free ride.
5. The world map, the flights, the passport and the training; then the other mountains, region by region, first with the common trees and animals.
6. Tests, the fake vision, the bot and the contracts; then the translations (English, German); then the saves.
7. Pictures, sounds and music, mountain by mountain; the icon and the social preview; the first release.

# Open questions

1. ~~**The difficulty of the mountains**~~: decided, the snowflakes on the world map are enough; the map suggests nothing (7.1).
2. ~~**The tuck from the front**~~: decided, the shortening of the longer thigh (5.3); the stance experiment checks it on children in ski trousers, with the drop of the shoulders (the lunge subtracted) as the fallback.
3. ~~**The training**~~: decided, one step per mountain, whatever the drill (9).
4. ~~**A seated variant**~~: decided, none.
5. ~~**The flights**~~: decided, only watched (7.5).
6. ~~**The order of the tour**~~: decided, the players choose the next mountain on the world map; five levels per mountain (7).
7. ~~**The view**~~: decided, 2.5D behind the skier, as in the pseudo-3D racers (6.1); it replaced the slanted top-down view (2026-12-05).
8. ~~**The stance width**~~: decided, the player's own, measured at the start gate; the exact rule comes from the stance experiment (5.4).
9. ~~**Jumps**~~: decided, real jumps over logs and off kickers, with a quiet mode (6.4).
10. ~~**German spelling**~~: decided, Swiss ("ss", no "ß").
11. ~~**The name**~~: decided, translated: "Ski-Löwin" in German.
12. ~~**The feet**~~: decided, the camera sees the player only down to the knees; nothing reads the ankles (5.1).
