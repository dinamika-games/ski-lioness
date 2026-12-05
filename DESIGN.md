# Ski Lioness: Design

*Status: agreed in broad lines (2026-12-05); nothing built yet.
We prototype the stance meter first (section 5), then the first level at Hoch-Ybrig (section 7), before anything else.
Every number marked "(tune)" is a first guess, to be replaced by a number from a play test, with its date.*

**Ski Lioness (German: Ski-Löwin) is a downhill skiing game for children of about six to twelve (and everybody who likes the same things), played by standing in front of a webcam in a skier's stance: a lateral lunge to the left or right steers, going down with the hips into a tuck goes faster, standing up skis at a normal pace, and a real jump jumps.
Every run is a set of squats, lateral lunges and hops, so you train your legs while you ski.**

You are Leonie, a young lioness from Zurich, who learns to ski at Hoch-Ybrig and then flies around the world with her aunt Lina, a pilot, to ski the mountains of every continent: the Alps, the Balkans, Mount Parnassus, the cedars of Lebanon, the High Atlas, the Maluti Mountains, the desert, the Tian Shan, the Great Wall, Hokkaido, the Snowy Mountains, the Southern Alps, the Andes and the Rockies.
You choose where to fly.
Every mountain has five levels: you ski through the forest, around the trees and the rocks, past the animals of that mountain, over the jumps and through the gates, pick up boosters on the way, and race the snow cloud down from the summit.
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
7. **Short levels, rest on the lift and in the plane.**
   A level takes 1 to 3 minutes; the lift ride up between the levels and the flight to the next mountain are the rest (guideline 20: rest is part of the design).
   A session is two or three levels; a mountain takes about two sessions.
8. **Stars, not statistics.**
   After a level we show the stars, the gates, the jumps and the things picked up, never the number of squats or calories.
9. **Offline and private**, like our other games.
   The webcam images stay in memory and never leave the computer.

## 2. Setting and tone

* **The world tour**: 21 real ski areas on six continents (section 7), visited in the order the players choose, each drawn as a children's picture book of the place: its mountains, its trees, its animals, its landmark, its snow.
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
* **Mrs. Ibex**, the ski teacher at Hoch-Ybrig, who teaches Leonie the stance and the first gates, sends her on the tour, and flies along to every training (section 9).
* **Aunt Lina**, the pilot, who flies the little propeller plane, knows a story about every mountain, and waits with hot chocolate (or mint tea, or yak-butter tea, or yerba mate) at the bottom.
* **The local friends**: at every mountain one of its animals welcomes the skiers and gives the stars at the bottom (a guanaco in Las Leñas, a kea on the Remarkables, a snow leopard on Shymbulak).

## 4. Modes

The start screen asks how many ski (one, or two side by side; section 8) and what to play:

* **World tour** (the main mode): the players choose a mountain on the world map, fly there, and ski its five levels (section 7), with gates, jumps, boosters, things to pick up and stars; after the fifth level they train (section 9) and choose the next mountain.
* **Free ride** (for the smaller children): a wide, gentle run on any mountain the players have been to, with few trees, small jumps, plenty of boosters, no gates and nothing to lose.
  Gingerbread hearts lie in the snow; ski over them to pick them up.
  At the bottom, the lift takes them up again, as long as they like.
  The training of the skier counts here too, but nothing is trained or won.

## 5. Controls: the stance

### 5.1 What the camera sees

**The camera sees the player from the head to the knees; never the feet.**
The laptop stands at hip height (a chair or a low table), about 2–2.5 m away (tune), with room above the head for a jump (at least 0.15 of the picture; tune).
Everything below is measured from the shoulders, the hips and the knees (and the head for the player picking and the distance).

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
  The skier jumps over a log or off a kicker (section 6.4); on the flat she makes a little hop for fun.
* Tuck and steer combine: a skier can tuck and lunge at once, and turns a little less sharply while doing so (section 6).

### 5.3 The signals the game reads

Three, and they do not compete (guideline 20: each level reads a few signals that do not compete):

