class_name SnowTrail
extends RefCounted

## What the skis leave in the snow (DESIGN.md, 6.1): the grooves of the skis
## carved into the slope, deeper in a hard turn, and the powder they throw
## up: a fan of soft puffs to the outside of a turn, a veil of fine dust
## behind a fast tuck, a burst at every landing, with glittering crystals in
## it. Everything lives in the world (metres along and across the run, and
## the height); [RoadView] projects it.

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

## The grooves per skier: polylines of Vector3(z, x, depth 0..1); a jump
## starts a new one.
var grooves: Array = []

## How much the snow sprays: more in powder, less on thin or made snow.
var plenty := 1.0

var _due: Array[float] = []


func _init(skiers: int, snow: String) -> void:
    for k in skiers:
        grooves.append([PackedVector3Array()])
        _due.append(0.0)
    match snow:
        "powder":
            plenty = 1.6
        "thin", "indoor":
            plenty = 0.6


## Move the grains and let the skis of [param runs] carve and spray.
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
    for k in mini(runs.size(), grooves.size()):
        _carve(k, runs[k])
        _throw(k, runs[k], delta)


func _carve(k: int, run: SkiRun) -> void:
    var lines: Array = grooves[k]
    var line: PackedVector3Array = lines[lines.size() - 1]
    var on_snow := not run.airborne() and run.tumbling <= 0.0
    if not on_snow:
        if not line.is_empty():
            lines.append(PackedVector3Array())
        return
    if line.is_empty() or run.z - line[line.size() - 1].x >= GROOVE_STEP:
        var fast := run.speed / maxf(1.0, run.top_speed())
        var depth := clampf(0.35 + absf(run.steer) * 0.9 * fast + run.tuck * 0.2, 0.0, 1.0)
        line.append(Vector3(run.z, run.x, depth))
        lines[lines.size() - 1] = line
    # Forget what lies far behind.
    while lines.size() > 1:
        var first: PackedVector3Array = lines[0]
        if first.is_empty() or first[first.size() - 1].x < run.z - GROOVE_KEEP:
            lines.remove_at(0)
        else:
            break
    var oldest: PackedVector3Array = lines[0]
    var cut := 0
    while cut < oldest.size() - 2 and oldest[cut].x < run.z - GROOVE_KEEP:
        cut += 1
    if cut > 0:
        lines[0] = oldest.slice(cut)


func _throw(k: int, run: SkiRun, delta: float) -> void:
    var landed := SkiRun.LANDED in run.events or SkiRun.HOPPED in run.events
    if landed:
        for n in 40:
            var angle := TAU * n / 40.0
            var out := Vector2(cos(angle), sin(angle)) * randf_range(1.5, 3.5)
            _add(run, PUFF, out.y + run.speed * 0.6, out.x, randf_range(0.6, 1.8), 0.0)
        for n in 30:
            _add(run, CRYSTAL, run.speed * 0.6, randf_range(-3.0, 3.0), randf_range(1.0, 3.0), 0.0)
    if run.airborne() or run.tumbling > 0.0 or run.finished or run.speed < 1.0:
        _due[k] = 0.0
        return
    var fast := run.speed / maxf(1.0, run.top_speed())
    var turning := absf(run.steer) * fast
    _due[k] += (260.0 * turning + 70.0 * run.tuck * fast * fast + 18.0 * fast) * plenty * delta
    var outward := -signf(run.steer) if absf(run.steer) > 0.05 else 0.0
    var drift := run.speed * sin(run.heading)
    while _due[k] >= 1.0:
        _due[k] -= 1.0
        var fan := outward * randf_range(1.5, 4.5) * (0.4 + turning)
        if outward == 0.0:
            fan = randf_range(-0.6, 0.6)
        var up := randf_range(0.6, 1.6) + turning * 1.6
        _add(run, PUFF, run.speed * randf_range(0.7, 0.9), drift + fan, up, outward)
        if randf() < 0.7:
            _add(
                run,
                CRYSTAL,
                run.speed * randf_range(0.7, 0.9),
                drift + fan * 1.2,
                up * 1.2,
                outward
            )
    _due[k] = minf(_due[k], 4.0)


func _add(run: SkiRun, kind: float, vz: float, vx: float, vh: float, outward: float) -> void:
    if grains.size() >= MAX_GRAINS:
        return
    var grain := PackedFloat32Array()
    grain.resize(FIELDS)
    # From the edges of the skis: the outer side in a turn, along their length.
    grain[Z] = run.z + randf_range(-0.5, 0.3)
    grain[X] = run.x + outward * 0.3 + randf_range(-0.15, 0.15)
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
