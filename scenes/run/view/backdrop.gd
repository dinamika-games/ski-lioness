class_name Backdrop
extends RefCounted

## The horizon of a mountain: the sky, the far mountains, and the near hills
## with their trees, in layers which slide sideways at different speeds in the
## curves (DESIGN.md, 6.1). The far mountains are the real ones, painted over
## from a photo (scenes/run/view/backdrops/<id>.jpg, made by
## dev/backdrops/paint_backdrops.py), or else drawn: peaks with the landmark
## of the mountain. The run and the mountain screen share it.

## The top of a panorama fades into the sky over this share of its height.
const FADE := 0.25

static var _panoramas := {}
static var _credits := {}


## Draw the backdrop over the [param area], with the horizon at
## [param horizon] (in pixels from the top of the area) and the layers slid by
## [param shift] pixels.
##
## A [param sun] callable(center: Vector2, radius: float) draws the sun in its
## place (the run paints it in its shader); without, it is a plain disc.
##
## The painted panorama spans the width of the area; a screen with a title
## over the sky (the mountain screen) gives it a lower [param panorama_height]
## instead, and then it repeats to the sides.
static func draw(
    canvas: CanvasItem,
    area: Rect2,
    horizon: float,
    mountain: Mountain,
    shift: float,
    sun := Callable(),
    panorama_height := 0.0
) -> void:
    var sky := mountain.sky if mountain != null else Color("8fc4ec")
    var backdrop := mountain.backdrop if mountain != null else "round_peak"
    var top := sky.darkened(0.25)
    var bottom := sky.lerp(Color.WHITE, 0.6)
    if backdrop == "indoor":
        _indoor(canvas, area, horizon)
        return
    var bands := 12
    for k in bands:
        var y0 := area.position.y + (horizon - area.position.y) * k / bands
        var y1 := area.position.y + (horizon - area.position.y) * (k + 1) / bands
        canvas.draw_rect(
            Rect2(area.position.x, y0, area.size.x, y1 - y0 + 1.0),
            top.lerp(bottom, float(k) / bands)
        )
    var number := mountain.number if mountain != null else 1
    var picture := panorama(mountain.id if mountain != null else "")
    if picture != null:
        _panorama(canvas, area, horizon, shift * 0.25, picture, panorama_height)
    # The sun: behind the drawn mountains, but in front of the sky of a photo.
    var sun_center := Vector2(
        area.position.x + area.size.x * 0.82, area.position.y + horizon * 0.25
    )
    var sun_radius := area.size.y * 0.04
    if sun.is_valid():
        sun.call(sun_center, sun_radius)
    else:
        canvas.draw_circle(sun_center, sun_radius, Color(1.0, 0.98, 0.85, 0.9))
    if picture == null:
        var far := Color("8aa0c0").lerp(sky, 0.35)
        _ridge(canvas, area, horizon, shift * 0.25, area.size.y * 0.16, number, far, 7)
        _landmark(canvas, area, horizon, shift * 0.25, backdrop, sky)
    var near := Color("e8f0f8")
    _ridge(canvas, area, horizon, shift * 0.6, area.size.y * 0.07, number + 50, near, 5)
    if mountain != null and mountain.trees != "none":
        _tree_line(canvas, area, horizon, shift * 0.6, number, mountain.trees)


## The painted panorama of the mountain of [param id], or null if it has none.
static func panorama(id: String) -> Texture2D:
    if not _panoramas.has(id):
        var path := "res://scenes/run/view/backdrops/%s.jpg" % id
        _panoramas[id] = load(path) if id != "" and ResourceLoader.exists(path) else null
    return _panoramas[id]


