class_name RoadView
extends Control

## The 2.5D view behind one skier (DESIGN.md, 6.1), drawn as in the pseudo-3D
## racers: the run is cut into segments, the segments ahead are projected
## onto the screen (the curves added up into the sideways shift, the heights
## into the height), and drawn from the back to the front as bands of snow,
## with the things on the run as pictures scaled by the distance.

## The camera rides this far behind the skier and this high above the snow.
const CAMERA_BEHIND := 7.0
const CAMERA_HEIGHT := 3.2

## The horizon lies at this share of the height of the view.
const HORIZON := 0.3

## The focal length, as a share of the height of the view.
const FOCAL := 0.95

## How many segments ahead are drawn: 320 m, more than 3 s at top speed.
const SEGMENTS_AHEAD := 160

## How much a curve of 1 bends the run in the view, per metre squared.
const CURVE_BEND := 0.0035

## How fast the backdrop slides in a curve, in pixels per metre skied.
const BACKDROP_SLIDE := 2.2

const PISTE := Color("f6f9fd")
const PISTE_STRIPE := Color("eef3fa")
const DEEP := Color("e4ecf6")
const DEEP_STRIPE := Color("dfe7f2")

var track: Track = null

## The skiers on the run; the view rides behind [member runs][[member me]].
var runs: Array[SkiRun] = []
var me := 0

## The ghost of the best run, if any (see [SkiRun]).
var ghost := PackedVector2Array()

var _camera_x := 0.0
var _backdrop_shift := 0.0
var _last_z := 0.0
var _spring := false

## Per segment ahead, as projected: the screen x of the middle of the run,
## the screen y, and the pixels per metre.
var _screen_x := PackedFloat32Array()
var _shift := PackedFloat32Array()
var _screen_y := PackedFloat32Array()
var _scale := PackedFloat32Array()
var _first := 0


func _ready() -> void:
    clip_contents = true
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    _spring = track != null and track.kind == Track.HOME


func _process(_delta: float) -> void:
    if track == null or runs.is_empty():
        return
    var run := runs[me]
    # NOTE (mristin):
    # The camera rides exactly behind the skier: the run slides under her when
    # she steers. A camera which followed her with a delay let her drift to the
    # side of the screen in a turn and slide back to the middle afterwards,
    # which players took for a turn the other way (2026-12-06).
    _camera_x = run.x
    var skied := run.z - _last_z
    _last_z = run.z
    _backdrop_shift -= track.curve_at(run.z) * skied * BACKDROP_SLIDE
    queue_redraw()


