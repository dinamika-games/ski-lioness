class_name SkiRun
extends RefCounted

## One skier on a [Track]: the position, the heading, the speed and the height
## from the steer, the tuck and the jumps, scaled by the skier's abilities and
## the boosters; the hits, the tumbles, the jumps, the things of the story and
## the others picked up (DESIGN.md, section 6). Plain rules without drawing,
## stepped by [method step], so that the bots play them headless.

## The kinds of falls: to the side, a roll forward over the shoulders, on
## the tummy, and back onto the bottom.
enum Fall { SIDE, ROLL, BELLY, BACK }

## What happened in a step, for the view and the sounds (see [member events]).
const ITEM := "item"
const JUMPED := "jumped"
const HOPPED := "hopped"
const LANDED := "landed"
const MISSED_LOG := "missed_log"
const FELL_IN_STREAM := "fell_in_stream"
const CRASHED := "crashed"
const BOUNCED := "bounced"
const BOOSTER := "booster"
const HEART := "heart"
const HIDDEN := "hidden"
const FINISHED := "finished"
const BUDDY := "buddy"
const ANIMAL_BUMPED := "animal_bumped"

## A tuck adds this share of the slope speed (tune; it was 0.8, and the tuck
## did not feel fast enough, 2026-12-06).
const TUCK_GAIN := 1.4

## The speed eases towards its target with these time constants, in seconds:
## up when tucking, down when standing up (braking is quicker).
const SPEED_UP_SECONDS := 0.8
const SLOW_DOWN_SECONDS := 0.6

## The steer turns the heading up to this far from the fall line.
const MAX_HEADING := deg_to_rad(60.0)

## The heading follows the steer at this rate at a low speed, in radians a
## second; a fast skier turns wider.
const TURN_RATE := 2.6
const TURN_SPEED_HALF := 28.0

## In a full tuck, the turn rate is this share.
const TUCK_TURN := 0.67

## A turn bleeds this share of the speed per radian turned (carving).
const TURN_BLEED := 0.02

## Only this share of the heading slows the way down the run: a skier at 60
## degrees across the slope keeps cos(30 degrees), 87 % of her speed, down the
## run, not half of it. With the whole heading, a turn braked hard, and
## players felt it as braking (2026-12-06). Across the run, she moves with the
## whole heading, so the turns stay as sharp.
const DOWNHILL_HEADING := 0.5

## Beyond the run, the snow is deep: the target speed falls to this share,
## and the snow pushes back towards the run at this speed (m/s).
const DEEP_SNOW_SPEED := 0.45
const DEEP_SNOW_PUSH := 2.5

## The skier never goes further out than this beyond the run.
const WALL := 2.5

## The top speed is this many times the base speed of the run.
const TOP_SPEED := 2.4

## The half width of the skier's skis and boots, for the hits.
const SKIER_RADIUS := 0.35

## The gravity in the air (a little more than the real one, for snappy jumps).
const GRAVITY := 13.0

## The hang time (2026-12-08: the jumps felt binary, up and down with no air
## in between): near the top of the arc, while she rises or falls slower than
## [constant HANG_SPEED] m/s, the gravity eases down to [constant HANG_GRAVITY]
## of itself, as in the arcade ski and snowboard games. The take-off and the
## landing stay snappy.
const HANG_GRAVITY := 0.45
const HANG_SPEED := 2.5

## A landing bends the knees this long (seconds), deeper the faster she falls
## (fully at [constant LANDING_FULL] m/s down).
const LANDING_SECONDS := 0.4
const LANDING_FULL := 6.0

## A jump of the player counts for a log if seen this long before the skier
## reaches it (DESIGN.md, 6.4; tune). A kicker needs no jump: it launches the
## skier by itself. There is no late jump (2026-12-08: a jump seen up to 0.3 s
## after the log still counted, so she skied through the log before she fell).
const JUMP_BEFORE := 1.2

## A kicker is a ramp of snow this long up the run to its lip at the spot of
## the kicker, rising in a curve to this height at the lip; it is wider at
## its foot and its shoulders round off into the snow (see [method ramp_at];
## the view draws it so, 2026-12-08). She rides up it and takes off from the
## lip.
const KICKER_LENGTH := 4.5
const KICKER_LIP := 0.8

