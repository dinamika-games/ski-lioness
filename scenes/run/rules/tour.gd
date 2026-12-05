class_name Tour
extends RefCounted

## The world tour (DESIGN.md, section 7): the levels done and their stars, the
## stamps in the passport, where the skiers are, the abilities of each skier,
## the best times with their ghosts, the things found and the medals; and when
## the tour is done.

const LEVELS_PER_MOUNTAIN := 5

## How many things of the story each mountain hides in its five levels.
static var _story_totals := {}

## Where the skiers are: the id of a mountain.
var at := "hoch_ybrig"

## The stars of each level, by the id of the mountain: an array of five
## (0: not skied yet).
var stars := {}

## The ids of the mountains with a stamp.
var stamps: Array[String] = []

## The abilities of Leonie and of Leo.
var abilities: Array[Abilities] = [Abilities.new(), Abilities.new()]

## The medals of the trainings done well, and the hidden things found, by
## the id of the mountain.
var medals: Array[String] = []
var found: Array[String] = []

## The best time of each level ("<mountain>/<level>"), and its ghost.
var best_times := {}
var ghosts := {}

## Whether the skiers skied the last level at home, and so did the tour.
var home_done := false

## The most things of the story found in each level, by the id of the
## mountain: an array of five.
var items := {}


func stars_of(mountain_id: String) -> Array[int]:
    var known: Array[int] = [0, 0, 0, 0, 0]
    if stars.has(mountain_id):
        var kept: Array[int] = stars[mountain_id]
        known = kept
    return known


## Whether the level [param level] (1 to 5) of the mountain is open: the
## first always, the next when the one before was skied to the bottom.
func level_open(mountain_id: String, level: int) -> bool:
    if level <= 1:
        return true
    return stars_of(mountain_id)[level - 2] > 0


## Note a run to the bottom of a level with [param earned] stars; keep the
## best. Return whether the time beat the best.
func finish_level(
    mountain_id: String,
    level: int,
    earned: int,
    time: float,
    ghost: PackedVector2Array,
    found_items: int
) -> bool:
    var known := stars_of(mountain_id).duplicate()
    known[level - 1] = maxi(known[level - 1], earned)
    stars[mountain_id] = known
    var found_known := items_of(mountain_id).duplicate()
    found_known[level - 1] = maxi(found_known[level - 1], found_items)
    items[mountain_id] = found_known
    var key := "%s/%d" % [mountain_id, level]
    var beaten := not best_times.has(key) or time < float(best_times[key])
    if beaten:
        best_times[key] = time
        ghosts[key] = ghost
    return beaten


func items_of(mountain_id: String) -> Array[int]:
    var known: Array[int] = [0, 0, 0, 0, 0]
    if items.has(mountain_id):
        var kept: Array[int] = items[mountain_id]
        known = kept
    return known


## How many things of the story of the mountain were found, in all its levels.
func story_found(mountain_id: String) -> int:
    var total := 0
    for found_items in items_of(mountain_id):
        total += found_items
    return total


## How many things of the story the mountain hides in all its levels.
static func story_total(mountain: Mountain) -> int:
    if not _story_totals.has(mountain.id):
        var total := 0
        for level in range(1, LEVELS_PER_MOUNTAIN + 1):
            total += LevelMaker.level_of(mountain, level).count(RunThing.Kind.ITEM)
        _story_totals[mountain.id] = total
    return int(_story_totals[mountain.id])


func ghost_of(mountain_id: String, level: int) -> PackedVector2Array:
    var key := "%s/%d" % [mountain_id, level]
    if ghosts.has(key):
        var ghost: PackedVector2Array = ghosts[key]
        return ghost
    return PackedVector2Array()


func best_time_of(mountain_id: String, level: int) -> float:
    return float(best_times.get("%s/%d" % [mountain_id, level], INF))


func total_stars(mountain_id: String) -> int:
    var total := 0
    for earned in stars_of(mountain_id):
        total += earned
    return total


## Whether all five levels of the mountain were skied.
func mountain_done(mountain_id: String) -> bool:
    return stars_of(mountain_id)[LEVELS_PER_MOUNTAIN - 1] > 0


## Whether the skiers were at the mountain (skied a level there).
func visited(mountain_id: String) -> bool:
    return stars_of(mountain_id)[0] > 0 or mountain_id == at


## Stamp the passport after the fifth level; return whether it is new.
func stamp(mountain_id: String) -> bool:
    if mountain_id in stamps:
        return false
    stamps.append(mountain_id)
    return true


## The continents with a stamp.
func stamped_continents() -> Array[String]:
    var continents: Array[String] = []
    for id in stamps:
        var mountain := Mountain.by_id(id)
        if mountain != null and not mountain.continent in continents:
            continents.append(mountain.continent)
    return continents


## Whether every continent has a stamp: Aunt Lina flies the skiers home.
func ready_for_home() -> bool:
    return stamped_continents().size() >= Mountain.CONTINENTS.size()


func train(skier: int, ability: String, well: bool, mountain_id: String) -> void:
    abilities[skier].train(ability)
    if well:
        medals.append("%s/%s" % [mountain_id, ability])


func find(mountain_id: String) -> void:
    if not mountain_id in found:
        found.append(mountain_id)