| Signal | Range | Measured as | Dead zone | Notes |
|---|---|---|---|---|
| **Steer** | -1 (left) .. +1 (right) | The horizontal offset of the hip centre from the midpoint of the knees, divided by half the player's own knee spread (5.4) | ±0.12 (tune) | Full steer at about half of that (tune). |
| **Tuck** | 0 (standing) .. 1 (full tuck) | How much **the longer of the two thighs** (hip to knee in the picture, in shoulder widths) got shorter than when standing | 0.06 (tune) | Full tuck at about 0.3 shorter (tune). |
| **Jump** | an event | The shoulders and the hips rise above their standing height by at least 0.25 shoulder widths (tune), quickly (within 0.4 s; tune), and come down again | | Rising out of a tuck back to standing is not a jump: only above the standing height counts. |

* **Why the midpoint of the knees for the steer.**
  In a lunge the knee of the bent leg stays over its foot, and the hips move towards it, much more than the knee of the long leg follows; so the hips move away from the middle of the knees, whatever the distance to the camera, and without a home position that could drift.
  If the play tests show that this is too weak, we add the shift of the hips from their standing position (kept in pixels, guideline 6.7).
* **Why the longer thigh for the tuck.**
  In a lunge only the leg under the hips bends; the other stays long.
  In a tuck both bend, and their thighs come towards the camera, so both look shorter in the picture.
  So the longer thigh shortens only in a tuck, and lunging hard never counts as tucking.
  (The obvious measure, the drop of the hips, fails: a lunge drops the hips too, and every sharp turn would speed the skier up.)
  The thighs are measured in shoulder widths, which stay the same in a tuck, so the tuck does not change when the player steps closer or back.
  The unit tests hold all this as properties (section "Technical design").
* **Body units**: everything is relative to the shoulder width and the player's own stance, so the control works the same near and far from the camera, for a child and for a parent.
* **Smoothing**: the 1€ filter on the key points (guideline 7), with speeds in body units.
  The skier's lean, crouch and hop follow the filtered signals, so the player sees the steer, the tuck and the jump exactly as the game reads them.
* **Hysteresis**: the dead zones; the tuck starts at 0.06 and ends at 0.03 (tune).
* **The standing heights** (for the jump) are kept in pixels, re-measured upwards at once (the player stood up straighter or came closer) and downwards only slowly, over about 10 s of steady standing (tune), never during a tuck.
  The usual rule of the guideline, "a position held longer than the slowest move is not a move", does not hold for the tuck: a tuck may be held for a whole open stretch on purpose.
* **When the knees are lost** (the player came too close, or a table is in the way): the skier goes straight on at the normal speed, the camera panel says "STEP BACK", and the game pauses after 2 s (5.5).

### 5.4 Calibration at the start gate

The skier stands in the start gate.
The camera panel shows the silhouette in the stance and one command word, in big letters:

* "STEP IN FRONT" (nobody seen), "STEP BACK" (the knees are not seen, or the head is too close to the top for a jump), "COME CLOSER" (the body is smaller than a third of the picture height; tune), "FEET WIDER" (the knees closer than one shoulder width; tune), "STAND STILL", "READY".
* After 1 s of standing still in the stance (tune), the game takes **the player's own stance** (the spread of the knees), the length of the thighs and the standing heights.
  Mrs. Ibex (or the local friend) counts "3, 2, 1", and the gate opens.
* During the run, the stance adapts slowly to the player (tune), and "FEET WIDER" shows when the knees come much closer than at the start (below 60 % of the stance; tune).
  *Why the player's own stance and not a fixed one:* children and adults stand differently wide; one fixed number would make the steering twitchy for some and stiff for others.
  We decide the exact rule in the stance experiment, with real players (order of work, step 2).
* The first level of a session shows a short **practice** at the start gate: "Lunge left", "Lunge right", "Tuck", "Jump", each held until seen; it can be skipped with a hand on a button, and it is skipped on the next levels.

### 5.5 Pause

* The game **pauses** when the player leaves the picture for 2 s, or the knees are lost for 2 s, and goes on with the calibration of 5.4 (without the practice) when the player is back.
* Both hands above the head for 1 s (tune) opens the pause menu (go on, back to the lift, quit), chosen with the hand cursor.
  A jump does not open it: the hands must stay up while the shoulders stand still.
  The hands are otherwise free during a run and never read.

### 5.6 The screens: hand cursor and dwell