## The upward speeds of the jumps, in m/s: off a kicker (plus a share of the
## speed), over a log, and a hop on the flat (2026-12-08: a jump over a log
## rose 0.5 m, lower than the painted log; now 1.4 m, with the hang time).
const KICKER_LIFT := 5.0
const KICKER_LIFT_PER_SPEED := 0.17
const LOG_LIFT := 6.0
const HOP_LIFT := 4.2

## A jump over a log takes off this long before the log, so that she flies
## over it near the top of her arc (2026-12-08: she took off at the log and
## crossed it on the snow).
const LOG_LEAD := 0.45

## A fall over a log or a rock tosses her up at this speed (m/s), from the
## obstacle over it, at least this fast down the run, so that she lands
## beyond it (2026-12-08: a toss of 0.35 m, put past the log, looked as if
## she went through it; now some 1.4 m, with the hang time).
const TRIP_LIFT := 6.0
const TRIP_MIN_SPEED := 5.0

## The model of the falls (see [method _choose_fall]): an obstacle lower than
## this (metres) trips her; she is slow below and fast above these speeds
## (m/s); she catches an edge when she hits something with the skis turned
## further than this from the fall line (radians).
const LOW_OBSTACLE := 1.0
const FALL_SLOW := 9.0
const FALL_FAST := 16.0
const EDGE_CATCH := deg_to_rad(28.0)

## She trips over a log or a rock this far before its spot, at its near
## side, so that she falls in front of it and is tossed over it (2026-12-08:
## tripped at its spot, she was drawn behind it, as if she went through).
const TRIP_FACE := 0.6

## Spring boots turn a hop on the flat into a real jump.
const SPRING_HOP_LIFT := 6.5
const SPRING_FACTOR := 1.3

## How long each kind of fall lasts, up again, in seconds (tune).
const FALL_SECONDS: Array[float] = [2.0, 2.3, 2.8, 2.2]

## A fall to the side lasts this long; then the skier stands up past the
## obstacle at this speed (DESIGN.md, 6.3).
const TUMBLE_SECONDS := 2.0
const RESTART_SPEED := 4.0

## A crash throws the skier just past the obstacle, and she slides on down
## the snow in her tumble (2026-12-08: she stopped dead at it): at this share
## of her speed, at least and at most these speeds (m/s), slowing down this
## much a second (m/s²), drifting this share of it aside, away from what she
## hit (tune).
const SLIDE_KEEP := 0.6
const SLIDE_MIN := 3.0
const SLIDE_MAX := 9.0
const SLIDE_BRAKE := 5.0
const SLIDE_ASIDE := 0.25

## A fall into a stream ends this far past its middle, on the far bank (the
## water of slope.gdshader reaches about 2.3 m to either side).
const STREAM_BANK := 3.0

## After this many crashes within this many seconds, the next stretch gets
## wider gaps (without saying so).
const EASE_CRASHES := 3
const EASE_SECONDS := 20.0
const EASE_STRETCH := 200.0

## The things of the story up in the air float this high; a skier this much
## lower in the air reaches them.
const AIR_ITEM_HEIGHT := 1.6

const AIR_REACH := 0.9

## Pick-ups are taken this close; the magnet pulls from further.
const PICK_RADIUS := 1.4
const MAGNET_RADIUS := 6.0

## How long a booster lasts (tune), and how much wax speeds up.
const BOOSTER_SECONDS := 12.0
const WAX_FACTOR := 1.25
const EDGES_TURN := 1.35

## The ghost is sampled this often, in seconds.
const GHOST_STEP := 0.1

var track: Track = null
var abilities := Abilities.new()

## The animals which ski along with the skier, one after the other (none in
## the drills); [member buddy_joined] is the id of the one which just came.
var buddies: Buddy.Buddies = null
var buddy_joined := ""

## The skier's index (0: Leonie, 1: Leo).
var skier := 0

## In the quiet mode, no jumps are needed: every log jumps by itself, as
## every kicker always does (DESIGN.md, 6.4).
var quiet := false

var z := 0.0
var x := 0.0
var speed := 0.0
var heading := 0.0

## The height above the snow, and the speed upwards, in the air.
var height := 0.0
var lift := 0.0

## How much of the latest landing is left (1 at the touch-down, 0 when
## over), and how deep it bends the knees (0..1), for the view.
var landing := 0.0
var landing_depth := 0.0

## The steer and the tuck as last read, for the view.
var steer := 0.0
var tuck := 0.0

## The time since the start, in seconds of the game.
var time := 0.0

var tumbling := 0.0

