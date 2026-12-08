class_name SnowTrail
extends RefCounted

## What the skis leave in the snow (DESIGN.md, 6.1): the grooves of the skis
## carved into the slope, deeper in a hard turn, and the powder they throw
## up: a fan of soft puffs to the outside of a turn, a veil of fine dust
## behind a fast tuck, a burst at every landing, with glittering crystals in
## it. Everything lives in the world (metres along and across the run, and
## the height); [RoadView] projects it. The buddies which ski along leave
## their grooves and powder too.

## The fields of a grain.
enum { Z, X, H, VZ, VX, VH, AGE, LIFE, SIZE, KIND, FIELDS }

## At most this many grains in the air, for the small laptop.
const MAX_GRAINS := 520

## A new point of the grooves every this many metres down the run.
const GROOVE_STEP := 0.35

## The grooves are kept this far behind the skier (behind the camera, they
## are not seen anyway).
const GROOVE_KEEP := 12.0

## The skis lie this far apart, in metres from the middle.
const SKI_APART := 0.11

const PUFF := 0.0
const CRYSTAL := 1.0

## The grains in the air, each a PackedFloat32Array of the fields above.
var grains: Array[PackedFloat32Array] = []

## The grooves per pair of skis: polylines of Vector3(z, x, depth 0..1); a
## jump starts a new one. The skiers come first, then the buddy of each.
var grooves: Array = []

## How much the snow sprays: more in powder, less on thin or made snow.
var plenty := 1.0

## How far each pair of skis lies apart, in metres from its middle.
var apart: Array[float] = []

var _skiers := 0
var _due: Array[float] = []

## Per skier, how far through a tumble she was, and how high, the last frame:
## to find when her body meets the snow.
var _fall_before: Array[float] = []
var _height_before: Array[float] = []

## The buddy seen last beside each skier, where it was and how high.
var _buddies: Array = []
var _buddy_z: Array[float] = []
var _buddy_x: Array[float] = []
var _buddy_height: Array[float] = []


## A pair of skis on the snow this frame: a skier's or a buddy's.
class Skis:
    var z := 0.0
    var x := 0.0
    var on_snow := false
    ## Whether it sprays (on the snow, and going).
    var going := false
    var steer := 0.0
    var tuck := 0.0
    var speed := 0.0
    ## The speed by the top speed, in [0, 1].
    var fast := 0.0
    ## How fast it slides across, in metres a second.
    var drift := 0.0
    var landed := false
    ## How much of the spray of a skier it throws.
    var share := 1.0
    ## How wide its stance is, by a skier's.
    var width := 1.0
    ## Its grooves are forgotten this far down the run.
    var forget_z := 0.0


func _init(skiers: int, snow: String) -> void:
    _skiers = skiers
    for k in skiers * 2:
        grooves.append([PackedVector3Array()])
        _due.append(0.0)
        apart.append(SKI_APART)
    for k in skiers:
        _buddies.append(null)
        _buddy_z.append(0.0)
        _buddy_x.append(0.0)
        _buddy_height.append(0.0)
    match snow:
        "powder":
            plenty = 1.6
        "thin", "indoor":
            plenty = 0.6


## Move the grains and let the skis of [param runs], and of their buddies,
## carve and spray.
func step(runs: Array[SkiRun], delta: float) -> void:
    for k in range(grains.size() - 1, -1, -1):
        var grain := grains[k]
        grain[AGE] += delta
        if grain[AGE] >= grain[LIFE]:
            grains.remove_at(k)
            continue
        var drag := exp(-(2.6 if grain[KIND] == PUFF else 1.2) * delta)
        grain[VZ] *= drag
        grain[VX] *= drag
        grain[VH] -= (4.0 if grain[KIND] == PUFF else 9.0) * delta
        grain[Z] += grain[VZ] * delta
        grain[X] += grain[VX] * delta
        grain[H] = maxf(0.0, grain[H] + grain[VH] * delta)
        grains[k] = grain
    for k in mini(runs.size(), _skiers):
        _dust_of_fall(k, runs[k])
        var skier := _skis_of(runs[k])
        _carve(k, skier)
        _throw(k, skier, delta)
        var buddy := _skis_of_buddy(k, runs[k], delta)
        _carve(_skiers + k, buddy)
        _throw(_skiers + k, buddy, delta)


