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

## The strips of snow are cut into rows at most this many pixels high, so
## that the slope shader gets the world in perspective (a tall strip with only
## its corners projected bent the ski tracks into zigzags).
const ROW_PIXELS := 8.0

## The slope shader tells the bands of snow by this offset in their UV.
const SLOPE_OFFSET := 2000.0

const SLOPE_SHADER := preload("res://scenes/run/view/slope.gdshader")
const SKY_SHADER := preload("res://scenes/run/view/sky_fx.gdshader")

## The snow of the mountain, as the slope shader knows it.
const SNOW_KINDS := {"soft": 0, "powder": 1, "glacier": 2, "thin": 3, "indoor": 4, "wet": 5}

## How thickly it snows, by the snow of the mountain.
const SNOWFALL := {
    "soft": 0.35, "powder": 1.0, "glacier": 0.15, "thin": 0.1, "sunny": 0.08, "wet": 0.2
}

## The tiling noise of the snow (see [method snow_textures]), made once.
static var _snow_textures: Array[Texture2D] = []

## The 3D skiers (see [SkierModel]) by the index of the skier, shared by the
## views of a split screen.
static var _models := {}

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
var _slope: ShaderMaterial = null
var _sky: ShaderMaterial = null
var _clock := 0.0
var _trail: SnowTrail = null
var _puff: Texture2D = null

## The camera of the last drawing, for [method _project].
var _camera_z := 0.0
var _camera_y := 0.0
var _horizon := 0.0
var _focal := 1.0

## Per segment ahead, as projected: the screen x of the middle of the run,
## the screen y, and the pixels per metre.
var _screen_x := PackedFloat32Array()
var _shift := PackedFloat32Array()
var _screen_y := PackedFloat32Array()
var _scale := PackedFloat32Array()
var _first := 0


func _ready() -> void:
    clip_contents = true
    # The painted trees shrink far into the distance: without their mipmaps
    # they glitter.
    texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    _spring = track != null and track.kind == Track.HOME
    if track == null:
        return
    var snow := track.mountain.snow
    _trail = SnowTrail.new(runs.size(), snow)
    _puff = SnowTrail.puff_texture()
    _slope = ShaderMaterial.new()
    _slope.shader = SLOPE_SHADER
    _slope.set_shader_parameter("half_width", track.half_width)
    _slope.set_shader_parameter("snow_kind", 5 if _spring else int(SNOW_KINDS.get(snow, 0)))
    var textures := snow_textures()
    _slope.set_shader_parameter("macro", textures[0])
    _slope.set_shader_parameter("bumps", textures[1])
    _slope.set_shader_parameter("drifts", textures[2])
    material = _slope
    var air := ColorRect.new()
    air.set_anchors_preset(Control.PRESET_FULL_RECT)
    air.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _sky = ShaderMaterial.new()
    _sky.shader = SKY_SHADER
    _sky.set_shader_parameter("snowfall", 0.0 if snow == "indoor" else SNOWFALL.get(snow, 0.3))
    _sky.set_shader_parameter("sun", 0.0 if snow == "indoor" else 1.0)
    _sky.set_shader_parameter("horizon", HORIZON)
    air.material = _sky
    add_child(air)
    for run in runs:
        var model: SkierModel = _models.get(run.skier)
        if model == null or not is_instance_valid(model):
            model = SkierModel.new(run.skier)
            add_child(model)
            _models[run.skier] = model


func _pose(run: SkiRun) -> void:
    var model: SkierModel = _models.get(run.skier)
    if model == null or not is_instance_valid(model):
        return
    var fall := 0.0
    if run.tumbling > 0.0:
        fall = 1.0 - run.tumbling / SkiRun.TUMBLE_SECONDS
    var in_air := clampf(run.height / 0.4, 0.0, 1.0)
    var stumble := clampf(run.stumbling / SkiRun.STUMBLE_SECONDS, 0.0, 1.0)
    model.pose(run.steer, run.tuck, run.heading, in_air, fall, run.tumble_side, stumble)