## The side she falls to in a tumble, away from what she hit: -1 left, 1 right.
var tumble_side := 1.0

## How she falls in a tumble (DESIGN.md, 6.3), how long the tumble lasts, and
## how this fall differs a little from the others of its kind (-1..1).
var fall_kind := Fall.SIDE
var tumble_length := TUMBLE_SECONDS
var fall_variety := 0.0
var finished := false
var finish_time := 0.0

## The boosters which run, by kind, and the seconds left.
var boosters := {}

## The events of the last step (see the constants above).
var events: Array[String] = []

## The counts for the stars.
var items := 0
var jumps_made := 0
var jumps_missed := 0
var crashes := 0
var hearts := 0
var found_hidden := false

## The ghost of this run: the position every [constant GHOST_STEP] seconds.
var trace := PackedVector2Array()

## Whether the skier jumped over the last log on her own.
var _jump_wanted_until := -INF
var _airborne_jump := false
var _last_hit: RunThing = null
var _crash_times: Array[float] = []
var _ghost_clock := 0.0
var _jumps_done := {}


func _init(run_track: Track = null, skier_abilities: Abilities = null, index := 0) -> void:
    track = run_track
    skier = index
    if skier_abilities != null:
        abilities = skier_abilities
    if track != null:
        x = track.path_at(0.0)
        speed = track.base_speed * 0.6
        if track.mountain != null and not track.kind.begins_with("drill"):
            buddies = Buddy.Buddies.new(track.mountain)


func airborne() -> bool:
    return height > 0.0


func booster_left(kind: String) -> float:
    return float(boosters.get(kind, 0.0))


## Step the skier by [param dt] seconds of the game, with the [param steer_in]
## (-1 left to 1 right), the [param tuck_in] (0 to 1) and whether the player
## [param jumped] since the last step.
func step(dt: float, steer_in: float, tuck_in: float, jumped: bool) -> void:
    events.clear()
    if finished:
        speed = move_toward(speed, 0.0, 8.0 * dt)
        z += speed * dt
        return
    time += dt
    if buddies != null:
        buddy_joined = buddies.step(dt, track, z, x)
        if not buddy_joined.is_empty():
            events.append(BUDDY)
    steer = _dead_zone(clampf(steer_in, -1.0, 1.0))
    tuck = clampf(tuck_in, 0.0, 1.0)
    _run_boosters(dt)
    if tumbling > 0.0:
        tumbling -= dt
        _slide(dt)
        if airborne():
            lift -= gravity_at(lift) * dt
            height = maxf(0.0, height + lift * dt)
        if tumbling <= 0.0:
            _stand_up()
        _sample_ghost(dt)
        return
    if jumped:
        _on_jump()
    _move(dt)
    _sample_ghost(dt)
    if z >= track.length:
        finished = true
        finish_time = time
        events.append(FINISHED)


func _dead_zone(value: float) -> float:
    var zone := abilities.dead_zone()
    if absf(value) <= zone:
        return 0.0
    return signf(value) * (absf(value) - zone) / (1.0 - zone)


func _run_boosters(dt: float) -> void:
    for kind: String in boosters.keys():
        var left := float(boosters[kind]) - dt
        if left <= 0.0:
            boosters.erase(kind)
        else:
            boosters[kind] = left


## The speed the skier eases towards.
func target_speed() -> float:
    var slope := track.base_speed * track.slope_at(z)
    var tuck_gain := TUCK_GAIN * tuck * abilities.speed_factor()
    var target := slope * abilities.glide_factor() * (1.0 + tuck_gain)
    if booster_left("wax") > 0.0:
        target *= WAX_FACTOR
    if absf(x) > track.half_width:
        target *= DEEP_SNOW_SPEED
    return minf(target, top_speed())


func top_speed() -> float:
    var top := track.base_speed * TOP_SPEED * abilities.speed_factor()
    if booster_left("wax") > 0.0:
        top *= WAX_FACTOR
    return top