## Who took the photo of the panorama of the mountain of [param id], and under
## which licence, as one line ("" if it has none), as the licence of the
## photo asks.
static func credit(id: String) -> String:
    if _credits.is_empty():
        var file := FileAccess.open("res://scenes/run/view/backdrops/credits.json", FileAccess.READ)
        if file != null:
            var data: Variant = JSON.parse_string(file.get_as_text())
            if data is Dictionary:
                _credits = data
    if not _credits.has(id):
        return ""
    var entry: Dictionary = _credits[id]
    return "%s, %s" % [str(entry.get("author", "")), str(entry.get("licence", ""))]


## The panorama down to the horizon, repeating so it can slide forever (the
## picture is joined with its mirror image, so it has no seam), the picture
## itself in the middle when not slid. Unless [param fixed_height] is given,
## one picture spans the area, reaching up to the top of the area if that is a
## little more, but never much higher: on a screen with a low horizon, it
## stays low under a high sky. Its top fades into the sky. Nothing is drawn
## outside the area (the cards of the world map are small).
static func _panorama(
    canvas: CanvasItem,
    area: Rect2,
    horizon: float,
    shift: float,
    picture: Texture2D,
    fixed_height: float
) -> void:
    var single := picture.get_width() * 0.5 / picture.get_height()
    var bottom := area.position.y + horizon + 2.0
    var spanning := area.size.x / single
    var height := clampf(horizon + 2.0, spanning, spanning * 1.15)
    if fixed_height > 0.0:
        height = fixed_height
    var width := height * single * 2.0
    var top := bottom - height
    var middle := (area.size.x - width * 0.5) * 0.5
    var x := area.position.x + fposmod(middle + shift, width) - width
    while x < area.end.x:
        # The top fades in, the rest is whole.
        _panorama_part(canvas, area, picture, Rect2(x, top, width, height), 0.0, FADE, 0.0, 1.0)
        _panorama_part(canvas, area, picture, Rect2(x, top, width, height), FADE, 1.0, 1.0, 1.0)
        x += width


## Draw the band from [param from] to [param to] (shares of the height) of a
## copy of the picture laid over [param copy], fading from [param alpha_from]
## to [param alpha_to], cut to the area.
static func _panorama_part(
    canvas: CanvasItem,
    area: Rect2,
    picture: Texture2D,
    copy: Rect2,
    from: float,
    to: float,
    alpha_from: float,
    alpha_to: float
) -> void:
    var left := maxf(copy.position.x, area.position.x)
    var right := minf(copy.end.x, area.end.x)
    var y_from := copy.position.y + copy.size.y * from
    var y_to := copy.position.y + copy.size.y * to
    var upper := maxf(y_from, area.position.y)
    var lower := minf(y_to, area.end.y)
    if right <= left or lower <= upper:
        return
    # A pixel in from the sides, or the filter blends in the other side of the
    # picture and draws a seam between two copies.
    var inset := 1.0 / picture.get_width()
    var u0 := lerpf(inset, 1.0 - inset, (left - copy.position.x) / copy.size.x)
    var u1 := lerpf(inset, 1.0 - inset, (right - copy.position.x) / copy.size.x)
    var v0 := (upper - copy.position.y) / copy.size.y
    var v1 := (lower - copy.position.y) / copy.size.y
    var a0 := lerpf(alpha_from, alpha_to, (upper - y_from) / (y_to - y_from))
    var a1 := lerpf(alpha_from, alpha_to, (lower - y_from) / (y_to - y_from))
    canvas.draw_polygon(
        PackedVector2Array(
            [
                Vector2(left, upper),
                Vector2(right, upper),
                Vector2(right, lower),
                Vector2(left, lower)
            ]
        ),
        PackedColorArray(
            [Color(1, 1, 1, a0), Color(1, 1, 1, a0), Color(1, 1, 1, a1), Color(1, 1, 1, a1)]
        ),
        PackedVector2Array([Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)]),
        picture
    )