## The tiling noise of the slope shader: smooth patches in four channels, the
## normals of the bumps of the piste, and the normals of the drifts and the
## wind ridges of the deep snow.
static func snow_textures() -> Array[Texture2D]:
    if not _snow_textures.is_empty():
        return _snow_textures
    var size := 256
    var channels: Array[PackedByteArray] = []
    for seed in 4:
        var noise := FastNoiseLite.new()
        noise.seed = 17 + seed * 101
        noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
        noise.frequency = 0.012
        noise.fractal_octaves = 4
        var image := noise.get_seamless_image(size, size)
        image.convert(Image.FORMAT_L8)
        channels.append(image.get_data())
    var data := PackedByteArray()
    data.resize(size * size * 4)
    for k in size * size:
        for c in 4:
            data[k * 4 + c] = channels[c][k]
    var macro := Image.create_from_data(size, size, false, Image.FORMAT_RGBA8, data)
    macro.generate_mipmaps()
    _snow_textures.append(ImageTexture.create_from_image(macro))

    var bumps := FastNoiseLite.new()
    bumps.seed = 5
    bumps.noise_type = FastNoiseLite.TYPE_SIMPLEX
    bumps.frequency = 0.03
    bumps.fractal_octaves = 5
    bumps.fractal_gain = 0.55
    _snow_textures.append(_normal_map(bumps, 512, 5.0))

    var drifts := FastNoiseLite.new()
    drifts.seed = 9
    drifts.noise_type = FastNoiseLite.TYPE_SIMPLEX
    drifts.frequency = 0.008
    drifts.fractal_type = FastNoiseLite.FRACTAL_RIDGED
    drifts.fractal_octaves = 4
    drifts.domain_warp_enabled = true
    drifts.domain_warp_amplitude = 40.0
    drifts.domain_warp_frequency = 0.01
    _snow_textures.append(_normal_map(drifts, 512, 7.0))
    return _snow_textures


static func _normal_map(noise: FastNoiseLite, size: int, strength: float) -> Texture2D:
    var image := noise.get_seamless_image(size, size)
    image.convert(Image.FORMAT_RGBA8)
    image.bump_map_to_normal_map(strength)
    image.generate_mipmaps(true)
    return ImageTexture.create_from_image(image)


func _process(delta: float) -> void:
    if track == null or runs.is_empty():
        return
    var run := runs[me]
    _clock += delta
    _trail.step(runs, delta)
    for each in runs:
        _pose(each)
    _slope.set_shader_parameter("time", _clock)
    _slope.set_shader_parameter("haze", track.mountain.sky.lerp(Color.WHITE, 0.7))
    _sky.set_shader_parameter("time", _clock)
    _sky.set_shader_parameter("aspect", size.x / maxf(1.0, size.y))
    _sky.set_shader_parameter("speed", run.speed / maxf(1.0, run.top_speed()))
    var wind := track.curve_at(run.z) * 0.6 - run.steer * 0.5
    _sky.set_shader_parameter("wind", clampf(wind, -1.0, 1.0))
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
    _camera_z = camera_z
    _camera_y = camera_y
    _horizon = horizon
    _focal = focal
    Drawings.haze = haze
    Drawings.fog = 0.0
    Drawings.clock = run.time

    Backdrop.draw(self, area, horizon, track.mountain, _backdrop_shift, _draw_sun)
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

    # From the back to the front: the band of snow and the grooves in it,
    # then what stands on the band behind it.
    # NOTE (mristin):
    # What stands on a band is drawn only after the band in front of it: its
    # shadow reaches onto that band, and the band, drawn later, cut the shadow
    # in half each time the skier crossed a segment, so it flickered
    # (2026-12-06).
    for n in range(SEGMENTS_AHEAD - 1, -1, -1):
        var near_y := _screen_y[n]
        var far_y := _screen_y[n + 1]
        Drawings.fog = _fog_of(n)
        if near_y > far_y and far_y < size.y:
            _draw_band(n, near_y, far_y)
            _draw_grooves(n)
        if n + 1 < SEGMENTS_AHEAD:
            _draw_standing(n + 1, by_segment)
    _draw_standing(0, by_segment)
    Drawings.fog = 0.0
    _draw_grains()
    _draw_cloud(run)
    _draw_speed_lines(run)


func _fog_of(n: int) -> float:
    return minf(0.6, float(n) / SEGMENTS_AHEAD * 0.75)