func _move(dt: float) -> void:
    var target := target_speed()
    var seconds := SPEED_UP_SECONDS / abilities.tuck_rate_factor()
    if target < speed:
        seconds = SLOW_DOWN_SECONDS
    speed += (target - speed) * (1.0 - exp(-dt / seconds))

    if not airborne():
        var rate := TURN_RATE * abilities.turn_rate_factor()
        rate /= 1.0 + speed / TURN_SPEED_HALF
        rate *= lerpf(1.0, TUCK_TURN, tuck)
        if booster_left("edges") > 0.0:
            rate *= EDGES_TURN
        var wanted := steer * MAX_HEADING
        var turned := clampf(wanted - heading, -rate * dt, rate * dt)
        heading += turned
        if booster_left("edges") <= 0.0:
            speed *= 1.0 - TURN_BLEED * abilities.turn_bleed_factor() * absf(turned)

    var z_before := z
    z += speed * cos(heading * DOWNHILL_HEADING) * dt
    x += speed * sin(heading) * dt
    if absf(x) > track.half_width:
        x -= signf(x) * DEEP_SNOW_PUSH * dt
    x = clampf(x, -track.half_width - WALL, track.half_width + WALL)

    landing = move_toward(landing, 0.0, dt / LANDING_SECONDS)
    if airborne():
        lift -= gravity_at(lift) * dt
        height += lift * dt
        if height <= 0.0:
            _land()
    _meet_things(z_before, z)


## The gravity at the upward speed [param up] (m/s): eased near the top of
## the arc, the hang time.
static func gravity_at(up: float) -> float:
    return GRAVITY * lerpf(HANG_GRAVITY, 1.0, smoothstep(0.0, HANG_SPEED, absf(up)))


func _land() -> void:
    landing = 1.0
    landing_depth = clampf(-lift / LANDING_FULL, 0.3, 1.0)
    height = 0.0
    lift = 0.0
    events.append(LANDED)
    # NOTE (mristin):
    # A landing across the fall line is a bad landing: it only slows.
    if _airborne_jump and absf(heading) > deg_to_rad(40.0):
        speed *= 1.0 - abilities.bad_landing_loss()
    _airborne_jump = false


## The player jumped: a jump in time for a log ahead waits for it; before a
## kicker it does nothing (the kicker launches her anyway, and a hop now
## would carry her over its lip); else the skier hops on the flat.
func _on_jump() -> void:
    if airborne():
        return
    var window := JUMP_BEFORE + abilities.jump_window_extra()
    for thing in track.things_between(z, z + speed * window + 0.1):
        if thing.jumpable() and absf(thing.x - x) <= thing.radius + SKIER_RADIUS + 1.5:
            if thing.kind == RunThing.Kind.LOG:
                _jump_wanted_until = time + window
            return
    var hop := HOP_LIFT
    if booster_left("springs") > 0.0:
        hop = SPRING_HOP_LIFT
    lift = hop * abilities.jump_factor()
    height = 0.001
    events.append(HOPPED)


func _take_off(thing: RunThing) -> void:
    var factor := abilities.jump_factor()
    if booster_left("springs") > 0.0:
        factor *= SPRING_FACTOR
    height = 0.001
    if thing.kind == RunThing.Kind.KICKER:
        lift = (KICKER_LIFT + KICKER_LIFT_PER_SPEED * speed) * factor
        height = maxf(height, ramp_at(thing, thing.z, x))
    else:
        lift = LOG_LIFT * factor
    _airborne_jump = true
    if thing.kind == RunThing.Kind.KICKER:
        events.append(JUMPED)
        return
    if not _jumps_done.has(thing):
        _jumps_done[thing] = true
        jumps_made += 1
        events.append(JUMPED)


## The half width of the ramp of a [param kicker], [param t] of the way up
## from its foot (0) to its lip (1).
static func ramp_half_width(kicker: RunThing, t: float) -> float:
    return kicker.radius * (1.15 - 0.25 * t)


## How high the ramp stands across it, at [param u] (-1 and 1 at its edges):
## a share of its height in the middle, rounding off to 0 at the edges.
static func ramp_shoulder(u: float) -> float:
    var a := absf(u)
    if a <= 0.55:
        return 1.0
    if a >= 1.0:
        return 0.0
    return 0.5 + 0.5 * cos(PI * (a - 0.55) / 0.45)


## How high the ramp of the [param kicker] stands at [param at_z],
## [param at_x]: a concave curve up to [constant KICKER_LIP] at its lip; 0
## off the ramp.
static func ramp_at(kicker: RunThing, at_z: float, at_x: float) -> float:
    var t := 1.0 - (kicker.z - at_z) / KICKER_LENGTH
    if t < 0.0 or t > 1.0:
        return 0.0
    var u := (at_x - kicker.x) / ramp_half_width(kicker, t)
    return KICKER_LIP * t * t * ramp_shoulder(u)


