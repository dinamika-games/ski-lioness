class_name Track
extends RefCounted

## The run of a level, as the rules know it: cut into segments of
## [constant SEGMENT] metres down the run, each with its curve, its slope and
## its height, and the things on it (see [RunThing]), sorted by their distance
## down the run. The view draws the same segments in 2.5D (DESIGN.md, 6.1).

const SEGMENT := 2.0

## The kinds of levels and drills.
const WARM_UP := "warm_up"
const SLALOM := "slalom"
const JUMPS := "jumps"
const FOG := "fog"
const SUMMIT := "summit"
const FREE := "free"
const HOME := "home"
const DRILL_SPEED := "drill_speed"
const DRILL_TURNS := "drill_turns"
const DRILL_JUMPS := "drill_jumps"

## The kinds of the five levels of a mountain, in order (DESIGN.md, 7.2).
const LEVELS: Array[String] = [WARM_UP, SLALOM, JUMPS, FOG, SUMMIT]

## The fog thickens over this many metres into a patch (see [method fog_at]).
const FOG_EDGE := 25.0

## A skier sees an animal start to look across when this far, and to walk.
const ANIMAL_LOOKS_AT := 75.0
const ANIMAL_WALKS_AT := 60.0

## An animal walks this fast across the run, in metres a second.
const ANIMAL_SPEED := 1.6

## An animal freezes when a skier is this many seconds away.
const ANIMAL_FREEZES_SECONDS := 1.5

## A bumped animal leaps aside this fast, in metres a second.
const ANIMAL_LEAP_SPEED := 7.0

var kind := WARM_UP
var mountain: Mountain = null

## The level of the mountain, from 1 to 5 (0 for the free ride and the drills).
var level := 0

## The length of the run, from the start to the finish line, in metres.
var length := 600.0

## Half the width of the groomed run; beyond it the snow is deep and soft.
var half_width := 11.0

## The speed down the run of a skier who stands, on a slope of 1, in m/s.
var base_speed := 10.5

## Per segment: the curve (-1 to 1, to the right positive), the slope (a
## factor of the base speed), the height of the snow (in metres, for the
## view), and the middle of the free path (for the bots and the checks).
var curves := PackedFloat32Array()
var slopes := PackedFloat32Array()
var heights := PackedFloat32Array()
var path := PackedFloat32Array()

## Per segment: whether the stretch is open (a good place for a tuck).
var open := PackedByteArray()

## The things on the run, sorted by [member RunThing.z].
var things: Array[RunThing] = []

## The animals, also in [member things], which the track moves.
var animals: Array[RunThing] = []

## The patches of fog of the level in the fog (DESIGN.md, 7.2), each from z
## (x) to z (y), in metres; the fog thickens and thins over
## [constant FOG_EDGE] metres at either end.
var fog_banks: Array[Vector2] = []

## For the drill of speed: where the flags start, at which the skier stands up.
var flags_from := 0.0


func segment_count() -> int:
    return curves.size()


func segment_at(z: float) -> int:
    return clampi(int(floor(z / SEGMENT)), 0, maxi(0, curves.size() - 1))


func curve_at(z: float) -> float:
    return _sample(curves, z)


func slope_at(z: float) -> float:
    return _sample(slopes, z)


func height_at(z: float) -> float:
    return _sample(heights, z)


func path_at(z: float) -> float:
    return _sample(path, z)


## How thick the fog is at [param z]: 0 clear, 1 in the middle of a patch.
func fog_at(z: float) -> float:
    var thick := 0.0
    for bank in fog_banks:
        var inside := minf(z - bank.x, bank.y - z)
        thick = maxf(thick, smoothstep(0.0, FOG_EDGE, inside))
    return thick


func open_at(z: float) -> bool:
    if open.is_empty():
        return false
    return open[segment_at(z)] != 0


func _sample(values: PackedFloat32Array, z: float) -> float:
    if values.is_empty():
        return 0.0
    var position := clampf(z / SEGMENT, 0.0, values.size() - 1.0)
    var i := int(floor(position))
    var j := mini(i + 1, values.size() - 1)
    return lerpf(values[i], values[j], position - i)


