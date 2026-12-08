class_name Buddy
extends RefCounted

## An animal of the mountain which skis along with a skier for a while
## (DESIGN.md, 6.3): it comes from behind, skis beside her, hops over the logs,
## steers around the trees and the rocks, waves, and speeds off ahead; then
## the next animal of the mountain comes. Birds fly along instead. A buddy is
## only company: it hits nothing and nothing hits it.
##
## [method step] follows the skier; [member Buddies] picks the animals.

enum State { COMING, ALONG, LEAVING, AWAY }

## A buddy skis this long beside the skier, in seconds (tune).
const ALONG_SECONDS := 16.0

## It comes from this far behind the skier, out of the view, and leaves
## until this far ahead.
const FROM_BEHIND := -9.0
const GONE_AHEAD := 70.0

## Beside the skier, it keeps this far ahead (so that she sees it) and this
## far to the side, in metres.
const LEAD := 4.5
const SIDE := 2.8

## A hop over a jump lasts this long and goes this high; it takes off half
## the hop before the jump, so that it is at the top over a log (2026-12-08:
## it took off at the log and skied through it).
const HOP_SECONDS := 0.9
const HOP_HEIGHT := 1.6

## It steers around the trees and the rocks this far ahead, keeping this
## much room beside their foot, in metres (2026-12-08: it skied through them).
const LOOK_AHEAD := 10.0
const ROOM := 0.7

## It carves turns across its line, this far to each side in metres, at
## this pace (radians a second).
const WEAVE := 1.5
const WEAVE_PACE := 2.2

## It turns its face to the way it goes once it goes across this fast, in
## metres a second.
const FACE_SPEED := 0.4

## Birds fly this high.
const FLIGHT_HEIGHT := 2.4

## The id of the animal (see [AnimalLooks]).
var what := ""
var flies := false
var state := State.COMING

## Where it is: down the run, across it, and above the snow, in metres.
var z := 0.0
var x := 0.0
var height := 0.0

## How it leans into the turns, in [-1, 1].
var lean := 0.0

## Whether it waves (when it leaves).
var waving := false

## The side of the skier it skis on: -1 left, 1 right.
var side := 1.0

## The way it faces, across: -1 left, 1 right; it turns with its turns.
var facing := 1.0

var _lead := FROM_BEHIND
var _time := 0.0
var _hop := 0.0
var _last_z := 0.0


func _init(id: String, on_side: float) -> void:
    what = id
    flies = AnimalLooks.flies_along(id)
    side = on_side
    facing = -on_side


func visible() -> bool:
    return state != State.AWAY


## Follow the skier at [param skier_z], [param skier_x] on the [param track].
func step(dt: float, track: Track, skier_z: float, skier_x: float) -> void:
    if state == State.AWAY:
        return
    _time += dt
    match state:
        State.COMING:
            _lead = minf(LEAD, _lead + 4.0 * dt)
            if _lead >= LEAD:
                state = State.ALONG
                _time = 0.0
        State.ALONG:
            _lead = LEAD + 1.5 * sin(_time * 0.7)
            if _time >= ALONG_SECONDS:
                state = State.LEAVING
                waving = true
        State.LEAVING:
            _lead += (3.0 + _lead * 0.4) * dt
            if _lead > GONE_AHEAD:
                state = State.AWAY
                return
    _last_z = z
    z = skier_z + _lead
    # NOTE (mristin):
    # It skis beside the skier, carving turns to the left and the right, and
    # stays on the run.
    var line := skier_x if state != State.LEAVING else track.path_at(z)
    # Pressed against the edge, it changes to the side of the skier with room.
    var room := track.half_width - 0.5 - WEAVE
    if absf(line + side * SIDE) > room and absf(line - side * SIDE) <= room:
        side = -side
    var wanted := line + side * SIDE + WEAVE * sin(_time * WEAVE_PACE)
    wanted = clampf(wanted, -track.half_width + 0.5, track.half_width - 0.5)
    if not flies:
        wanted = _around_obstacles(track, wanted)
    var before := x
    x = lerpf(x, wanted, minf(1.0, 3.0 * dt))
    var across := (x - before) / maxf(dt, 0.001)
    lean = clampf(across * 0.4, -1.0, 1.0)
    if absf(across) > FACE_SPEED:
        facing = signf(across)
    if flies:
        height = FLIGHT_HEIGHT + 0.3 * sin(_time * 2.2)
        return
    if _hop <= 0.0:
        var speed := maxf(0.0, z - _last_z) / maxf(dt, 0.001)
        var lead := speed * HOP_SECONDS * 0.5
        for thing in track.things_between(_last_z + lead, z + lead):
            if thing.jumpable() and absf(thing.x - x) <= thing.radius + 1.0:
                _hop = HOP_SECONDS
                break
    if _hop > 0.0:
        _hop = maxf(0.0, _hop - dt)
        height = HOP_HEIGHT * sin(PI * (1.0 - _hop / HOP_SECONDS))
    else:
        height = 0.0


## The line across near [param wanted] which keeps clear of the trees and
## the rocks ahead: around each one in the way, to the side the line is
## already on.
func _around_obstacles(track: Track, wanted: float) -> float:
    var line := wanted
    for thing in track.things_between(z - 1.0, z + LOOK_AHEAD):
        if thing.kind != RunThing.Kind.TREE and thing.kind != RunThing.Kind.ROCK:
            continue
        var clear := thing.radius + ROOM
        if absf(line - thing.x) >= clear:
            continue
        var away := signf(line - thing.x)
        if away == 0.0:
            away = side
        var there := thing.x + away * clear
        if absf(there) > track.half_width - 0.5:
            there = thing.x - away * clear
        line = there
    return line


## Which animal skis along next with a skier, and when.
class Buddies:
    extends RefCounted

    ## The pause between two buddies, in seconds (tune).
    const PAUSE_SECONDS := 8.0

    ## The first buddy comes after this many seconds.
    const FIRST_SECONDS := 6.0

    var current: Buddy = null
    var _ids: Array[String] = []
    var _next := 0
    var _wait := FIRST_SECONDS
    var _side := 1.0

    ## The friend of the [param mountain] first, then its animals, in turn.
    func _init(mountain: Mountain) -> void:
        if AnimalLooks.has(mountain.friend):
            _ids.append(mountain.friend)
        for id in mountain.animals:
            if AnimalLooks.has(id) and not id in _ids:
                _ids.append(id)

    ## Step the buddy; return the id of an animal which just joined, or "".
    func step(dt: float, track: Track, skier_z: float, skier_x: float) -> String:
        if _ids.is_empty():
            return ""
        if current != null and current.visible():
            current.step(dt, track, skier_z, skier_x)
            return ""
        _wait -= dt
        if _wait > 0.0 or skier_z > track.length - 80.0:
            return ""
        _wait = PAUSE_SECONDS
        _side = -_side
        current = Buddy.new(_ids[_next % _ids.size()], _side)
        _next += 1
        current.z = skier_z + Buddy.FROM_BEHIND
        current.x = clampf(
            skier_x + _side * Buddy.SIDE, -track.half_width + 0.5, track.half_width - 0.5
        )
        current.step(dt, track, skier_z, skier_x)
        return current.what
