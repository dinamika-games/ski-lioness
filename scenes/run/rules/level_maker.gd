class_name LevelMaker
extends RefCounted

## Make the run of a level from its mountain and its kind, seeded, so that a
## level is the same every time it is skied (a child can learn it; DESIGN.md,
## technical design).
##
## A run is a row of stretches (open snow, forest edge, forest, narrow
## passage, a line of things of the story, jump line, bumps, a field of
## hearts), each with its
## curve, its slope and its density. A free path winds down the whole run; no
## solid thing stands on it, so there is always a way through.

## The free path is at least this wide on each side of its middle, in metres.
const CORRIDOR_MIN := 1.6

## No tree or rock stands this close to a stream, down the run: the stream
## crosses the whole run and the deep snow beside it (see slope.gdshader).
const STREAM_CLEAR := 4.0

## The stretches of each kind of level: [kind of stretch, length in metres].
const TEMPLATES := {
    Track.WARM_UP:
    [
        ["open", 120],
        ["hearts", 100],
        ["items", 180],
        ["jumps", 160],
        ["edge", 120],
        ["items", 150],
        ["jumps", 140],
        ["open", 60],
    ],
    Track.SLALOM:
    [
        ["edge", 100],
        ["forest", 150],
        ["forest_items", 200],
        ["jumps", 160],
        ["narrow", 120],
        ["forest_items", 200],
        ["jumps", 140],
        ["edge", 60],
    ],
    Track.JUMPS:
    [
        ["open", 100],
        ["jumps", 320],
        ["edge", 100],
        ["jumps", 320],
        ["open", 80],
    ],
    Track.FOG:
    [
        ["open", 150],
        ["forest", 120],
        ["items", 160],
        ["jumps", 200],
        ["edge", 100],
        ["forest_items", 160],
        ["narrow", 100],
        ["open", 120],
    ],
    Track.SUMMIT:
    [
        ["open", 100],
        ["forest", 150],
        ["items", 160],
        ["jumps", 200],
        ["narrow", 120],
        ["forest_items", 200],
        ["bumps", 120],
        ["jumps", 160],
        ["open", 120],
    ],
    Track.FREE:
    [
        ["jumps", 150],
        ["hearts", 150],
        ["jumps", 200],
        ["open", 150],
        ["hearts", 150],
        ["edge", 150],
        ["jumps", 150],
        ["open", 150],
    ],
    Track.HOME:
    [
        ["jumps", 120],
        ["hearts", 120],
        ["items", 160],
        ["edge", 120],
        ["jumps", 160],
        ["hearts", 100],
        ["open", 80],
    ],
}

## The look of a stretch: [trees per 100 m², slope, curve (max), hills (m), open].
const STRETCHES := {
    "open": [0.15, 1.15, 0.7, 0.3, true],
    "hearts": [0.1, 1.0, 0.4, 0.3, true],
    "edge": [0.5, 1.0, 0.7, 0.3, false],
    "forest": [1.3, 0.9, 0.6, 0.3, false],
    "narrow": [2.0, 0.85, 0.5, 0.2, false],
    "items": [0.3, 1.0, 0.5, 0.2, false],
    "forest_items": [1.1, 0.95, 0.5, 0.2, false],
    "jumps": [0.25, 1.05, 0.2, 0.2, false],
    "bumps": [0.3, 1.05, 0.4, 1.0, false],
}

var _rng := RandomNumberGenerator.new()
var _track: Track = null
var _corridor := 4.0

## The stretches of the run being made: [kind, from z, to z].
var _stretches: Array = []


## Make the level [param level] (1 to 5) of the [param mountain].
static func level_of(mountain: Mountain, level: int) -> Track:
    var kind := Track.LEVELS[clampi(level, 1, 5) - 1]
    var maker := LevelMaker.new()
    return maker.make(mountain, kind, level, mountain.number * 100 + level)


## Make the free ride on the [param mountain].
static func free_ride(mountain: Mountain, lap: int) -> Track:
    var maker := LevelMaker.new()
    return maker.make(mountain, Track.FREE, 0, mountain.number * 100 + 50 + lap)


## Make the last level of the tour, at home in the spring snow.
static func home(mountain: Mountain) -> Track:
    var maker := LevelMaker.new()
    return maker.make(mountain, Track.HOME, 0, 9999)