## A ridge of peaks along the horizon, repeating so it can slide forever.
static func _ridge(
    canvas: CanvasItem,
    area: Rect2,
    horizon: float,
    shift: float,
    height: float,
    seed_number: int,
    color: Color,
    peaks: int
) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_number
    var heights: Array[float] = []
    for k in peaks:
        heights.append(rng.randf_range(0.35, 1.0))
    # NOTE (mristin):
    # The ridge repeats every width of the area, so it can slide forever.
    var period := area.size.x
    var y_base := area.position.y + horizon
    var points := PackedVector2Array()
    points.append(Vector2(area.position.x, y_base + 2.0))
    var steps := peaks * 8
    for k in steps + 1:
        var x := area.position.x + area.size.x * k / steps
        var u := fposmod(x - area.position.x - shift, period) / period * peaks
        var peak := heights[int(floorf(u)) % peaks]
        var t := u - floorf(u)
        var tip := 1.0 - absf(2.0 * t - 1.0)
        points.append(Vector2(x, y_base - height * peak * (0.3 + 0.7 * tip)))
    points.append(Vector2(area.end.x, y_base + 2.0))
    canvas.draw_colored_polygon(points, color)


static func _tree_line(
    canvas: CanvasItem, area: Rect2, horizon: float, shift: float, seed_number: int, trees: String
) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_number + 7
    var period := area.size.x
    var y := area.position.y + horizon
    var color := Color("3a5a4a").lerp(Color("c8d8e8"), 0.45)
    # Painted trees stand as soft pictures, in the haze of the distance.
    var pictures := Trees.distant(trees)
    var haze := Color(0.78, 0.85, 0.94, 0.9)
    var count := 60
    for k in count:
        var x := fposmod(shift + period * k / count + rng.randf_range(-8.0, 8.0), period)
        x += area.position.x
        var h := area.size.y * rng.randf_range(0.012, 0.03)
        if not pictures.is_empty():
            var picture := pictures[rng.randi() % pictures.size()]
            var tall := h * 1.5
            var wide := tall * picture.get_width() / picture.get_height()
            canvas.draw_texture_rect(
                picture, Rect2(x - wide * 0.5, y - tall * 0.97, wide, tall), false, haze
            )
        elif trees in ["spruce", "fir", "larch", "cedar"]:
            canvas.draw_colored_polygon(
                PackedVector2Array(
                    [Vector2(x - h * 0.35, y), Vector2(x + h * 0.35, y), Vector2(x, y - h)]
                ),
                color
            )
        else:
            canvas.draw_circle(Vector2(x, y - h * 0.4), h * 0.4, color)