## How high the snow under the skier stands above the slope: on the ramp of
## a kicker, its height there; else 0.
func ground_lift() -> float:
    if airborne():
        return 0.0
    for thing in track.things_between(z, z + KICKER_LENGTH):
        if thing.kind == RunThing.Kind.KICKER:
            return ramp_at(thing, z, x)
    return 0.0


## Meet what lies between [param z_from] and [param z_to]: the jumps, the
## things to pick up and the obstacles.
func _meet_things(z_from: float, z_to: float) -> void:
    var pull := MAGNET_RADIUS if booster_left("magnet") > 0.0 else PICK_RADIUS
    for thing in track.things_between(z_from - pull, z_to + pull):
        if thing.pickable() and not thing.taken:
            if absf(thing.x - x) <= pull and absf(thing.z - z) <= pull:
                var high := thing.kind == RunThing.Kind.ITEM and thing.height > 0.0
                if not high or height >= thing.height - AIR_REACH:
                    _pick(thing)

    # A jump wanted for a log ahead takes off a little before it.
    if not airborne() and (time <= _jump_wanted_until or quiet):
        for thing in track.things_between(z_to, z_to + speed * LOG_LEAD):
            if thing.kind != RunThing.Kind.LOG or _jumps_done.has(thing):
                continue
            if absf(x - thing.x) <= thing.radius + SKIER_RADIUS:
                _jump_wanted_until = -INF
                _take_off(thing)
                break

    # A log without a jump, or a rock in the way, trips her at its near side.
    if not airborne():
        for thing in track.things_between(z_from + TRIP_FACE, z_to + TRIP_FACE):
            if absf(x - thing.x) > thing.radius + SKIER_RADIUS or thing == _last_hit:
                continue
            if thing.kind == RunThing.Kind.LOG and not _jumps_done.has(thing):
                if time > _jump_wanted_until and not quiet:
                    _miss_jump(thing)
                    return
            elif thing.kind == RunThing.Kind.ROCK and thing.solid:
                _hit(thing)
                return

    for thing in track.things_between(z_from, z_to):
        match thing.kind:
            RunThing.Kind.KICKER:
                # A kicker launches the skier by itself: no jump needed.
                if absf(x - thing.x) <= thing.radius + SKIER_RADIUS and not airborne():
                    _take_off(thing)
            RunThing.Kind.STREAM:
                # NOTE (mristin):
                # The stream runs across the whole run (the slope shader paints
                # it from wall to wall): on the snow, she falls in, as at a log
                # (2026-12-08: she skied over it as if it were snow); only a
                # jump off the kicker before it flies her over.
                if not airborne() and thing != _last_hit:
                    _hit(thing)
                    events.append(FELL_IN_STREAM)
                    return
            RunThing.Kind.LOG:
                if absf(x - thing.x) > thing.radius + SKIER_RADIUS:
                    if not _jumps_done.has(thing):
                        _jumps_done[thing] = false
                        jumps_missed += 1
                    continue
                if airborne() and _jumps_done.get(thing, false):
                    continue
                if airborne() and height > thing.height:
                    if not _jumps_done.has(thing):
                        _jumps_done[thing] = false
                        jumps_missed += 1
                    continue
                if time <= _jump_wanted_until or quiet:
                    _jump_wanted_until = -INF
                    _take_off(thing)
                else:
                    _miss_jump(thing)
                    if not airborne():
                        return
            _:
                if thing.solid and thing != _last_hit and height < thing.height:
                    if absf(x - thing.x) < thing.radius + SKIER_RADIUS:
                        _hit(thing)
                        return


func _miss_jump(thing: RunThing) -> void:
    if _jumps_done.has(thing):
        return
    _jumps_done[thing] = false
    jumps_missed += 1
    # NOTE (mristin):
    # A log without a jump is a fall, as a rock (2026-12-08: a stumble, which
    # only slowed her, looked as if she skied through the log). She falls the
    # moment she reaches the log, never through it, and slides on past it.
    if thing.kind == RunThing.Kind.LOG and not airborne():
        _hit(thing)
        events.append(MISSED_LOG)