## Make the drill of the ability [param ability] at the [param mountain]
## (DESIGN.md, section 9).
static func drill(mountain: Mountain, ability: String) -> Track:
    var maker := LevelMaker.new()
    var kind := Track.DRILL_SPEED
    match ability:
        "turns":
            kind = Track.DRILL_TURNS
        "jumps":
            kind = Track.DRILL_JUMPS
    return maker.make_drill(mountain, kind, mountain.number * 100 + 77)


func make(mountain: Mountain, kind: String, level: int, level_seed: int) -> Track:
    _rng.seed = level_seed
    _track = Track.new()
    _track.kind = kind
    _track.mountain = mountain
    _track.level = level
    var flakes := mountain.snowflakes
    if kind == Track.FREE or kind == Track.HOME:
        flakes = 1
    _track.base_speed = [10.5, 12.0, 13.5][flakes - 1]
    _track.half_width = [12.0, 11.0, 10.0][flakes - 1]
    if kind == Track.FREE:
        _track.half_width = 14.0
    _corridor = [4.2, 3.2, 2.4][flakes - 1]
    var scale := 0.85 + 0.15 * flakes
    if mountain.id == "dubai":
        scale *= 0.6
    var template: Array = TEMPLATES[kind]
    var z := 0.0
    _stretches.clear()
    for entry: Array in template:
        var stretch_length := float(entry[1]) * scale
        _stretches.append([str(entry[0]), z, z + stretch_length])
        z += stretch_length
    _track.length = z
    _make_segments(flakes)
    _place_things(kind, flakes)
    if kind == Track.FOG:
        _place_fog()
    _track.sort()
    return _track


## The patches of fog of the level in the fog (DESIGN.md, 7.2): three, each
## 100 to 140 m long, starting at about 15 %, 45 % and 75 % of the run, so
## that she skis into the fog, out into the clear, and in again.
func _place_fog() -> void:
    for share: float in [0.15, 0.45, 0.75]:
        var from_z := _track.length * share + _rng.randf_range(-15.0, 15.0)
        _track.fog_banks.append(Vector2(from_z, from_z + _rng.randf_range(100.0, 140.0)))


func make_drill(mountain: Mountain, kind: String, level_seed: int) -> Track:
    _rng.seed = level_seed
    _track = Track.new()
    _track.kind = kind
    _track.mountain = mountain
    _track.base_speed = 11.0
    _track.half_width = 12.0
    _corridor = 4.0
    var stretch := "open"
    var drill_length := 760.0
    match kind:
        Track.DRILL_TURNS:
            stretch = "items"
            drill_length = 520.0
        Track.DRILL_JUMPS:
            stretch = "jumps"
            drill_length = 520.0
    _stretches = [["open", 0.0, 60.0], [stretch, 60.0, drill_length]]
    _track.length = drill_length
    _make_segments(1)
    # NOTE (mristin):
    # A drill is straight and even: it trains one move, nothing else.
    for i in _track.segment_count():
        _track.curves[i] = 0.0
        _track.slopes[i] = 1.2 if kind == Track.DRILL_SPEED else 1.0
        _track.heights[i] = 0.0
    match kind:
        Track.DRILL_SPEED:
            _track.flags_from = drill_length - 110.0
            var flag_z := _track.flags_from
            var row := 0
            while flag_z < drill_length:
                for side: float in [-1.0, 1.0]:
                    var flags := _track.add(RunThing.new(RunThing.Kind.FLAGS, flag_z, side * 6.0))
                    # Red and blue, row by row, as the gates of a slalom.
                    flags.what = "red" if row % 2 == 0 else "blue"
                flag_z += 10.0
                row += 1
            for i in _track.segment_count():
                _track.path[i] = 0.0
        Track.DRILL_TURNS:
            # The things lie left and right, closer and closer.
            for i in _track.segment_count():
                _track.path[i] = 0.0
            var item_z := 80.0
            var spacing := 26.0
            var side := 1.0
            while item_z < drill_length - 20.0:
                _add_item(item_z, side * 3.2, 0.0)
                side = -side
                item_z += spacing
                spacing = maxf(13.0, spacing - 1.0)
        Track.DRILL_JUMPS:
            var log_z := 80.0
            while log_z < drill_length - 20.0:
                _add_log(log_z, _track.path_at(log_z), 4.5)
                log_z += 30.0
    _track.add(RunThing.new(RunThing.Kind.FINISH, drill_length, 0.0))
    _track.sort()
    return _track


