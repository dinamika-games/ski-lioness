class_name SkiRun
extends RefCounted

## One skier on a [Track]: the position, the heading, the speed and the height
## from the steer, the tuck and the jumps, scaled by the skier's abilities and
## the boosters; the hits, the tumbles, the jumps, the things of the story and
## the others picked up, and the snow cloud (DESIGN.md, section 6). Plain rules without drawing,
## stepped by [method step], so that the bots play them headless.

## What happened in a step, for the view and the sounds (see [member events]).
const ITEM := "item"
const JUMPED := "jumped"
const HOPPED := "hopped"
const LANDED := "landed"
const STUMBLED := "stumbled"
const CRASHED := "crashed"
const BOUNCED := "bounced"
const BOOSTER := "booster"
const HEART := "heart"
const HIDDEN := "hidden"
const CLOUD_CAUGHT := "cloud_caught"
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

## A jump of the player counts for a log if seen this long before the skier
## reaches it, or this long after (DESIGN.md, 6.4; tune). A kicker needs no
## jump: it launches the skier by itself.
const JUMP_BEFORE := 1.2
const JUMP_AFTER := 0.3

## The upward speeds of the jumps, in m/s: off a kicker (plus a share of the
## speed), over a log, and a hop on the flat.
const KICKER_LIFT := 3.6
const KICKER_LIFT_PER_SPEED := 0.17
const LOG_LIFT := 3.4
const HOP_LIFT := 1.8

## Spring boots turn a hop on the flat into a real jump.
const SPRING_HOP_LIFT := 4.2
const SPRING_FACTOR := 1.3

## A stumble over a log keeps this share of the speed.
const STUMBLE_KEEP := 0.5

## A tumble lasts this long; then the skier stands up past the obstacle at
## this speed (DESIGN.md, 6.3).
const TUMBLE_SECONDS := 2.0
const RESTART_SPEED := 4.0

## A stumble over a log lasts this long.
const STUMBLE_SECONDS := 0.8

## After this many crashes within this many seconds, the next stretch gets
## wider gaps (without saying so).
const EASE_CRASHES := 3
const EASE_SECONDS := 20.0
const EASE_STRETCH := 200.0

## The things of the story up in the air float this high; a skier this much
## lower in the air reaches them.
const AIR_ITEM_HEIGHT := 1.6

## A skier who bumps into an animal keeps this share of her speed; the
## animal leaps aside (no crash: the animals are friends).
const ANIMAL_BUMP_KEEP := 0.6
const AIR_REACH := 0.9

## Pick-ups are taken this close; the magnet pulls from further.
const PICK_RADIUS := 1.4
const MAGNET_RADIUS := 6.0

## How long a booster lasts (tune), and how much wax speeds up.
const BOOSTER_SECONDS := 12.0
const WAX_FACTOR := 1.25
const EDGES_TURN := 1.35

## The snow cloud rolls at this share of the speed of a skier who tucks on
## the open stretches; when it catches her, it falls back this far.
const CLOUD_SHARE := 0.82
const CLOUD_FALL_BACK := 60.0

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

## The steer and the tuck as last read, for the view.
var steer := 0.0
var tuck := 0.0

## The time since the start, in seconds of the game.
var time := 0.0

var tumbling := 0.0
var stumbling := 0.0

## The side she falls to in a tumble, away from what she hit: -1 left, 1 right.
var tumble_side := 1.0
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
var cloud_caught := 0

## The snow cloud behind the skier (only in the level of the snow cloud).
var cloud_z := -INF

## The ghost of this run: the position every [constant GHOST_STEP] seconds.
var trace := PackedVector2Array()

## Whether the skier jumped over the last log on her own.
var _jump_wanted_until := -INF
var _passed_jumpable: RunThing = null
var _passed_at := -INF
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
        if track.kind == Track.CLOUD:
            cloud_z = track.cloud_start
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
        speed = 0.0
        _roll_cloud(dt)
        if tumbling <= 0.0:
            _stand_up()
        _sample_ghost(dt)
        return
    stumbling = maxf(0.0, stumbling - dt)
    if jumped:
        _on_jump()
    _move(dt)
    _roll_cloud(dt)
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
    if stumbling > 0.0:
        target *= STUMBLE_KEEP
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

    if airborne():
        lift -= GRAVITY * dt
        height += lift * dt
        if height <= 0.0:
            _land()
    _meet_things(z_before, z)