func _draw() -> void:
    if track == null or runs.is_empty():
        return
    var run := runs[me]
    var area := Rect2(Vector2.ZERO, size)
    var horizon := size.y * HORIZON
    var focal := size.y * FOCAL
    var camera_z := run.z - CAMERA_BEHIND
    var camera_y := track.height_at(run.z) + CAMERA_HEIGHT + run.height * 0.35
    var haze := track.mountain.sky.lerp(Color.WHITE, 0.7)
    Drawings.haze = haze
    Drawings.fog = 0.0
    Drawings.clock = run.time

    Backdrop.draw(self, area, horizon, track.mountain, _backdrop_shift)
    draw_rect(Rect2(0, horizon, size.x, size.y - horizon), haze)

    # Project the segments ahead.
    _first = int(floor(camera_z / Track.SEGMENT)) + 1
    _screen_x.resize(SEGMENTS_AHEAD + 1)
    _shift.resize(SEGMENTS_AHEAD + 1)
    _screen_y.resize(SEGMENTS_AHEAD + 1)
    _scale.resize(SEGMENTS_AHEAD + 1)
    # NOTE (mristin):
    # The curves bend the run sideways, summed up from the camera on. We sum
    # from the camera's exact place, not from the next segment: else the whole
    # run (and the skier on it) jumps sideways each time the camera passes a
    # segment, a few times a second.
    var shift := 0.0
    var bend := 0.0
    var from_z := camera_z
    for n in SEGMENTS_AHEAD + 1:
        var z := (_first + n) * Track.SEGMENT
        var step := z - from_z
        var turn := track.curve_at(from_z) * CURVE_BEND
        shift += bend * step + 0.5 * turn * step * step
        bend += turn * step
        from_z = z
        var depth := maxf(0.5, z - camera_z)
        var scale := focal / depth
        _scale[n] = scale
        _shift[n] = shift
        _screen_x[n] = size.x * 0.5 + (shift - _camera_x) * scale
        _screen_y[n] = horizon + (camera_y - track.height_at(z)) * scale

    # What stands on the run, by segment.
    var by_segment := {}
    var far_z := (_first + SEGMENTS_AHEAD) * Track.SEGMENT
    for thing in track.things_between(camera_z + 1.0, far_z):
        if thing.pickable() and thing.taken:
            continue
        _put(by_segment, thing.z, thing)
    for k in runs.size():
        _put(by_segment, runs[k].z, runs[k])
        var buddies := runs[k].buddies
        if buddies != null and buddies.current != null and buddies.current.visible():
            _put(by_segment, buddies.current.z, buddies.current)
    if not ghost.is_empty():
        var at := SkiRun.ghost_at(ghost, run.time)
        if at.x > camera_z + 1.0:
            _put(by_segment, at.x, at)

    # From the back to the front: the band of snow, then what stands on it.
    for n in range(SEGMENTS_AHEAD - 1, -1, -1):
        var near_y := _screen_y[n]
        var far_y := _screen_y[n + 1]
        var depth_share := float(n) / SEGMENTS_AHEAD
        Drawings.fog = minf(0.6, depth_share * 0.75)
        if near_y > far_y and far_y < size.y:
            _draw_band(n, near_y, far_y)
        var segment := _first + n
        if by_segment.has(segment):
            var standing: Array = by_segment[segment]
            standing.sort_custom(_farther_first)
            for item: Variant in standing:
                _draw_item(item, camera_z, horizon, focal, camera_y, n)
        if segment % 6 == 0:
            for side: float in [-1.0, 1.0]:
                var at := Vector2(
                    _screen_x[n] + side * (track.half_width + 0.6) * _scale[n], _screen_y[n]
                )
                Drawings.edge_pole(self, at, _scale[n])
    Drawings.fog = 0.0
    _draw_cloud(run)
    _draw_speed_lines(run)


func _put(by_segment: Dictionary, z: float, item: Variant) -> void:
    var segment := int(floor(z / Track.SEGMENT))
    if segment < _first or segment > _first + SEGMENTS_AHEAD:
        return
    if not by_segment.has(segment):
        by_segment[segment] = []
    var items: Array = by_segment[segment]
    items.append(item)


func _farther_first(a: Variant, b: Variant) -> bool:
    return _z_of(a) > _z_of(b)


func _z_of(item: Variant) -> float:
    if item is RunThing:
        var thing: RunThing = item
        return thing.z
    if item is SkiRun:
        var run: SkiRun = item
        return run.z
    if item is Buddy:
        var buddy: Buddy = item
        return buddy.z
    var point: Vector2 = item
    return point.x