## The segments: the curve, the slope, the height and the free path,
## smoothed across the stretches.
func _make_segments(flakes: int) -> void:
    var count := int(ceil(_track.length / Track.SEGMENT)) + 80
    var raw_curve := PackedFloat32Array()
    var raw_slope := PackedFloat32Array()
    var raw_hill := PackedFloat32Array()
    raw_curve.resize(count)
    raw_slope.resize(count)
    raw_hill.resize(count)
    _track.open.resize(count)
    var curve_limit := 0.25 + 0.2 * flakes
    var targets: Array[float] = []
    var hill_phase: Array[float] = []
    var hill_length: Array[float] = []
    for stretch: Array in _stretches:
        var look: Array = STRETCHES[str(stretch[0])]
        targets.append(_rng.randf_range(-1.0, 1.0) * minf(float(look[2]), curve_limit))
        hill_phase.append(_rng.randf_range(0.0, TAU))
        hill_length.append(_rng.randf_range(40.0, 70.0))
    for i in count:
        var z := i * Track.SEGMENT
        var index := _stretch_index(z)
        var look: Array = STRETCHES[str(_stretches[index][0])]
        # NOTE (mristin):
        # A curve swings in and out within its stretch, so that the run has
        # straights between the bends.
        var from_z: float = _stretches[index][1]
        var to_z: float = _stretches[index][2]
        var share := clampf((z - from_z) / maxf(1.0, to_z - from_z), 0.0, 1.0)
        raw_curve[i] = targets[index] * sin(PI * share)
        raw_slope[i] = float(look[1])
        raw_hill[i] = float(look[3]) * sin(TAU * z / hill_length[index] + hill_phase[index])
        _track.open[i] = 1 if bool(look[4]) else 0
    _track.curves = _smooth(raw_curve, 12)
    _track.slopes = _smooth(raw_slope, 15)
    _track.heights = _smooth(raw_hill, 6)

    # The free path winds slowly, and weaves through the gate lines.
    _track.path.resize(count)
    var swing := maxf(0.0, _track.half_width - _corridor - 1.0)
    var phase_a := _rng.randf_range(0.0, TAU)
    var phase_b := _rng.randf_range(0.0, TAU)
    var length_a := _rng.randf_range(170.0, 240.0)
    var length_b := _rng.randf_range(60.0, 90.0)
    var weave := PackedFloat32Array()
    weave.resize(count)
    for i in count:
        var z := i * Track.SEGMENT
        var kind := str(_stretches[_stretch_index(z)][0])
        weave[i] = 1.0 if kind == "items" or kind == "forest_items" else 0.0
    weave = _smooth(weave, 10)
    var spacing := _weave_spacing(flakes)
    for i in count:
        var z := i * Track.SEGMENT
        var wander := 0.6 * swing * sin(TAU * z / length_a + phase_a)
        wander += 0.25 * swing * sin(TAU * z / length_b + phase_b)
        var slalom := weave[i] * minf(3.5, swing * 0.5) * sin(PI * z / spacing)
        _track.path[i] = clampf(wander + slalom, -swing, swing)


func _stretch_index(z: float) -> int:
    for i in _stretches.size():
        if z < float(_stretches[i][2]):
            return i
    return _stretches.size() - 1


func _smooth(values: PackedFloat32Array, half: int) -> PackedFloat32Array:
    var smoothed := PackedFloat32Array()
    smoothed.resize(values.size())
    for i in values.size():
        var total := 0.0
        var counted := 0
        for k in range(maxi(0, i - half), mini(values.size(), i + half + 1)):
            total += values[k]
            counted += 1
        smoothed[i] = total / counted
    return smoothed


func _weave_spacing(flakes: int) -> float:
    return [34.0, 30.0, 26.0][flakes - 1]