## Snow dust where her body meets the snow in a tumble: where she lands,
## tossed up, and where the fall throws her into it (see
## [constant SkierModel.IMPACTS]).
func _dust_of_fall(k: int, run: SkiRun) -> void:
    while _fall_before.size() <= k:
        _fall_before.append(0.0)
        _height_before.append(0.0)
    var fall := 0.0
    if run.tumbling > 0.0:
        fall = 1.0 - run.tumbling / run.tumble_length
        var ahead := 0.6 if run.fall_kind != SkiRun.Fall.BACK else -0.3
        if _height_before[k] > 0.0 and run.height <= 0.0:
            _dust(run, ahead, 1.0)
        for impact: Array in SkierModel.IMPACTS[run.fall_kind]:
            if _fall_before[k] < float(impact[0]) and fall >= float(impact[0]):
                _dust(run, float(impact[1]), 0.8)
    _fall_before[k] = fall
    _height_before[k] = run.height


## A burst of snow dust around [param run], [param ahead] metres down the run
## of her feet, as big as [param much].
func _dust(run: SkiRun, ahead: float, much: float) -> void:
    var skis := Skis.new()
    skis.z = run.z + ahead
    skis.x = run.x
    skis.width = 3.0
    for n in int(34 * much):
        var angle := TAU * n / (34.0 * much)
        var out := Vector2(cos(angle), sin(angle)) * randf_range(0.6, 2.2)
        _add(skis, PUFF, out.y + run.speed * 0.5, out.x, randf_range(0.4, 1.4), 0.0)
    for n in int(18 * much):
        _add(skis, CRYSTAL, run.speed * 0.5, randf_range(-2.0, 2.0), randf_range(0.8, 2.4), 0.0)


func _skis_of(run: SkiRun) -> Skis:
    var skis := Skis.new()
    skis.z = run.z
    skis.x = run.x
    skis.on_snow = not run.airborne() and run.tumbling <= 0.0
    # NOTE (mristin):
    # A run waiting at the start already has its speed, but its clock stands
    # still: no powder until it starts.
    skis.going = skis.on_snow and not run.finished and run.time > 0.0 and run.speed >= 1.0
    skis.steer = run.steer
    skis.tuck = run.tuck
    skis.speed = run.speed
    skis.fast = run.speed / maxf(1.0, run.top_speed())
    skis.drift = run.speed * sin(run.heading)
    skis.landed = SkiRun.LANDED in run.events or SkiRun.HOPPED in run.events
    skis.forget_z = run.z - GROOVE_KEEP
    return skis


## The skis of the buddy beside the skier [param k]: it skis like her, only
## a bit lighter; a bird flies and leaves nothing.
func _skis_of_buddy(k: int, run: SkiRun, delta: float) -> Skis:
    var skis := Skis.new()
    skis.forget_z = run.z - GROOVE_KEEP
    skis.share = 0.6
    var buddy: Buddy = run.buddies.current if run.buddies != null else null
    if buddy == null or not buddy.visible() or buddy.flies:
        _buddies[k] = null
        return skis
    # Under the painted skis, which swing across under the body.
    var under := Drawings.buddy_skis(buddy.what, buddy.facing, SKI_APART)
    apart[_skiers + k] = under.y
    skis.z = buddy.z
    skis.x = buddy.x + under.x
    # A new buddy (or one which came back from behind) starts new grooves.
    var same: bool = _buddies[k] == buddy and buddy.z >= _buddy_z[k]
    if same:
        var dt := maxf(delta, 0.001)
        skis.speed = (buddy.z - _buddy_z[k]) / dt
        skis.drift = (skis.x - _buddy_x[k]) / dt
        skis.on_snow = buddy.height <= 0.01
        skis.landed = skis.on_snow and _buddy_height[k] > 0.05
    skis.width = under.y / SKI_APART
    _buddies[k] = buddy
    _buddy_z[k] = buddy.z
    _buddy_x[k] = skis.x
    _buddy_height[k] = buddy.height
    skis.going = skis.on_snow and skis.speed >= 1.0
    skis.steer = buddy.lean
    skis.fast = clampf(skis.speed / maxf(1.0, run.top_speed()), 0.0, 1.0)
    return skis