func _draw_band(n: int, near_y: float, far_y: float) -> void:
    var segment := _first + n
    var stripe := segment % 2 == 0
    var deep := DEEP_STRIPE if (segment / 3) % 2 == 0 else DEEP
    if _spring:
        deep = deep.lerp(Color("b8c8a0"), 0.4)
    draw_rect(Rect2(0, far_y, size.x, near_y - far_y + 1.0), Drawings.c(deep))
    var near_half := track.half_width * _scale[n]
    var far_half := track.half_width * _scale[n + 1]
    var piste := PackedVector2Array(
        [
            Vector2(_screen_x[n] - near_half, near_y + 1.0),
            Vector2(_screen_x[n] + near_half, near_y + 1.0),
            Vector2(_screen_x[n + 1] + far_half, far_y),
            Vector2(_screen_x[n + 1] - far_half, far_y),
        ]
    )
    draw_colored_polygon(piste, Drawings.c(PISTE_STRIPE if stripe else PISTE))
    # The soft edge of the groomed run.
    for side: float in [-1.0, 1.0]:
        var edge := PackedVector2Array(
            [
                Vector2(_screen_x[n] + side * near_half, near_y + 1.0),
                Vector2(_screen_x[n] + side * near_half * 1.04, near_y + 1.0),
                Vector2(_screen_x[n + 1] + side * far_half * 1.04, far_y),
                Vector2(_screen_x[n + 1] + side * far_half, far_y),
            ]
        )
        draw_colored_polygon(edge, Drawings.c(Color("c8d8ec")))


## Where the skier of this view is drawn across the screen, in pixels.
func skier_screen_x() -> float:
    var run := runs[me]
    var n := int(floor(run.z / Track.SEGMENT)) - _first
    var share := clampf((run.z - (_first + n) * Track.SEGMENT) / Track.SEGMENT, 0.0, 1.0)
    var scale := size.y * FOCAL / CAMERA_BEHIND
    return _middle_x(n, share, scale) + run.x * scale


## The middle of the run on the screen, [param share] of the way from the
## segment [param n] to the next, where a metre is [param scale] pixels.
func _middle_x(n: int, share: float, scale: float) -> float:
    # NOTE (mristin):
    # Between two segments, we take the middle of the run in the world, and
    # then project it at the exact depth: a straight line between two projected
    # points bends near the camera, and the skier swayed on it.
    var at := clampi(n, 0, SEGMENTS_AHEAD)
    var shift := lerpf(_shift[at], _shift[mini(at + 1, SEGMENTS_AHEAD)], share)
    return size.x * 0.5 + (shift - _camera_x) * scale


func _draw_item(
    item: Variant, camera_z: float, horizon: float, focal: float, camera_y: float, n: int
) -> void:
    var z := _z_of(item)
    var depth := z - camera_z
    if depth < 1.0:
        return
    var share := clampf((z - (_first + n) * Track.SEGMENT) / Track.SEGMENT, 0.0, 1.0)
    var scale := focal / depth
    var middle := _middle_x(n, share, scale)
    var y := horizon + (camera_y - track.height_at(z)) * scale
    if item is RunThing:
        var thing: RunThing = item
        _draw_thing(thing, Vector2(middle + thing.x * scale, y), scale)
    elif item is SkiRun:
        var run: SkiRun = item
        var base := Vector2(middle + run.x * scale, y)
        var tumble := 0.0
        if run.tumbling > 0.0:
            tumble = (SkiRun.TUMBLE_SECONDS - run.tumbling) * 7.0
        Drawings.booster_rings(self, base, scale, run.boosters, SkiRun.BOOSTER_SECONDS)
        Drawings.skier(
            self, base, scale, run.skier, run.steer, run.tuck, run.height, tumble, run.abilities
        )
    elif item is Buddy:
        var buddy: Buddy = item
        Drawings.buddy(
            self,
            Vector2(middle + buddy.x * scale, y),
            scale,
            buddy.what,
            buddy.lean,
            buddy.height,
            buddy.waving,
            -buddy.side
        )
    else:
        var point: Vector2 = item
        Drawings.skier(
            self,
            Vector2(middle + point.y * scale, y),
            scale,
            0,
            0.0,
            0.0,
            0.0,
            0.0,
            Abilities.new(),
            0.35
        )