func _place_things(kind: String, flakes: int) -> void:
    var free := kind == Track.FREE
    var density_factor := 0.35 if free else 0.8 + 0.2 * flakes
    # NOTE (mristin):
    # The jumps and the things of the story first, so that the trees keep
    # clear of them.
    for stretch: Array in _stretches:
        var stretch_kind := str(stretch[0])
        var from_z: float = maxf(float(stretch[1]), 30.0)
        var to_z: float = stretch[2]
        if to_z <= from_z:
            continue
        match stretch_kind:
            "items", "forest_items":
                _place_items(from_z, to_z, 9.0)
            "jumps":
                _place_jumps(from_z, to_z, free)
            "open", "forest", "narrow", "edge", "bumps":
                _place_items(from_z, to_z, 45.0 if not free else 25.0)
            "hearts":
                _place_hearts(from_z, to_z, 4)
    for stretch: Array in _stretches:
        var stretch_kind := str(stretch[0])
        var from_z: float = maxf(float(stretch[1]), 30.0)
        var to_z: float = stretch[2]
        if to_z <= from_z:
            continue
        var look: Array = STRETCHES[stretch_kind]
        var area := (to_z - from_z) * 2.0 * _track.half_width
        var tree_count := int(float(look[0]) * density_factor * area / 100.0)
        for _k in tree_count:
            var z := _rng.randf_range(from_z, to_z)
            var x := _rng.randf_range(-_track.half_width, _track.half_width)
            if stretch_kind == "edge":
                x = signf(x) * _rng.randf_range(_track.half_width - 3.5, _track.half_width)
            _add_obstacle(z, x, stretch_kind == "narrow")
    _place_crossings()
    _place_decor()
    _place_boosters(kind)
    if kind == Track.WARM_UP or kind == Track.HOME:
        _place_hearts(40.0, _track.length - 40.0, 3)
    if kind == Track.HOME:
        for k in 2:
            var at := _track.length * (0.3 + 0.4 * k)
            _place_animal(at, at + 0.1 * _track.length, "marmot")
    if _track.level == _hidden_level():
        _place_hidden()
    _track.add(RunThing.new(RunThing.Kind.FINISH, _track.length, 0.0))


## A tree (or a rock), unless it would stand on the free path.
func _add_obstacle(z: float, x: float, narrow: bool) -> void:
    var corridor := _corridor * (0.85 if narrow else 1.0)
    var rock := _track.mountain.trees == "none" or _rng.randf() < 0.18
    var thing := RunThing.new(RunThing.Kind.ROCK if rock else RunThing.Kind.TREE, z, x)
    if rock:
        shape_obstacle(thing, _rng.randf_range(0.7, 1.3))
    else:
        thing.what = _track.mountain.trees
        shape_obstacle(thing, _rng.randf_range(0.8, 1.25))
    if absf(x - _track.path_at(z)) - thing.radius < corridor:
        return
    if _near_kept(z, x):
        return
    _track.add(thing)


## Make the tree or the rock [param thing] solid, [param size] times the
## usual size, with its picture and a hit as wide as the foot of that picture
## (see [TreeLooks]).
static func shape_obstacle(thing: RunThing, size: float) -> void:
    thing.solid = true
    thing.size = size
    thing.variant = absi(hash(Vector2(thing.z, thing.x)))
    if thing.kind == RunThing.Kind.ROCK:
        var half := TreeLooks.foot_half_width("rock", thing.variant, TreeLooks.rock_width() * 0.5)
        thing.radius = half * size
        thing.height = 0.9 * size
    else:
        var half := TreeLooks.foot_half_width(thing.what, thing.variant, TreeLooks.TRUNK_RADIUS)
        thing.radius = maxf(TreeLooks.TRUNK_RADIUS, half * TreeLooks.HIT_SHARE) * size
        thing.height = TreeLooks.height(thing.what) * size


## Whether a jump or a thing of the story is so near that a tree there
## would be in the way.
func _near_kept(z: float, x: float) -> bool:
    for thing in _track.things:
        if thing.kind == RunThing.Kind.STREAM and absf(thing.z - z) < STREAM_CLEAR:
            return true
        if thing.jumpable() and absf(thing.z - z) < 14.0:
            if absf(thing.x - x) < thing.radius + 2.5:
                return true
        elif thing.kind == RunThing.Kind.ITEM and absf(thing.z - z) < 2.5:
            if absf(thing.x - x) < 2.5:
                return true
    return false