static func _landmark(
    canvas: CanvasItem, area: Rect2, horizon: float, shift: float, backdrop: String, sky: Color
) -> void:
    var period := area.size.x
    var x := area.position.x + fposmod(area.size.x * 0.35 + shift, period)
    var y := area.position.y + horizon
    var h := area.size.y * 0.24
    var rock := Color("7a8296").lerp(sky, 0.2)
    var snow := Color("f4f8fc")
    match backdrop:
        "horn":
            _peak(canvas, x, y, h * 1.3, h * 0.55, rock, snow, 0.15)
        "twin_peaks":
            _peak(canvas, x - h * 0.3, y, h * 0.95, h * 0.35, rock, snow, -0.1)
            _peak(canvas, x + h * 0.3, y, h * 0.75, h * 0.32, rock, snow, 0.1)
        "volcano":
            _peak(canvas, x, y, h * 0.9, h * 1.3, rock, snow, 0.0)
        "round_peak":
            _ellipse_hill(canvas, x, y, h * 1.4, h * 0.7, rock.lerp(snow, 0.5))
        "table":
            (
                canvas
                . draw_colored_polygon(
                    PackedVector2Array(
                        [
                            Vector2(x - h * 1.6, y),
                            Vector2(x - h * 1.0, y - h * 0.6),
                            Vector2(x + h * 1.0, y - h * 0.6),
                            Vector2(x + h * 1.6, y),
                        ]
                    ),
                    Color("a08a6a").lerp(sky, 0.25)
                )
            )
        "jagged":
            for k in 5:
                _peak(
                    canvas,
                    x + (k - 2) * h * 0.4,
                    y,
                    h * (0.7 + 0.3 * sin(k * 1.7)),
                    h * 0.22,
                    rock,
                    snow,
                    0.0
                )
        "lake":
            _ellipse_hill(canvas, x, y, h * 1.2, h * 0.5, rock.lerp(snow, 0.4))
            (
                canvas
                . draw_colored_polygon(
                    PackedVector2Array(
                        [
                            Vector2(x - h * 1.3, y + 2.0),
                            Vector2(x + h * 1.5, y + 2.0),
                            Vector2(x + h * 1.1, y - h * 0.05),
                            Vector2(x - h * 0.9, y - h * 0.05),
                        ]
                    ),
                    Color("4a8ac8")
                )
            )
        "valley_town":
            _ellipse_hill(canvas, x, y, h * 1.4, h * 0.45, rock.lerp(snow, 0.4))
            for k in 9:
                canvas.draw_rect(
                    Rect2(x - h * 0.5 + k * h * 0.12, y - h * 0.08, h * 0.07, h * 0.06),
                    Color("c8a080")
                )
        "sea_ridge":
            canvas.draw_rect(
                Rect2(area.position.x, y - h * 0.08, area.size.x, h * 0.08), Color("5a9ad8")
            )
            _ellipse_hill(canvas, x, y, h * 1.2, h * 0.55, rock.lerp(snow, 0.45))
        "wall":
            _ellipse_hill(canvas, x, y, h * 1.6, h * 0.45, Color("a0a8a0").lerp(sky, 0.2))
            var wall := PackedVector2Array()
            for k in 13:
                wall.append(
                    Vector2(x - h * 1.3 + k * h * 0.22, y - h * (0.25 + 0.15 * sin(k * 0.9)))
                )
            canvas.draw_polyline(wall, Color("8a6a50"), maxf(2.0, h * 0.04))
            for k in range(0, 13, 4):
                canvas.draw_rect(
                    Rect2(wall[k] - Vector2(h * 0.04, h * 0.08), Vector2(h * 0.08, h * 0.08)),
                    Color("8a6a50")
                )


static func _peak(
    canvas: CanvasItem,
    x: float,
    y: float,
    height: float,
    half: float,
    rock: Color,
    snow: Color,
    lean: float
) -> void:
    var apex := Vector2(x + lean * half, y - height)
    canvas.draw_colored_polygon(
        PackedVector2Array([Vector2(x - half, y), Vector2(x + half, y), apex]), rock
    )
    var cap := 0.35
    (
        canvas
        . draw_colored_polygon(
            PackedVector2Array(
                [
                    apex,
                    apex.lerp(Vector2(x + half, y), cap),
                    apex.lerp(Vector2(x, y), cap * 0.8),
                    apex.lerp(Vector2(x - half, y), cap),
                ]
            ),
            snow
        )
    )


static func _ellipse_hill(
    canvas: CanvasItem, x: float, y: float, half: float, height: float, color: Color
) -> void:
    var points := PackedVector2Array()
    for k in 17:
        var angle := PI * k / 16.0
        points.append(Vector2(x - cos(angle) * half, y - sin(angle) * height))
    canvas.draw_colored_polygon(points, color)


static func _indoor(canvas: CanvasItem, area: Rect2, horizon: float) -> void:
    canvas.draw_rect(Rect2(area.position, Vector2(area.size.x, horizon + 2.0)), Color("9aa0aa"))
    for k in 8:
        var y := area.position.y + horizon * k / 8.0
        canvas.draw_line(Vector2(area.position.x, y), Vector2(area.end.x, y), Color("7a808a"), 3.0)
        for light in 6:
            canvas.draw_circle(
                Vector2(area.position.x + area.size.x * (light + 0.5) / 6.0, y + 6.0),
                4.0 + 2.0 * k,
                Color(1.0, 1.0, 0.9, 0.8)
            )