All the screens (the language, the start, the world map, the mountain, the lift, the pause, the stars) are run with the hands, as in our other games (guideline 8, 9): every raised hand moves its own cursor (a small ski glove), found by YOLOX Body-Head-Hand, never by the wrists; the buttons are sticky; holding a cursor on a button for 2 s fills a ring around it and presses it.
At most four to six big buttons per screen, with pictures.
The players see themselves dimly, mirrored, behind the screens.

### 5.7 Keyboard and mouse

Always work too (guideline 1): left/right or A/D steer (held: full steer), down or S tucks, space jumps, Esc pauses; the mouse clicks the buttons.
`--no-camera` starts the game with these alone.

## 6. Skiing

### 6.1 The view

**Slanted top-down**: the camera looks down on the slope from above and a little from behind, so the trees, the rocks, the animals and the skier are seen from above and a bit from the front, each with its shadow.
The slope runs from the top of the screen to the bottom, and scrolls upwards as the skier goes down; the skier is in the upper third of the screen, so the slope ahead fills the rest, with at least 3 s of skiing in view at top speed (tune).
The view zooms out a little at speed, so the look-ahead grows with it.
Speed shows as the spray of the snow, the trail of the skis, the wind lines in a tuck, and the trees rushing by.
In the air, the skier's shadow stays on the snow, so the height of a jump is clear.
*Why not the top-down view of Ski Leu as it was:* the skier went up the screen with a fog around her (a clear circle of 130 px), which hid the trees until it was too late.

### 6.2 Speed and turning

* **The speed**: every stretch of a run has a slope; the skier's target speed is `slope speed × (1 + 0.8 × tuck)` (tune), and the speed eases towards it over about 1 s (faster when standing up than when tucking: braking is quicker than speeding up).
  The top speed is capped per run.
* **Turning**: the steer turns the skier's heading towards up to ±60° from the fall line (tune), at a rate that falls with the speed (fast skiers turn wider); a turn bleeds a little speed (carving).
  In a full tuck the turn rate is about two thirds (tune).
  The skier never goes uphill and never stops on her own; at the side of the run, the snow gets deep and soft, slows her down, and pushes her gently back.

### 6.3 Obstacles and crashes

* **Hits are forgiving**: every obstacle has a small round hit area at its foot (the trunk, not the branches); the skier's is her skis and boots.
  Grazing a branch shakes snow off it, nothing more.
  *Why:* the pixel-perfect masks of Ski Leu counted a touch of a twig as a crash, which felt unfair.
* **A crash**: the skier tumbles, a puff of snow, the animal or the snowman says "oops"; 2 s later (tune) she stands up just past the obstacle, at a low speed, with the way ahead clear.
  No obstacle can be hit twice in a row.
* **Never stuck**: after three crashes in 20 s (tune), the run gets wider gaps for the next stretch, without saying so.
* **The animals**: each crossing animal shows its path a moment before it walks (it looks across, its footprints appear in the snow), walks slowly across, and stops and freezes when the skier comes within about 1.5 s (tune), so a skier who steers around it always gets by.

### 6.4 Jumps

* **Kickers** (ramps of snow) and **logs** (a fallen tree, a ditch, a little stream) lie across the run, marked by two blue poles and a jump sign, in view at least 2 s before the skier reaches them (tune).
* **Jump in time**: a jump of the player counts for a kicker or a log if it is seen between 1.2 s before the skier reaches it and 0.3 s after (tune); the skier then takes off exactly at the kicker or the log.
  *Why the wide window:* from the sight of the log to a recognized jump takes the player and the vision about a second (guideline 20: judge "as seen minus the latency"); the game learns the latency of each player and shifts the window (clamped to 0–0.6 s).