## Trees (or rocks) beside the run, for the look of the forest. A skier
## who leaves the run crashes into them as into any other (2026-12-06: a
## painted rock reached into the deep snow beside the run, and she skied
## through it).
func _place_decor() -> void:
    if _track.mountain.backdrop == "indoor":
        return
    var streams: Array[float] = []
    for thing in _track.things:
        if thing.kind == RunThing.Kind.STREAM:
            streams.append(thing.z)
    var z := 0.0
    var none := _track.mountain.trees == "none"
    while z < _track.length + 120.0:
        for side: float in [-1.0, 1.0]:
            var kind_of_stretch := str(_stretches[_stretch_index(z)][0])
            var thick := kind_of_stretch in ["forest", "narrow", "forest_items", "edge"]
            var count := 2 if thick else 1
            if none and _rng.randf() < 0.6:
                count = 0
            for _k in count:
                var x: float = side * (_track.half_width + _rng.randf_range(3.5, 16.0))
                var thing := RunThing.new(
                    RunThing.Kind.ROCK if none else RunThing.Kind.TREE,
                    z + _rng.randf_range(0.0, 7.0),
                    x
                )
                thing.what = _track.mountain.trees
                shape_obstacle(thing, _rng.randf_range(0.9, 1.4))
                if not streams.any(
                    func(at: float) -> bool: return absf(at - thing.z) < STREAM_CLEAR
                ):
                    _track.add(thing)
        z += 7.0


## The things of the story along the free path, every [param spacing]
## metres, swinging a little to its sides, so that the skier steers to pick
## them up; never outside the free path, where the trees stand.
func _place_items(from_z: float, to_z: float, spacing: float) -> void:
    var swing := _corridor * 0.5
    var weave := _rng.randf_range(40.0, 70.0)
    var phase := _rng.randf_range(0.0, TAU)
    var z := from_z + spacing * 0.5
    while z < to_z - 5.0:
        var x := _track.path_at(z) + swing * sin(TAU * z / weave + phase)
        _add_item(z, x, 0.0)
        z += spacing


func _add_item(z: float, x: float, height: float) -> void:
    var item := _track.add(RunThing.new(RunThing.Kind.ITEM, z, x))
    item.what = _track.mountain.item
    item.height = height


func _place_jumps(from_z: float, to_z: float, free: bool) -> void:
    var spacing := maxf(65.0, _track.base_speed * 6.0)
    var z := from_z + 30.0
    var kicker := true
    while z < to_z - 20.0:
        var x := _track.path_at(z)
        if kicker or free:
            var ramp := _track.add(RunThing.new(RunThing.Kind.KICKER, z, x))
            ramp.radius = 2.8
            ramp.height = 0.6
            if not free:
                var stream := _track.add(RunThing.new(RunThing.Kind.STREAM, z + 7.0, x))
                stream.radius = 5.0
            # Things of the story up in the air: only a jump reaches them.
            for k in 3:
                _add_item(z + 3.0 + k * 2.5, x, SkiRun.AIR_ITEM_HEIGHT)
        else:
            _add_log(z, x, 4.0)
        kicker = not kicker
        z += spacing


func _add_log(z: float, x: float, half_length: float) -> void:
    var fallen := _track.add(RunThing.new(RunThing.Kind.LOG, z, x))
    fallen.radius = half_length
    fallen.height = 0.5
    fallen.variant = absi(hash(Vector2(fallen.z, fallen.x)))


## Rows of gingerbread hearts along the free path.
func _place_hearts(from_z: float, to_z: float, rows: int) -> void:
    for row in rows:
        var z := lerpf(from_z, to_z, (row + 0.5) / rows) - 8.0
        var offset := _rng.randf_range(-2.0, 2.0)
        for k in 5:
            var at := z + k * 4.0
            _track.add(RunThing.new(RunThing.Kind.HEART, at, _track.path_at(at) + offset))


## Wild animals of the mountain cross the run about every 150 m (tune), on
## every level, never at a jump; sometimes a mother with her young.
func _place_crossings() -> void:
    if _track.mountain.animals.is_empty():
        return
    var z := _rng.randf_range(90.0, 140.0)
    while z < _track.length - 60.0:
        if _near_jump(z, 30.0):
            z += 20.0
            continue
        var id := _track.mountain.animals[_rng.randi_range(0, _track.mountain.animals.size() - 1)]
        var side := -1.0 if _rng.randf() < 0.5 else 1.0
        var herd := 1
        if not AnimalLooks.flies(id):
            var roll := _rng.randf()
            herd = 3 if roll < 0.12 else (2 if roll < 0.4 else 1)
        for k in herd:
            # NOTE (mristin):
            # The young follow their mother a little behind, a little further
            # down the run.
            _place_animal(z + k * 2.5, z + k * 2.5, id, side, k * 2.0)
        z += _rng.randf_range(120.0, 180.0)