func _land() -> void:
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
    # Late, just after a log: take off now.
    if _passed_jumpable != null and time - _passed_at <= JUMP_AFTER:
        _take_off(_passed_jumpable)
        _passed_jumpable = null
        return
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
    if thing.kind == RunThing.Kind.KICKER:
        lift = (KICKER_LIFT + KICKER_LIFT_PER_SPEED * speed) * factor
    else:
        lift = LOG_LIFT * factor
    height = 0.001
    _airborne_jump = true
    if thing.kind == RunThing.Kind.KICKER:
        events.append(JUMPED)
        return
    if not _jumps_done.has(thing):
        _jumps_done[thing] = true
        jumps_made += 1
        events.append(JUMPED)


## Meet what lies between [param z_from] and [param z_to]: the jumps, the
## things to pick up and the obstacles.
func _meet_things(z_from: float, z_to: float) -> void:
    # A late jump comes too late after this.
    if _passed_jumpable != null and time - _passed_at > JUMP_AFTER:
        _miss_jump(_passed_jumpable)
        _passed_jumpable = null

    var pull := MAGNET_RADIUS if booster_left("magnet") > 0.0 else PICK_RADIUS
    for thing in track.things_between(z_from - pull, z_to + pull):
        if thing.pickable() and not thing.taken:
            if absf(thing.x - x) <= pull and absf(thing.z - z) <= pull:
                var high := thing.kind == RunThing.Kind.ITEM and thing.height > 0.0
                if not high or height >= thing.height - AIR_REACH:
                    _pick(thing)

    for thing in track.things_between(z_from, z_to):
        match thing.kind:
            RunThing.Kind.KICKER:
                # A kicker launches the skier by itself: no jump needed.
                if absf(x - thing.x) <= thing.radius + SKIER_RADIUS and not airborne():
                    _take_off(thing)
            RunThing.Kind.LOG:
                if absf(x - thing.x) > thing.radius + SKIER_RADIUS:
                    if not _jumps_done.has(thing):
                        _jumps_done[thing] = false
                        jumps_missed += 1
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
                    _passed_jumpable = thing
                    _passed_at = time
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
    if thing.kind == RunThing.Kind.LOG and not airborne():
        stumbling = STUMBLE_SECONDS
        speed *= STUMBLE_KEEP
        events.append(STUMBLED)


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
    if thing.kind == RunThing.Kind.ANIMAL:
        speed *= ANIMAL_BUMP_KEEP
        thing.animal_state = RunThing.AnimalState.LEAPING
        thing.solid = false
        events.append(ANIMAL_BUMPED)
        return
    if booster_left("mitten") > 0.0:
        boosters.erase("mitten")
        speed *= 0.6
        var away := signf(x - thing.x)
        if away == 0.0:
            away = 1.0
        x = thing.x + away * (thing.radius + SKIER_RADIUS + 0.4)
        events.append(BOUNCED)
        return
    crashes += 1
    events.append(CRASHED)
    tumbling = TUMBLE_SECONDS
    tumble_side = 1.0 if x >= thing.x else -1.0
    speed = 0.0
    height = 0.0
    lift = 0.0
    heading = 0.0
    _crash_times.append(time)
    while not _crash_times.is_empty() and time - _crash_times[0] > EASE_SECONDS:
        _crash_times.pop_front()
    if _crash_times.size() >= EASE_CRASHES:
        _ease_ahead()
        _crash_times.clear()
    z = thing.z + thing.radius + 1.5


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


func _roll_cloud(dt: float) -> void:
    if cloud_z == -INF:
        return
    # NOTE (mristin):
    # The cloud rolls as a skier who tucks on the open stretches and stands
    # elsewhere, only a little slower.
    var at := maxf(cloud_z, 0.0)
    var tucker := track.base_speed * track.slope_at(at)
    if track.open_at(at):
        tucker *= 1.0 + TUCK_GAIN
    tucker = minf(tucker, track.base_speed * TOP_SPEED)
    cloud_z += tucker * CLOUD_SHARE * dt
    if cloud_z >= z - 1.0 and not finished:
        cloud_caught += 1
        events.append(CLOUD_CAUGHT)
        cloud_z = z - CLOUD_FALL_BACK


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
## story, or, in the snow cloud, the bottom ahead of it.
func goal_reached() -> bool:
    if track.kind == Track.CLOUD:
        return cloud_caught == 0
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