func _draw_thing(thing: RunThing, base: Vector2, scale: float) -> void:
    if base.x < -scale * 8.0 or base.x > size.x + scale * 8.0:
        return
    match thing.kind:
        RunThing.Kind.TREE:
            Drawings.tree(self, base, scale, thing.what, thing.size)
        RunThing.Kind.ROCK:
            Drawings.rock(self, base, scale, thing.size)
        RunThing.Kind.LOG:
            Drawings.fallen_log(self, base, scale, thing.radius)
        RunThing.Kind.KICKER:
            Drawings.kicker(self, base, scale, thing.radius)
        RunThing.Kind.STREAM:
            Drawings.stream(self, base, scale, thing.radius)
        RunThing.Kind.ITEM:
            Drawings.item(self, base, scale, thing.what, track.mountain.item_color, thing.height)
        RunThing.Kind.FLAGS:
            Drawings.flags(self, base, scale)
        RunThing.Kind.BOOSTER:
            Drawings.booster(self, base, scale, thing.what)
        RunThing.Kind.HEART:
            Drawings.heart(self, base, scale)
        RunThing.Kind.HIDDEN:
            Drawings.hidden(self, base, scale)
        RunThing.Kind.ANIMAL:
            _draw_animal(thing, base, scale)
        RunThing.Kind.FINISH:
            Drawings.finish(self, base, scale, track.half_width + 1.0)


func _draw_animal(thing: RunThing, base: Vector2, scale: float) -> void:
    if thing.animal_state == RunThing.AnimalState.GONE:
        return
    var facing := signf(thing.to_x - thing.from_x)
    # The footprints show where it will walk (DESIGN.md, 6.3).
    if thing.animal_state != RunThing.AnimalState.WAITING:
        var from := base.x - (thing.x - thing.from_x) * scale
        var to := base.x + (thing.to_x - thing.x) * scale
        var steps := 18
        for k in steps:
            var px := lerpf(from, to, (k + 0.5) / steps)
            draw_circle(
                Vector2(px, base.y + (0.1 if k % 2 == 0 else -0.1) * scale),
                maxf(1.0, 0.08 * scale),
                Drawings.c(Color(0.45, 0.55, 0.7, 0.6))
            )
    Drawings.animal(
        self,
        base,
        scale,
        thing.what,
        facing,
        thing.animal_state in [RunThing.AnimalState.WALKING, RunThing.AnimalState.LEAPING]
    )


## The snow cloud rolls up from the bottom of the view when it comes close.
func _draw_cloud(run: SkiRun) -> void:
    if run.cloud_z == -INF:
        return
    var gap := run.z - run.cloud_z
    var close := clampf(1.0 - gap / 45.0, 0.0, 1.0)
    if close <= 0.0:
        return
    var top := size.y * (1.0 - 0.45 * close)
    for k in 14:
        var x := size.x * (k + 0.5) / 14.0
        var wobble := sin(run.time * 2.0 + k * 1.3) * 18.0
        draw_circle(
            Vector2(x, top + wobble + size.y * 0.12),
            size.y * (0.1 + 0.05 * close),
            Color(1, 1, 1, 0.55 + 0.4 * close)
        )
    draw_rect(Rect2(0, top + size.y * 0.12, size.x, size.y), Color(1, 1, 1, 0.55 + 0.4 * close))


## Wind lines at the sides in a tuck at speed.
func _draw_speed_lines(run: SkiRun) -> void:
    var fast := run.speed / maxf(1.0, run.top_speed())
    if run.tuck < 0.5 or fast < 0.55:
        return
    var count := 10
    for k in count:
        var phase := fposmod(run.time * 3.0 + k * 0.37, 1.0)
        var side := -1.0 if k % 2 == 0 else 1.0
        var y := size.y * (0.45 + 0.5 * fmod(k * 0.618, 1.0))
        var x := size.x * 0.5 + side * size.x * (0.3 + 0.2 * phase)
        draw_line(
            Vector2(x, y),
            Vector2(x + side * size.x * 0.08, y + size.y * 0.02),
            Color(1, 1, 1, 0.7 * (1.0 - phase)),
            3.0
        )