## The things with [param z_from] <= z < [param z_to], in the order down the run.
func things_between(z_from: float, z_to: float) -> Array[RunThing]:
    var found: Array[RunThing] = []
    var i := _first_at(z_from)
    while i < things.size() and things[i].z < z_to:
        if not things[i].removed:
            found.append(things[i])
        i += 1
    return found


## The index of the first thing at or after [param z] (binary search).
func _first_at(z: float) -> int:
    var low := 0
    var high := things.size()
    while low < high:
        var middle := (low + high) / 2
        if things[middle].z < z:
            low = middle + 1
        else:
            high = middle
    return low


## Add a thing; call [method sort] when all are added.
func add(thing: RunThing) -> RunThing:
    things.append(thing)
    if thing.kind == RunThing.Kind.ANIMAL:
        animals.append(thing)
    return thing


func sort() -> void:
    things.sort_custom(func(a: RunThing, b: RunThing) -> bool: return a.z < b.z)


## Count the things of the [param thing_kind].
func count(thing_kind: RunThing.Kind) -> int:
    var counted := 0
    for thing in things:
        if thing.kind == thing_kind and not thing.removed:
            counted += 1
    return counted


## Move the animals: each looks across when the nearest skier comes close,
## walks across slowly, and freezes when a skier is about to reach it, so a
## skier who steers around it always gets by (DESIGN.md, 6.3).
func step_animals(dt: float, skier_z: Array[float], skier_speed: Array[float]) -> void:
    for animal in animals:
        if animal.removed or animal.animal_state == RunThing.AnimalState.GONE:
            continue
        var nearest := INF
        var seconds := INF
        for k in skier_z.size():
            var ahead := animal.z - skier_z[k]
            if ahead < -5.0:
                continue
            nearest = minf(nearest, ahead)
            seconds = minf(seconds, ahead / maxf(skier_speed[k], 1.0))
        if animal.animal_state == RunThing.AnimalState.LEAPING:
            var away := signf(animal.to_x - animal.from_x)
            animal.x += away * ANIMAL_LEAP_SPEED * dt
            if (animal.to_x - animal.x) * away <= 0.0:
                animal.animal_state = RunThing.AnimalState.GONE
            animal.solid = false
            continue
        if nearest == INF:
            if animal.animal_state == RunThing.AnimalState.WALKING:
                animal.animal_state = RunThing.AnimalState.GONE
            continue
        match animal.animal_state:
            RunThing.AnimalState.WAITING:
                if nearest < ANIMAL_LOOKS_AT:
                    animal.animal_state = RunThing.AnimalState.LOOKING
            RunThing.AnimalState.LOOKING:
                if nearest < ANIMAL_WALKS_AT:
                    animal.animal_state = RunThing.AnimalState.WALKING
            RunThing.AnimalState.WALKING:
                if seconds < ANIMAL_FREEZES_SECONDS:
                    animal.animal_state = RunThing.AnimalState.FROZEN
                else:
                    var direction := signf(animal.to_x - animal.from_x)
                    animal.x += direction * ANIMAL_SPEED * dt
                    if (animal.to_x - animal.x) * direction <= 0.0:
                        animal.x = animal.to_x
                        animal.animal_state = RunThing.AnimalState.GONE
        animal.solid = (
            animal.animal_state != RunThing.AnimalState.GONE and absf(animal.x) < half_width + 3.0
        )


## Check the level: a free path through every stretch (no solid thing on it),
## and a free run-up before every jump. Return the problems.
func check() -> Array[String]:
    var problems: Array[String] = []
    if curves.size() != slopes.size() or curves.size() != heights.size():
        problems.append("the segments differ in length")
    if length > (curves.size() - 1) * SEGMENT:
        problems.append("the run is longer than its segments")
    for thing in things:
        if not thing.solid or thing.kind == RunThing.Kind.ANIMAL:
            continue
        var free := absf(thing.x - path_at(thing.z)) - thing.radius
        if free < LevelMaker.CORRIDOR_MIN:
            problems.append(
                "a solid thing blocks the free path at z = %.0f (x = %.1f)" % [thing.z, thing.x]
            )
    return problems