* **Off a kicker**, the flight is longer the faster the skier came (the tuck before pays off); the skier floats over a gap (a stream, a row of small trees, a sleeping badger's snow cave) and lands; in the air she does not steer.
  A jump off a kicker counts like a gate (section 7.2).
* **Without a jump**: over a kicker the skier rolls up and lands with a small automatic hop; at a log she stumbles over it and slows down (no tumble).
* **On the flat**, a jump is a little hop, with a puff of snow: fun, and it shows the player that jumps are seen.
* **Not too many**: at most one marked jump every 5 s (tune), few on the green runs.
* **Quiet mode** (in the settings): no jumps are needed, the logs become kickers and every kicker hops by itself; for players who should not jump, and for flats with neighbours below.

### 6.5 Things to pick up, gates, sounds

* **Boosters**: section 6.6.
* **Things to pick up**: gingerbread hearts (free ride), and on every mountain a few hidden things that belong there (a lost mitten at Hoch-Ybrig, a feather of a kea on the Remarkables, an antler shed by an elk in Jackson Hole) off the obvious line.
* **Gates**: pairs of flags; passing between them rings a bell.
  A missed gate is only missed (no penalty, no stopping); it counts against the stars.
* **Sounds**: the hiss of the skis rising with the speed, the wind in a tuck, the whoosh of a jump, the bell of a gate, the "poof" of a crash, the chime of a booster, the animals of the mountain, and a short local tune at the start gate.

### 6.6 Boosters

Boosters float above the snow in shimmering bubbles; the skier picks one up by skiing through it.
Each lasts about 12 s (tune), shown as a coloured ring around the skier that shrinks as it runs out (no text, no timer on the HUD); a second booster of the same kind starts it again, boosters of different kinds add up.

| Booster | Looks like | Does | Helps |
|---|---|---|---|
| **Wax** | A golden block of ski wax | The skis glide faster: +25 % speed (tune) | Speed |
| **Sharp edges** | A shining ski edge | Sharper turns, no speed lost in turns | Turns |
| **Spring boots** | Boots on springs | Higher and longer jumps; every jump on the flat becomes a real one | Jumps |
| **Lucky mitten** | A red mitten | The next crash is a bounce: the skier bumps off, says "phew!", and skis on | Everyone |
| **Magnet** | A horseshoe magnet with a heart | Pulls the hearts, the hidden things and the other boosters nearby to the skier | Everyone |

* **Earned by skiing, not by chance** (guideline 20): the boosters lie at fixed places of a level, the same every time, often on the harder line (behind a jump, between close trees, at the edge of a gate line), so that taking a risk pays.
  Two to four per level (tune); many in the free ride.
* A booster that runs out is never a loss: the skier just skis as before.
* Some mountains give their boosters a local look (the wax is chocolate in Bariloche, the lucky mitten is a felt mitten in Karakol); they do the same.
* The boosters are for one level; they are never kept or bought.

## 7. The world tour

### 7.1 The mountains

The tour starts at Hoch-Ybrig, where Mrs. Ibex teaches the stance.
After that, **the players choose where to fly** on the world map: every mountain is open, grouped by region below, and marked by how hard it is (one to three snowflakes; tune), so that the smaller children pick the easy ones and the bigger ones the steep ones.
The tour is done when the passport holds a stamp from every continent (section 7.6); the players may go on and collect all 21.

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
* Lebanon, Morocco and the United Arab Emirates count as Asia and Africa as on a globe: the Cedars and Dubai for Asia, Oukaïmeden and Afriski for Africa.
* **More mountains later**, each one entry in the data, a backdrop, its trees and its animals: e.g., Gudauri (Georgia), Erciyes (Turkey), Yongpyong (South Korea), Tiffindell (South Africa), Valle Nevado (Chile), Mzaar (Lebanon), Chamonix (France).
* The pictures of a mountain are made like all the others (guideline 14); a mountain without its own pictures yet shows the common trees and animals and its landmark only, so the tour is playable while the art grows.

### 7.2 Five levels per mountain

Every mountain has five levels, one after the other; a level opens when the skier reached the bottom of the one before (with any number of stars).
The levels get harder within a mountain, and the harder mountains are harder from the first level on.

| Level | Name | What it is about | Colour |
|---|---|---|---|
| 1 | **Warm-up** | A wide, easy run with hearts and a few gates: learn the snow of this mountain | Green or blue |
| 2 | **Slalom in the forest** | Gates between the trees; the animals cross | Blue or red |
| 3 | **Jumps** | Kickers and logs, one after the other; boosters behind the jumps | Red |
| 4 | **The snow cloud** | A soft cloud of powder snow rolls down behind the skier (an avalanche in spirit, a pillow in fact), a little slower than a skier who tucks on the open stretches; who tucks where she can stays ahead. If it catches her, she pops out covered in white, everybody laughs, and she skis on with the cloud a little further back. | Red |
| 5 | **The summit run** | From the very top, past the landmark, all of it together: forest, gates, jumps, animals; the longest level of the mountain | Red or black |

* The first level of every mountain is one a child who skis standing can finish; the fifth takes the training of a few mountains to get three stars on the hard mountains (section 9).
* Every level can be skied again for more stars.

### 7.3 Stars

Each level gives 1 to 3 stars: one for reaching the bottom (always), one for its goal (most of the gates and jumps, at least three quarters, tune; in the snow cloud: reaching the bottom ahead of it), one for few crashes (at most two; tune).
The best time of every level is kept and shown as a **ghost**: a pale skier who skis the best run again beside the player, never in the way.

### 7.4 The lift

Between the levels of a mountain, the lift (a chairlift, a T-bar, a gondola, or in Oukaïmeden a donkey) carries Leonie up: a calm scene of about 20 s (tune), with the mountain going by, its animals waving and its fun fact told.
At the top, the players choose the next level (or one again) on the picture of the mountain, with the hand cursor.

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

* A session is two or three levels: the next level of the mountain, the lift, the next one; after about 15 minutes (tune) the local friend suggests a rest ("Hot chocolate at the bottom?").
* The players can stop after any level with one button; nothing is lost (section 11).

## 8. Two players

Two players ski side by side, **each in their half of the camera picture** (guideline 6.6: split the frame), each with their own skier, Leonie and Leo, on the same run.

* The run is wider, and every stretch has room for two lines; the jumps are double.
* The skiers never crash into each other: they pass through each other with a laugh.
* The things picked up and the stars belong to both; a **double gate** (two pairs of flags side by side) rings a bigger bell when both pass it within a second, and both jumping off a double kicker together gives a bigger cheer, which invites skiing together.
* The snow cloud follows the slower of the two, and both escape when both reach the bottom.
* Each skier has her own training (section 9) and chooses on her own after a mountain; with the screens split, each player points at her own choice.
* Each half of the camera picture is calibrated on its own (5.4); the game starts when both are ready, or one can start alone and the other drops in at the next level.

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
  * Turns: weave between poles that come closer and closer;
  * Jumps: hop over a row of small logs.
  Nothing can fail: every drill gives one step of its ability; a drill done well gives a medal for the passport too.
* **Steps**: every ability starts at 1 and goes up to 10 (tune).
  The tour has 20 mountains after Hoch-Ybrig (21 trainings with it), not enough to fill all three: the players build their own skier, a racer, a carver or a jumper.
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
  No save while prototyping (guideline 1).
* A level cut short starts again from the top: it lasts only minutes.
  A training cut short is done again; its choice is kept.
* Several skiers (save slots) for several children of a family: later, if asked for.

## 12. Screens

* **Language** (the very first start only; later from the start screen).
* **Start**: world tour, free ride; one or two skiers.
* **How to stand**: a short animation of the stance, the lunge, the tuck and the jump, with the player's own picture beside it.
* **The world map**: the choice of the next mountain, the passport, the skier's card, and the flight (7.5).
* **The mountain**: its picture with the five levels in their colours and their stars, the lift, back to the world map.
* **The run**: the slope, the skier, the camera panel in the upper right corner (512x384, mirrored, the skeleton, the command word of 5.4; guideline 10), the gates and the hearts of this level in a small corner, nothing else.
* **The bottom**: the stars of the level (big, one after the other), the things found, the best time if beaten.
* **The stamp and the training**: the stamp of the mountain, the choice of the ability, the drill, the new pip on the card.
* **The lift** and the choice of the next level.
* **Pause**.

### Presentation

* Readable from 2–3 m (guideline 20): calm, light snow; trees, rocks and animals with dark outlines and soft shadows on the white snow; the skier bright.
* The HUD never covers the skier, nor the slope just below her (guideline 10.1).
* **The player is always visible**: the camera panel during the runs; the dim, mirrored camera picture behind the screens, with the cursors on the hands.
* Pictures: generative AI on SVG sketches (guideline 14), in one painted, picture-book style for the whole game, seen from the slanted top; a simple version drawn in code first, so the game is playable before the art exists.
  Per mountain: the backdrop for the start, the lift and the welcome; its trees, its rocks and its landmark as seen from above; its animals walking and freezing; its local friend.
  We paint new pictures; we do not reuse the sprites of Ski Leu.
* Sounds: CC0 or CC BY 4.0 from Freesound; music: MIDI rendered with FluidSynth (guideline 15), a short tune per leg of the tour in the spirit of its music.

## 13. What we dropped from Ski Leu, and why

| In Ski Leu | In Ski Lioness | Why |
|---|---|---|
| Steering by bending a knee to about 120°, read from the hips, the knees and the ankles | Steering by a lateral lunge in a wide stance, read from the hips and the knees (5.3) | The bent knee was hard to hold; the ankles are mostly out of the picture of a laptop camera; the lunge is big and clear. |
| Speed by lowering the wrists towards the ankles | Speed by the tuck (5.3) | Reaching down to the ankles bends the back; a tuck trains the legs and is what skiers do. |
| No jumps | Real jumps over logs and off kickers (6.4) | A third move, the most fun one, which does not compete with the other two. |
| One crash ends the game | A tumble, two seconds, and on (6.3) | Children should finish what they start (guideline 20: forgiving, never stuck). |
| Five random levels in one forest, no progression | 21 real mountains around the world, chosen by the players, five levels each, with stars, stamps and flights (7) | A child can learn a level, has a reason to come back, and learns about the world on the way. |
| A skier who never changes | Boosters on the slopes (6.6) and a skier trained in speed, turns or jumps (9) | Something to look forward to after every mountain, and a choice that is the player's own. |
| Top-down, the skier going up the screen in a fog | Slanted top-down, the skier in the upper third, 3 s ahead in view (6.1) | The fog hid the danger. |
| Pixel-perfect collision masks | Small round hit areas at the foot (6.3) | A touched twig is not a crash. |
| MoveNet over TensorFlow, first person only | RTMO + RTMPose in C# on ONNX Runtime, the player picked by size and centre | Our shared, tested vision; robust against a parent in the background; two players. |
| Keyboard only to quit and restart | Keyboard and mouse play the whole game | Development, accessibility, and when the camera fails. |
| Wolves and boars | The animals of each mountain, all friendly | A friendly world, true to the places. |

## 14. Safety and accessibility

* **The setup**: the laptop at hip height, 2–2.5 m away (tune), seeing the player from the head to the knees with room above for a jump; about 2.5 m × 2 m of clear floor.
  The README shows the setup with a picture.
* **Knees**: the tuck pays nothing beyond about halfway to horizontal thighs (5.2); the how-to screen says "knees over the toes, back straight" and "land on soft knees"; the jumps are small hops, at most one every 5 s; quiet mode switches them off.
* **Socks slip**: the README and the how-to say "barefoot or in shoes, not in socks on a smooth floor", because the stance is wide, the lunges are quick, and there are jumps.
* **Rest**: the lift after every level, the flight after every mountain; the session suggests a rest after about 15 minutes.
* **Read aloud** (off by default, V toggles; guideline 20): the command words of the start gate, the buttons under a hand, the headings of the screens, the welcome and the fun fact of a mountain.
* Keyboard and mouse always work.
* Colour-blind safe: the gates are flags of two shapes (round and square) as well as two colours, the jumps have their own sign, the hearts are hearts, the closed levels carry a lock.

---

# Technical design

As in the guideline, unless said otherwise here.

* **Godot 4.6.2 .NET**, .NET 8, GL Compatibility, 1920x1080, fullscreen; GDScript for the game, C# for the vision (`scenes/vision/`), copied from Drunken Vikings and adapted.
* **The camera** on Windows, macOS and Linux as in guideline 5 (CameraServerExtension on Windows, YCbCr on macOS, exposure priority off on Linux), 640x480.
* **The vision** (guideline 6):
  * **RTMO-t** detects the bodies only when a player slot is empty or lost; **RTMPose-t** tracks each player every frame (about 13 ms per player).
    We use 11 of the 17 key points: the nose, the eyes, the ears (the head, for the player picking and the distance), the shoulders, the hips and the knees.
    The ankles are never needed.
    The knees are held for 0.3 s when they blink out (tune).
  * **YOLOX Body-Head-Hand** runs only while a screen with buttons shows, for the hand cursor (the centre of the hand box, never the wrist).
  * The player is the person with a head and the largest body, penalized by the distance from the middle (guideline 6.6); with two players, the frame is split in halves.
  * The 1€ filter on the key points, speeds in body units (guideline 7).
* **`SkiStanceMeter.cs`** (Godot-free, `scenes/vision/core/`): from the key points of one player per frame to `Steer`, `Tuck`, the `Jumped` events, `Stance` (the player's own knee spread), `Status` (`Absent`, `KneesHidden`, `TooFar`, `TooClose`, `NoHeadroom`, `NarrowStance`, `Calibrating`, `Ready`) and `HandsUp`, as in 5.3–5.5.
  The bridge `VisionService.cs` (autoload `Vision`) exposes them as plain getters (`GetSteer(p)`, `GetTuck(p)`, `GetStanceStatus(p)`, `GetHands()`, `GetKeypoints(p)`) and the jumps as queued events (`TakeEvents()`), and the game reads the vision only through it.
  A keyboard controller with the same methods replaces it with `--no-camera`; the fake vision of the tests replaces it in the end-to-end bot.
* **The rules** are plain classes with `step(dt)` and no drawing (`scenes/run/rules/`): `SkiRun` (the skier's position, heading, speed and height from steer, tuck and jumps, scaled by the skier's abilities and the boosters; the stretches; hits, tumbles, gates, jumps, boosters, pick-ups; the snow cloud), `Abilities` (the steps of speed, turns and jumps, and what each step does, from `data/abilities.json`) and `Tour` (the levels done, the stars, the stamps, where the skiers are, when the tour is done), so that the bots play them headless.
  The rendering (`scenes/run/`) only draws what the rules say.
  Game time everywhere (guideline 4.3).
* **The mountains and their levels** are data: `data/mountains/<nn>_<id>.json` (the name, the country, the place on the map, the trees, the animals, the landmark, the snow, the lift, the local friend, the fun fact with its source, the souvenir), its difficulty (snowflakes) and the ability it likes, and its five levels (stretches: open snow, forest edge, forest, narrow passage, gate line, jump line, bumps, a field of hearts; each with its slope, width, density, animals, gates, jumps, boosters and a seed).
  Parsed at start into typed classes and validated (unknown fields, references, a free path at least 2.5 skier widths wide through every stretch, room before every jump).
  The trees and the rocks are placed by a seeded generator, so a level is the same every time it is skied (a child can learn it).
* **The flights**: `scenes/travel_map/` from Splash 'n' Splat, with the world map of 7.4.
* **Translations** (guideline 11): **English and German first**, `translations/languages.json`, `messages.pot`, `de.po`; every text a whole sentence in `tr()` with named placeholders and `# TRANSLATORS:` comments with a length limit; the `.po` loaded by `Languages` without the fuzzy flags; `Grammar` for plural forms (`{count|gate|gates}`) and for addressing one or two skiers.
  * **German in Swiss spelling**: "ss", never "ß" (`check.py` fails on a "ß" in `de.po`).
  * **The title is translated**: "Ski Lioness" in English, "Ski-Löwin" in German (the window title, the start screen, the README).
  * The names of the mountains, the countries, the animals and the fun facts are in the data and extracted for translation, with their context (`{mountain@to}` for "to Davos", "nach Davos").
  * The German is a draft (fuzzy) until a native speaker reviewed it in the game.
    More languages later, each one entry in `languages.json`; the languages of the mountains (Serbian, Bosnian, Greek, Arabic, Kazakh, Kyrgyz, Chinese, Japanese, Spanish) are good candidates.
* **Tests** (guideline 12), written once the prototype plays (guideline 1):
  * **Unit tests** (xUnit, `tests/SkiLioness.Tests/`, linking `scenes/vision/core/*.cs`): the stance meter on synthetic stances (stand, lunge left/right, tuck, tuck and lunge, jump, rise out of a tuck, step out, come back, hands up) and on CSV fixtures from consented recordings; the 1€ filter; the player picking.
  * **Property-based tests** (CsCheck): steer stays in [-1, 1] and tuck in [0, 1] for any input, also garbage (NaN, teleports, missing knees); the signals do not depend on the distance to the camera nor on the position in the picture (body units); **a lunge that keeps the long thigh gives no tuck**; a symmetric tuck gives no steer; mirroring the pose negates the steer; **rising out of a tuck to standing is never a jump**; a jump is never counted twice.
  * **Headless Godot tests** (`tests/godot/`): `SkiRun` (speeds stay under the cap with every ability at 10 and every booster at once, a tumble always ends past the obstacle, every gate, jump and booster is reachable, a jump in the window always clears its log, the snow cloud never catches a skier who tucks on every open stretch), `Abilities` (each step only helps; the effects stay within their bounds), `Tour` (every mountain reachable from every other, a level opens after the one before, the tour is done exactly when every continent has a stamp), the mountains data (each level has a free path; every fact has a source), the text fit of every screen in English and German.
  * **The end-to-end bot** (`tests/godot/end2end/`, `--fixed-fps 60`, seeded): chooses the mountains in a random order and skis every level of each, and the free ride, through the fake vision (plausible steering towards the gaps, tucking on the open stretches, jumping at the marked jumps with a random latency, taking some boosters, some mistakes), takes every flight and every training with a random choice, chooses on every screen only through the fake hands and the dwell, switches between English and German, restarts the game halfway (once saves exist), and checks the contracts every frame: no text overflows, no GUI element overflows, the HUD never covers the skier, one cursor per hand, every text in the language of the game, and the rules (the skier on the run, speed within the cap, stars never decrease, a level always ends at the bottom, the abilities never decrease and stay within 1..10, a stamp comes exactly after the fifth level).
    Fails on any engine `ERROR`.
  * **Balance bots** (`dev/balance/`): skiers that always stand, always tuck, tuck where it is open (the careful one), never jump, and steer at random, each untrained, trained evenly, and trained in one ability only; they report the time of every level (target 1–3 min) and the stars, and check that an untrained skier who stands and never jumps reaches the bottom of every level, that "always tuck" is not faster than "careful" on the red and black levels, that each ability helps most on the mountains that like it, and that no single ability makes the others pointless.
  * **Test scenes per mechanic** (`scenes/tests/`): the stance meter with the live camera (the signals as bars and the jumps as flashes, for tuning), a stretch of trees, a jump line, the boosters, an animal crossing, the snow cloud, each drill of the training, a flight.
* **Recording** (guideline 6.8): `--record` and `--replay` for the stance meter; recordings only with consent, of the children with their parents' consent; never committed.
* **Development**: `dev/continuous_integration/precommit.py` (`--prototype` while prototyping), `dev/publish.py`, GitHub Actions for CI and the releases, Git LFS for every binary, `.gdignore` in every folder Godot must not import (guideline 2, 3, 16–18).
* **Documents**: README (players and parents, with the setup picture), CONTRIBUTING (developers), this DESIGN (designers), THIRD_PARTY_NOTICES (licenses, Natural Earth included).

## Order of work

1. The skeleton of the repository (guideline 22, 1–4): layout, LFS, `project.godot`, the `.csproj`, `precommit.py --prototype`, CI.
2. **The stance experiment**: the vision copied from Drunken Vikings, `SkiStanceMeter`, a test scene with the camera and bars for steer and tuck and flashes for the jumps; tune the numbers on adults and children (with consent), and decide how the player's own stance is measured and adapted (5.4). This decides whether the controls of section 5 hold.
3. The first level at Hoch-Ybrig with shapes drawn in code: the slanted view, steering, tuck, jumps, trees, a tumble, gates, the bottom.
4. A play test with children; then the five levels of Hoch-Ybrig, the boosters, the lift, the stars, the snow cloud, the free ride.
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
7. ~~**The view**~~: decided, slanted top-down (6.1).
8. ~~**The stance width**~~: decided, the player's own, measured at the start gate; the exact rule comes from the stance experiment (5.4).
9. ~~**Jumps**~~: decided, real jumps over logs and off kickers, with a quiet mode (6.4).
10. ~~**German spelling**~~: decided, Swiss ("ss", no "ß").
11. ~~**The name**~~: decided, translated: "Ski-Löwin" in German.
12. ~~**The feet**~~: decided, the camera sees the player only down to the knees; nothing reads the ankles (5.1).