## Draw what stands on the segment [param n] ahead, and its edge poles.
func _draw_standing(n: int, by_segment: Dictionary) -> void:
    Drawings.fog = _fog_of(n)
    var segment := _first + n
    if by_segment.has(segment):
        var standing: Array = by_segment[segment]
        standing.sort_custom(_farther_first)
        for item: Variant in standing:
            _draw_item(item, _camera_z, _horizon, _focal, _camera_y, n)
    if segment % 6 == 0:
        for side: float in [-1.0, 1.0]:
            var at := Vector2(
                _screen_x[n] + side * (track.half_width + 0.6) * _scale[n], _screen_y[n]
            )
            Drawings.edge_pole(self, at, _scale[n])


## Where the point [param z], [param x] (metres), [param height] above the
## snow, is on the screen: x, y and the pixels per metre there; the pixels
## per metre are 0 when the point is not in view.
func _project(z: float, x: float, height: float) -> Vector3:
    var depth := z - _camera_z
    var n := int(floor(z / Track.SEGMENT)) - _first
    if depth < 1.0 or n < 0 or n >= SEGMENTS_AHEAD:
        return Vector3.ZERO
    var share := clampf((z - (_first + n) * Track.SEGMENT) / Track.SEGMENT, 0.0, 1.0)
    var scale := _focal / depth
    var ground := _horizon + (_camera_y - track.height_at(z)) * scale
    return Vector3(_middle_x(n, share, scale) + x * scale, ground - height * scale, scale)


## The grooves of the skis in the segment [param n]: a blue shadow on the
## side away from the sun and a lit lip on the side towards it.
func _draw_grooves(n: int) -> void:
    var from_z := (_first + n) * Track.SEGMENT
    var to_z := from_z + Track.SEGMENT
    for k: int in _trail.grooves.size():
        var lines: Array = _trail.grooves[k]
        var tuck := runs[k].tuck if k < runs.size() else 0.0
        var apart: float = _trail.apart[k] * (1.0 - 0.3 * tuck)
        for line: PackedVector3Array in lines:
            for i in line.size() - 1:
                var a := line[i]
                var b := line[i + 1]
                if a.x < from_z or a.x >= to_z:
                    continue
                for side: float in [-apart, apart]:
                    _draw_groove_piece(a, b, side)


func _draw_groove_piece(a: Vector3, b: Vector3, side: float) -> void:
    var pa := _project(a.x, a.y + side, 0.0)
    var pb := _project(b.x, b.y + side, 0.0)
    if pa.z <= 0.0 or pb.z <= 0.0:
        return
    var depth := (a.z + b.z) * 0.5
    var width_a := 0.035 * pa.z
    var width_b := 0.035 * pb.z
    var shade := Drawings.c(Color(0.55, 0.66, 0.84, 0.35 + 0.35 * depth))
    var lip := Drawings.c(Color(1.0, 1.0, 1.0, 0.5 + 0.3 * depth))
    # The shadow on the left wall (the sun shines from the right).
    draw_colored_polygon(
        PackedVector2Array(
            [
                Vector2(pa.x - width_a, pa.y),
                Vector2(pa.x + width_a * 0.3, pa.y),
                Vector2(pb.x + width_b * 0.3, pb.y),
                Vector2(pb.x - width_b, pb.y),
            ]
        ),
        shade
    )
    # The lit lip on the right.
    draw_colored_polygon(
        PackedVector2Array(
            [
                Vector2(pa.x + width_a * 0.3, pa.y),
                Vector2(pa.x + width_a * 0.9, pa.y),
                Vector2(pb.x + width_b * 0.9, pb.y),
                Vector2(pb.x + width_b * 0.3, pb.y),
            ]
        ),
        lip
    )