func _pick(thing: RunThing) -> void:
    thing.taken = true
    match thing.kind:
        RunThing.Kind.BOOSTER:
            boosters[thing.what] = BOOSTER_SECONDS
            events.append(BOOSTER)
        RunThing.Kind.ITEM:
            items += 1
            events.append(ITEM)
        RunThing.Kind.HEART:
            hearts += 1
            events.append(HEART)
        RunThing.Kind.HIDDEN:
            found_hidden = true
            events.append(HIDDEN)


func _hit(thing: RunThing) -> void:
    _last_hit = thing
    # NOTE (mristin):
    # A wild animal knocks her over, as a tree (2026-12-08: a bump, which
    # only slowed her, looked as if she skied through it); it leaps aside.
    var animal := thing.kind == RunThing.Kind.ANIMAL
    if animal:
        thing.animal_state = RunThing.AnimalState.LEAPING
        thing.solid = false
    if booster_left("mitten") > 0.0:
        boosters.erase("mitten")
        speed *= 0.6
        var away := signf(x - thing.x)
        if away == 0.0:
            away = 1.0
        if thing.kind == RunThing.Kind.STREAM:
            z = thing.z + STREAM_BANK
        else:
            x = thing.x + away * (thing.radius + SKIER_RADIUS + 0.4)
        events.append(BOUNCED)
        if animal:
            events.append(ANIMAL_BUMPED)
        return
    crashes += 1
    events.append(CRASHED)
    var trip := _choose_fall(thing)
    speed = clampf(speed * SLIDE_KEEP, SLIDE_MIN, SLIDE_MAX)
    height = 0.0
    lift = 0.0
    heading = 0.0
    if animal:
        events.append(ANIMAL_BUMPED)
    var z_hit := z
    _crash_times.append(time)
    while not _crash_times.is_empty() and time - _crash_times[0] > EASE_SECONDS:
        _crash_times.pop_front()
    if _crash_times.size() >= EASE_CRASHES:
        _ease_ahead()
        _crash_times.clear()
    # NOTE (mristin):
    # Never back up the slope: a long frame may carry her past the spot of
    # the obstacle, and putting her back pulls the camera backwards
    # (2026-12-08, with a late jump at the logs).
    z = maxf(
        z, thing.z + (STREAM_BANK if thing.kind == RunThing.Kind.STREAM else SKIER_RADIUS + 0.2)
    )
    # Tripped, she is tossed up from where she hit it (not past it), flies
    # over it and lands beyond.
    if trip > 0.0:
        if thing.kind != RunThing.Kind.STREAM:
            z = z_hit
        height = 0.001
        lift = trip
        speed = maxf(speed, TRIP_MIN_SPEED)
    tumbling = tumble_length


## Choose how she falls from what she hit and how (DESIGN.md, 6.3): the
## kind of fall, the side, how long it lasts and how it varies. Return the
## speed (m/s) she is tossed up at, tripped over something low, else 0.
##
## NOTE (mristin):
## A model of the falls (2026-12-08: the falls were picked at random, not by
## what she hit). Something low at her feet (a log, a low rock, a small
## animal) stops the skis while the body flies on: she is thrown forward,
## rolling over her shoulders when fast or when it caught one ski (a rock,
## an animal), landing on her tummy when slow over a log (both skis at
## once), twisted over a shoulder when she caught it off its middle. Something tall
## (a tree, a big rock, a tall animal) stops the body: head on, it throws her
## back onto her bottom; glancing, it spins her onto her side, away from it.
## Carving hard into anything, she catches an edge and falls onto her side,
## to the outside of the turn. At a stream the skis dig into the bank and she
## lurches onto her tummy.
func _choose_fall(thing: RunThing) -> float:
    var fast := clampf((speed - FALL_SLOW) / (FALL_FAST - FALL_SLOW), 0.0, 1.0)
    # How far off the middle of the obstacle she hit it: 0 in the middle, 1 at
    # its edge. A log is hit across its whole length.
    var off := 0.0
    if thing.kind != RunThing.Kind.LOG and thing.kind != RunThing.Kind.STREAM:
        off = clampf(absf(x - thing.x) / (thing.radius + SKIER_RADIUS), 0.0, 1.0)
    tumble_side = 1.0 if x >= thing.x else -1.0
    # A little of chance on top, by the place of the obstacle.
    var chance := float(absi(hash(Vector2(thing.z, thing.x))) % 1000) / 1000.0
    var low := thing.height < LOW_OBSTACLE
    var trip := 0.0
    if thing.kind == RunThing.Kind.STREAM:
        fall_kind = Fall.BELLY
        trip = TRIP_LIFT * 0.6
    elif absf(heading) > EDGE_CATCH:
        fall_kind = Fall.SIDE
        tumble_side = signf(heading)
    elif low:
        # A log stops both skis at once: she flies straight on, onto her
        # tummy unless fast. A rock or an animal catches one ski and turns
        # her over that shoulder, into the roll.
        var turned := 0.0 if thing.kind == RunThing.Kind.LOG else 0.35
        var rolling := fast + turned + 0.6 * (chance - 0.5)
        fall_kind = Fall.ROLL if rolling > 0.5 else Fall.BELLY
        trip = lerpf(TRIP_LIFT * 0.75, TRIP_LIFT, fast)
        if fall_kind == Fall.ROLL:
            # Rolling, she dives low into the snow, not high over it.
            trip = lerpf(TRIP_LIFT * 0.6, TRIP_LIFT * 0.75, fast)
    elif off + 0.3 * (chance - 0.5) < 0.45:
        fall_kind = Fall.BACK
    else:
        fall_kind = Fall.SIDE
    # Off the middle, she twists further over the shoulder on the free side.
    fall_variety = clampf(2.0 * off - 1.0 + 0.4 * (chance - 0.5), -1.0, 1.0)
    tumble_length = FALL_SECONDS[fall_kind] * lerpf(0.9, 1.15, fast)
    return trip