func _carve(k: int, skis: Skis) -> void:
    var lines: Array = grooves[k]
    var line: PackedVector3Array = lines[lines.size() - 1]
    if not skis.on_snow:
        if not line.is_empty():
            lines.append(PackedVector3Array())
    elif line.is_empty() or skis.z - line[line.size() - 1].x >= GROOVE_STEP:
        var depth := clampf(0.35 + absf(skis.steer) * 0.9 * skis.fast + skis.tuck * 0.2, 0.0, 1.0)
        line.append(Vector3(skis.z, skis.x, depth))
        lines[lines.size() - 1] = line
    # Forget what lies far behind.
    while lines.size() > 1:
        var first: PackedVector3Array = lines[0]
        if first.is_empty() or first[first.size() - 1].x < skis.forget_z:
            lines.remove_at(0)
        else:
            break
    var oldest: PackedVector3Array = lines[0]
    var cut := 0
    while cut < oldest.size() - 2 and oldest[cut].x < skis.forget_z:
        cut += 1
    if cut > 0:
        lines[0] = oldest.slice(cut)


func _throw(k: int, skis: Skis, delta: float) -> void:
    if skis.landed:
        for n in int(40 * skis.share):
            var angle := TAU * n / (40.0 * skis.share)
            var out := Vector2(cos(angle), sin(angle)) * randf_range(1.5, 3.5)
            _add(skis, PUFF, out.y + skis.speed * 0.6, out.x, randf_range(0.6, 1.8), 0.0)
        for n in int(30 * skis.share):
            _add(
                skis, CRYSTAL, skis.speed * 0.6, randf_range(-3.0, 3.0), randf_range(1.0, 3.0), 0.0
            )
    if not skis.going:
        _due[k] = 0.0
        return
    var turning := absf(skis.steer) * skis.fast
    _due[k] += (
        (260.0 * turning + 70.0 * skis.tuck * skis.fast * skis.fast + 18.0 * skis.fast)
        * plenty
        * skis.share
        * delta
    )
    var outward := -signf(skis.steer) if absf(skis.steer) > 0.05 else 0.0
    while _due[k] >= 1.0:
        _due[k] -= 1.0
        var fan := outward * randf_range(1.5, 4.5) * (0.4 + turning)
        if outward == 0.0:
            fan = randf_range(-0.6, 0.6)
        var up := randf_range(0.6, 1.6) + turning * 1.6
        _add(skis, PUFF, skis.speed * randf_range(0.7, 0.9), skis.drift + fan, up, outward)
        if randf() < 0.7:
            _add(
                skis,
                CRYSTAL,
                skis.speed * randf_range(0.7, 0.9),
                skis.drift + fan * 1.2,
                up * 1.2,
                outward
            )
    _due[k] = minf(_due[k], 4.0)


func _add(skis: Skis, kind: float, vz: float, vx: float, vh: float, outward: float) -> void:
    if grains.size() >= MAX_GRAINS:
        return
    var grain := PackedFloat32Array()
    grain.resize(FIELDS)
    # From the edges of the skis: the outer side in a turn, along their length.
    grain[Z] = skis.z + randf_range(-0.5, 0.3)
    grain[X] = skis.x + outward * 0.3 + randf_range(-0.15, 0.15) * skis.width
    grain[H] = randf_range(0.0, 0.1)
    grain[VZ] = vz
    grain[VX] = vx
    grain[VH] = vh
    grain[AGE] = 0.0
    grain[LIFE] = randf_range(0.5, 1.1) if kind == PUFF else randf_range(0.3, 0.7)
    grain[SIZE] = randf_range(0.12, 0.28) if kind == PUFF else randf_range(0.015, 0.03)
    grain[KIND] = kind
    grains.append(grain)


## A soft round puff of powder: white in the middle, fading out.
static func puff_texture() -> Texture2D:
    var gradient := Gradient.new()
    gradient.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
    gradient.colors = PackedColorArray(
        [Color(1, 1, 1, 0.95), Color(1, 1, 1, 0.7), Color(1, 1, 1, 0.22), Color(1, 1, 1, 0.0)]
    )
    var texture := GradientTexture2D.new()
    texture.gradient = gradient
    texture.fill = GradientTexture2D.FILL_RADIAL
    texture.fill_from = Vector2(0.5, 0.5)
    texture.fill_to = Vector2(1.0, 0.5)
    texture.width = 64
    texture.height = 64
    return texture