func _near_jump(z: float, distance: float) -> bool:
    # NOTE (mristin):
    # The things are not sorted yet while the level is made.
    for thing in _track.things:
        if absf(thing.z - z) > distance:
            continue
        if thing.jumpable() or thing.kind == RunThing.Kind.STREAM:
            return true
    return false


func _place_animal(from_z: float, to_z: float, only := "", from_side := 0.0, behind := 0.0) -> void:
    if _track.mountain.animals.is_empty() and only.is_empty():
        return
    var id := only
    if id.is_empty():
        id = _track.mountain.animals[_rng.randi_range(0, _track.mountain.animals.size() - 1)]
    var animal := RunThing.new(RunThing.Kind.ANIMAL, lerpf(from_z, to_z, 0.5), 0.0)
    animal.what = id
    var side := from_side
    if side == 0.0:
        side = -1.0 if _rng.randf() < 0.5 else 1.0
    animal.from_x = side * (_track.half_width + 3.5 + behind)
    animal.to_x = -animal.from_x
    animal.x = animal.from_x
    animal.radius = maxf(0.5, AnimalLooks.length(id) * 0.5)
    animal.height = 3.0 if AnimalLooks.flies(id) else AnimalLooks.height(id)
    # NOTE (mristin):
    # Birds fly across above the skier's head: nice to see, never in the way.
    if AnimalLooks.flies(id):
        animal.height = -1.0
    _track.add(animal)


## The boosters lie on the harder line: behind the jumps, or beside the free
## path between the trees (DESIGN.md, 6.6).
func _place_boosters(kind: String) -> void:
    var count := 3
    match kind:
        Track.WARM_UP:
            count = 2
        Track.SUMMIT:
            count = 4
        Track.FREE:
            count = 10
    var spots: Array[Vector2] = []
    for thing in _track.things:
        if thing.kind == RunThing.Kind.KICKER and spots.size() < count:
            spots.append(Vector2(thing.z + 20.0, thing.x))
    var tries := 0
    while spots.size() < count and tries < 200:
        tries += 1
        var z := _rng.randf_range(80.0, _track.length - 60.0)
        var side := -1.0 if _rng.randf() < 0.5 else 1.0
        var x := clampf(
            _track.path_at(z) + side * (_corridor + 0.5),
            -_track.half_width + 1.0,
            _track.half_width - 1.0
        )
        var far_enough := true
        for spot in spots:
            if absf(spot.x - z) < 60.0:
                far_enough = false
        if far_enough:
            spots.append(Vector2(z, x))
    for k in spots.size():
        var booster := _track.add(RunThing.new(RunThing.Kind.BOOSTER, spots[k].x, spots[k].y))
        booster.what = RunThing.BOOSTERS[_rng.randi_range(0, RunThing.BOOSTERS.size() - 1)]
        _clear_around(booster.z, booster.x, 2.0)


## The level of the mountain where its hidden thing lies.
func _hidden_level() -> int:
    return 2 + _track.mountain.number % 4


## The hidden thing of the mountain, off the obvious line.
func _place_hidden() -> void:
    var z := _track.length * _rng.randf_range(0.35, 0.75)
    var path_x := _track.path_at(z)
    var side := -signf(path_x) if absf(path_x) > 0.5 else 1.0
    var x := clampf(path_x + side * (_corridor + 2.0), -_track.half_width, _track.half_width)
    var hidden := _track.add(RunThing.new(RunThing.Kind.HIDDEN, z, x))
    hidden.what = _track.mountain.hidden
    _clear_around(z, x, 2.0)


## Take the solid things away around a spot, so that a thing to pick up
## there can be reached.
func _clear_around(z: float, x: float, distance: float) -> void:
    for thing in _track.things:
        if thing.solid and thing.kind != RunThing.Kind.ANIMAL:
            if absf(thing.z - z) < distance + 1.0 and absf(thing.x - x) < distance + thing.radius:
                thing.removed = true