## The powder in the air: soft puffs that grow and fade, and crystals that
## twinkle in the sun.
func _draw_grains() -> void:
    for grain: PackedFloat32Array in _trail.grains:
        var at := _project(grain[SnowTrail.Z], grain[SnowTrail.X], grain[SnowTrail.H])
        if at.z <= 0.0:
            continue
        var age := grain[SnowTrail.AGE] / grain[SnowTrail.LIFE]
        if grain[SnowTrail.KIND] == SnowTrail.PUFF:
            var radius := grain[SnowTrail.SIZE] * (1.0 + 2.2 * age) * at.z
            var alpha := 0.6 * pow(1.0 - age, 1.4) * minf(1.0, age * 10.0)
            # Lit from the right: a little bluer on the shaded left.
            var tint := Color(0.97, 0.985, 1.0, alpha)
            draw_texture_rect(
                _puff, Rect2(at.x - radius, at.y - radius, radius * 2.0, radius * 2.0), false, tint
            )
        else:
            var twinkle := 0.5 + 0.5 * sin(_clock * 30.0 + grain[SnowTrail.SIZE] * 900.0)
            var radius := maxf(1.2, grain[SnowTrail.SIZE] * at.z)
            draw_circle(
                Vector2(at.x, at.y),
                radius,
                Color(1.0, 0.99, 0.94, (1.0 - age) * (0.4 + 0.6 * twinkle))
            )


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
    # NOTE (mristin):
    # A strip across the whole view per segment, cut into rows, each row
    # projected exactly as the things on the run; the slope shader paints the
    # piste, the berm and the deep snow from the world position in the UV
    # (see slope.gdshader), and reads the fog from the red of the colour.
    var near_z := (_first + n) * Track.SEGMENT
    var rows := clampi(ceili((near_y - far_y) / ROW_PIXELS), 1, 96)
    var points := PackedVector2Array()
    var uvs := PackedVector2Array()
    var colors := PackedColorArray()
    var fog := Color(Drawings.fog, 0.0, 0.0, 1.0)
    for row in rows + 1:
        var share := float(row) / rows
        var y := lerpf(near_y, far_y, share)
        var middle := lerpf(_screen_x[n], _screen_x[n + 1], share)
        var scale := lerpf(_scale[n], _scale[n + 1], share)
        if row > 0 and row < rows:
            var z := near_z + share * Track.SEGMENT
            scale = _focal / maxf(0.5, z - _camera_z)
            y = _horizon + (_camera_y - track.height_at(z)) * scale
            middle = _middle_x(n, share, scale)
        if row == 0:
            y += 1.0
        for x: float in [0.0, size.x]:
            points.append(Vector2(x, y))
            uvs.append(
                (
                    Vector2((x - middle) / scale, near_z + share * Track.SEGMENT)
                    + Vector2.ONE * SLOPE_OFFSET
                )
            )
            colors.append(fog)
    var indices := PackedInt32Array()
    for row in rows:
        var k := row * 2
        indices.append_array([k, k + 1, k + 3, k, k + 3, k + 2])
    RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, points, colors, uvs)


## The sun on its square, which the slope shader paints by its UV (around
## -SLOPE_OFFSET, -1..1): the disc of [param radius] in the middle, its
## halo out to four radii.
func _draw_sun(center: Vector2, radius: float) -> void:
    var half := radius * 4.0
    var points := PackedVector2Array()
    var uvs := PackedVector2Array()
    for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
        points.append(center + corner * half)
        uvs.append(corner - Vector2.ONE * SLOPE_OFFSET)
    draw_polygon(points, PackedColorArray([Color.WHITE]), uvs)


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
        var model: SkierModel = _models.get(run.skier)
        if model != null and is_instance_valid(model):
            Drawings.shadow(self, base, scale, 1.3)
            model.draw_on(self, base, scale, run.height)
        else:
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
            buddy.facing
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
            Trees.tree(
                self, base, scale, thing.what, thing.size, absi(hash(Vector2(thing.z, thing.x)))
            )
        RunThing.Kind.ROCK:
            Drawings.rock(self, base, scale, thing.size, absi(hash(Vector2(thing.z, thing.x))))
        RunThing.Kind.LOG:
            Drawings.fallen_log(self, base, scale, thing.radius)
        RunThing.Kind.KICKER:
            Drawings.kicker(self, base, scale, thing.radius)
        RunThing.Kind.STREAM:
            Drawings.stream(self, base, scale, thing.radius)
        RunThing.Kind.ITEM:
            Items.item(
                self,
                base,
                scale,
                thing.what,
                track.mountain.item_color,
                thing.height,
                Items.painting(track.mountain.id)
            )
        RunThing.Kind.FLAGS:
            Drawings.flags(self, base, scale)
        RunThing.Kind.BOOSTER:
            Drawings.booster(self, base, scale, thing.what)
        RunThing.Kind.HEART:
            Drawings.heart(self, base, scale)
        RunThing.Kind.HIDDEN:
            Items.hidden(self, base, scale, Items.painting(track.mountain.id, true))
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