## Slide on down the snow in a tumble, slowing down, until she stops or
## something solid stands in the way.
func _slide(dt: float) -> void:
    speed = move_toward(speed, 0.0, SLIDE_BRAKE * dt)
    if speed <= 0.0:
        return
    var dz := speed * dt
    var dx := tumble_side * speed * SLIDE_ASIDE * dt
    for thing in track.things_between(z, z + dz + SKIER_RADIUS):
        if thing == _last_hit or height > thing.height:
            continue
        if thing.solid and absf(thing.x - (x + dx)) < thing.radius + SKIER_RADIUS:
            speed = 0.0
            return
    z += dz
    x = clampf(x + dx, -track.half_width - WALL, track.half_width + WALL)


## Stand up past the obstacle, with the way ahead clear.
func _stand_up() -> void:
    tumbling = 0.0
    speed = RESTART_SPEED
    var path_x := track.path_at(z)
    if not _clear_at(x):
        x = path_x
        for step_x: float in [0.0, -1.0, 1.0, -2.0, 2.0, -3.0, 3.0]:
            if _clear_at(path_x + step_x):
                x = path_x + step_x
                break


func _clear_at(at_x: float) -> bool:
    for thing in track.things_between(z - 1.0, z + 12.0):
        if thing.solid and absf(thing.x - at_x) < thing.radius + SKIER_RADIUS + 0.5:
            return false
    return true


## Leave out every other solid thing on the next stretch.
func _ease_ahead() -> void:
    var leave := false
    for thing in track.things_between(z, z + EASE_STRETCH):
        if thing.solid and thing.kind != RunThing.Kind.ANIMAL:
            if leave and absf(thing.x) < track.half_width + 1.0:
                thing.removed = true
            leave = not leave


func _sample_ghost(dt: float) -> void:
    _ghost_clock -= dt
    if _ghost_clock <= 0.0:
        _ghost_clock += GHOST_STEP
        trace.append(Vector2(z, x))


## How many jumps the player has to make: the logs (the kickers launch the
## skier by themselves).
func jump_count() -> int:
    return track.count(RunThing.Kind.LOG)


## The stars of the run (DESIGN.md, 7.3): one for the bottom, one for the
## goal, one for few crashes.
func stars() -> int:
    if not finished:
        return 0
    var earned := 1
    if goal_reached():
        earned += 1
    if crashes <= 2:
        earned += 1
    return earned


## Whether the goal of the level is reached: most of the things of the
## story.
func goal_reached() -> bool:
    var total := track.count(RunThing.Kind.ITEM)
    if total == 0:
        return true
    return float(items) >= 0.75 * total


## Where the ghost of the [param trace] is after [param seconds].
static func ghost_at(ghost: PackedVector2Array, seconds: float) -> Vector2:
    if ghost.is_empty():
        return Vector2(-INF, 0.0)
    var position := seconds / GHOST_STEP
    var i := int(floor(position))
    if i >= ghost.size() - 1:
        return ghost[ghost.size() - 1]
    return ghost[i].lerp(ghost[i + 1], position - i)
