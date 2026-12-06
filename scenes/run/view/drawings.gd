class_name Drawings
extends RefCounted

## The pictures of the run drawn in code, until they are painted (DESIGN.md,
## presentation): the trees of each mountain, the rocks, the logs, the
## kickers, the things of the stories, the boosters, the hearts, the animals
## and the skiers.
##
## Every picture stands on the snow at [code]base[/code] (in pixels) and is
## drawn at [code]s[/code] pixels a metre; the far ones fade into the haze
## (see [member haze] and [member fog]).

const OUTLINE := Color(0.1, 0.12, 0.16)
const SNOW := Color(0.97, 0.98, 1.0)

## The colours of the skiers: [suit, helmet, mane].
const SKIER_COLORS := [
    [Color("e0457b"), Color("f2c14e"), Color("c8782a")],
    [Color("2f7fd8"), Color("f28c28"), Color("8a4a1a")],
]
const FUR := Color("e8b04a")

## The colours of the boosters.
const BOOSTER_COLORS := {
    "wax": Color("f2c14e"),
    "edges": Color("b8d8f0"),
    "springs": Color("6ad06a"),
    "mitten": Color("e03a3a"),
    "magnet": Color("c86ad8"),
}

## The painted animals: a strip of the frames of a walk (or a wing beat),
## facing right, by the id of the animal (see [method _animal_strip]).
const ANIMAL_FRAMES := 12
const ANIMAL_FRAME_SECONDS := 0.09

## The haze of the far things and how much of it (0 near, up to 0.6 far).
static var haze := Color("dfe9f5")
static var fog := 0.0

## The seconds of the game, for what bobs and flaps.
static var clock := 0.0

static var _animal_strips := {}
static var _buddy_strips := {}

## Where the skis of a painted buddy are in each frame of its strip, by id:
## a Vector2 per frame, (the middle between the skis, half the gap between
## them), across, in shares of the width of a frame from its middle.
static var _buddy_skis := {}


static func c(color: Color) -> Color:
    var faded := color.lerp(haze, fog)
    faded.a = color.a
    return faded


static func shadow(canvas: CanvasItem, base: Vector2, s: float, width: float) -> void:
    _ellipse(canvas, base, Vector2(width * 0.5 * s, width * 0.12 * s), Color(0.2, 0.3, 0.45, 0.22))


static func _ellipse(canvas: CanvasItem, center: Vector2, radii: Vector2, color: Color) -> void:
    if radii.x < 0.5 or radii.y < 0.3:
        return
    var points := PackedVector2Array()
    for k in 16:
        var angle := TAU * k / 16.0
        points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
    canvas.draw_colored_polygon(points, color)


static func _triangle(canvas: CanvasItem, a: Vector2, b: Vector2, d: Vector2, color: Color) -> void:
    canvas.draw_colored_polygon(PackedVector2Array([a, b, d]), color)


static func _outline(canvas: CanvasItem, points: PackedVector2Array, s: float) -> void:
    if s < 6.0:
        return
    var closed := points.duplicate()
    closed.append(points[0])
    canvas.draw_polyline(closed, c(OUTLINE), maxf(1.0, s * 0.035))


## A tree of the [param kind] (see [constant Mountain.TREES]).
static func tree(canvas: CanvasItem, base: Vector2, s: float, kind: String, size: float) -> void:
    var k := s * size
    shadow(canvas, base, k, 2.4)
    match kind:
        "spruce", "fir", "larch":
            var green := Color("2f5a3a")
            var slim := 1.0
            if kind == "fir":
                green = Color("2a4a50")
            elif kind == "larch":
                green = Color("8a8a4a")
                slim = 0.8
            _conifer(canvas, base, k, green, slim)
        "pine":
            _trunk(canvas, base, k, 0.3, 2.6, Color("6a4a32"))
            for blob: Vector3 in [
                Vector3(-0.8, 3.2, 1.1), Vector3(0.8, 3.4, 1.0), Vector3(0, 4.2, 1.2)
            ]:
                _blob(canvas, base, k, blob, Color("356a3e"))
        "cedar":
            _trunk(canvas, base, k, 0.4, 2.2, Color("6a4a32"))
            for layer: Vector3 in [
                Vector3(0, 1.6, 2.4), Vector3(0, 2.6, 2.0), Vector3(0, 3.5, 1.4)
            ]:
                var center := base + Vector2(layer.x, -layer.y) * k
                _ellipse(canvas, center, Vector2(layer.z, 0.42) * k, c(Color("3a5a2a")))
                _ellipse(
                    canvas, center - Vector2(0, 0.18 * k), Vector2(layer.z * 0.85, 0.2) * k, c(SNOW)
                )
        "juniper":
            for blob: Vector3 in [
                Vector3(-0.6, 0.6, 0.7), Vector3(0.5, 0.7, 0.8), Vector3(0, 1.1, 0.7)
            ]:
                _blob(canvas, base, k, blob, Color("4a6a4a"))
        "birch":
            _trunk(canvas, base, k, 0.22, 4.6, Color("f0ece4"))
            for mark in 5:
                var y := -0.6 - mark * 0.8
                canvas.draw_rect(
                    Rect2(base + Vector2(-0.11, y) * k, Vector2(0.14, 0.1) * k), c(OUTLINE)
                )
            _ellipse(
                canvas,
                base + Vector2(0, -4.4) * k,
                Vector2(1.3, 1.7) * k,
                c(Color(0.55, 0.42, 0.5, 0.55))
            )
        "snow_gum":
            var trunk := PackedVector2Array()
            for p: Vector2 in [
                Vector2(-0.2, 0), Vector2(0.3, -1.2), Vector2(-0.1, -2.4), Vector2(0.4, -3.4)
            ]:
                trunk.append(base + p * k)
            canvas.draw_polyline(trunk, c(Color("e8dccf")), maxf(1.0, 0.35 * k))
            for blob: Vector3 in [
                Vector3(-0.7, 3.6, 0.9), Vector3(0.9, 3.8, 0.9), Vector3(0.2, 4.4, 1.0)
            ]:
                _blob(canvas, base, k, blob, Color("7a8a5a"))
        "lenga":
            _trunk(canvas, base, k, 0.3, 2.4, Color("5a3a2a"))
            for blob: Vector3 in [
                Vector3(-0.8, 3.0, 1.1), Vector3(0.8, 3.1, 1.1), Vector3(0, 3.9, 1.2)
            ]:
                _blob(canvas, base, k, blob, Color("8a4a3a"))
        _:
            _conifer(canvas, base, k, Color("2f5a3a"), 1.0)


static func _trunk(
    canvas: CanvasItem, base: Vector2, k: float, width: float, height: float, color: Color
) -> void:
    canvas.draw_rect(
        Rect2(base + Vector2(-width * 0.5, -height) * k, Vector2(width, height) * k), c(color)
    )


## A round crown, with snow on its top: [x, height, radius].
static func _blob(canvas: CanvasItem, base: Vector2, k: float, blob: Vector3, color: Color) -> void:
    var center := base + Vector2(blob.x, -blob.y) * k
    canvas.draw_circle(center, blob.z * k, c(color.darkened(0.25)))
    canvas.draw_circle(center + Vector2(0, 0.06) * k, blob.z * 0.92 * k, c(color))
    canvas.draw_circle(center + Vector2(0, -blob.z * 0.55) * k, blob.z * 0.5 * k, c(SNOW))


static func _conifer(
    canvas: CanvasItem, base: Vector2, k: float, green: Color, slim: float
) -> void:
    _trunk(canvas, base, k, 0.32, 1.0, Color("5a3a28"))
    var tiers := 4
    for tier in tiers:
        var bottom := 0.7 + tier * 1.25
        var top := bottom + 2.4
        var half := (1.6 - tier * 0.32) * slim
        var left := base + Vector2(-half, -bottom) * k
        var right := base + Vector2(half, -bottom) * k
        var apex := base + Vector2(0, -top) * k
        var points := PackedVector2Array([left, right, apex])
        canvas.draw_colored_polygon(points, c(green))
        _outline(canvas, points, k)
        # Snow on the tips of the branches.
        var lift := Vector2(0, -0.32) * k
        canvas.draw_colored_polygon(
            PackedVector2Array(
                [
                    left + lift * 0.3,
                    base + Vector2(0, -bottom - 0.45) * k,
                    right + lift * 0.3,
                    right,
                    left
                ]
            ),
            c(SNOW)
        )
    var tip := base + Vector2(0, -(0.7 + (tiers - 1) * 1.25 + 2.4)) * k
    canvas.draw_circle(tip + Vector2(0, 0.25) * k, 0.25 * k, c(SNOW))


static func rock(canvas: CanvasItem, base: Vector2, s: float, size: float) -> void:
    var k := s * size
    shadow(canvas, base, k, 1.8)
    var points := PackedVector2Array(
        [
            base + Vector2(-0.9, 0) * k,
            base + Vector2(-0.7, -0.6) * k,
            base + Vector2(-0.2, -0.95) * k,
            base + Vector2(0.5, -0.8) * k,
            base + Vector2(0.9, -0.2) * k,
            base + Vector2(0.8, 0) * k,
        ]
    )
    canvas.draw_colored_polygon(points, c(Color("8a8a96")))
    _outline(canvas, points, k)
    (
        canvas
        . draw_colored_polygon(
            PackedVector2Array(
                [
                    base + Vector2(-0.68, -0.58) * k,
                    base + Vector2(-0.2, -0.95) * k,
                    base + Vector2(0.5, -0.8) * k,
                    base + Vector2(0.3, -0.62) * k,
                    base + Vector2(-0.3, -0.7) * k,
                ]
            ),
            c(SNOW)
        )
    )


static func fallen_log(canvas: CanvasItem, base: Vector2, s: float, half_length: float) -> void:
    var rect := Rect2(base + Vector2(-half_length, -0.55) * s, Vector2(half_length * 2.0, 0.55) * s)
    shadow(canvas, base, s, half_length * 2.0)
    canvas.draw_rect(rect, c(Color("7a4a2a")))
    canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 0.12 * s)), c(SNOW))
    for end: float in [-half_length, half_length]:
        var center := base + Vector2(end, -0.27) * s
        _ellipse(canvas, center, Vector2(0.14, 0.27) * s, c(Color("c89a6a")))
    if s > 6.0:
        canvas.draw_rect(rect, c(OUTLINE), false, maxf(1.0, s * 0.03))


static func kicker(canvas: CanvasItem, base: Vector2, s: float, half_width: float) -> void:
    var w := half_width * 0.8
    var ramp := PackedVector2Array(
        [
            base + Vector2(-w, 0) * s,
            base + Vector2(w, 0) * s,
            base + Vector2(w * 0.9, -0.7) * s,
            base + Vector2(-w * 0.9, -0.7) * s,
        ]
    )
    canvas.draw_colored_polygon(ramp, c(Color("eaf2fb")))
    canvas.draw_line(
        base + Vector2(-w * 0.9, -0.7) * s,
        base + Vector2(w * 0.9, -0.7) * s,
        c(Color("3a7ad8")),
        maxf(1.0, 0.12 * s)
    )
    canvas.draw_rect(
        Rect2(base + Vector2(-w, -0.7) * s, Vector2(w * 2.0, 0.7) * s),
        c(Color(0.55, 0.7, 0.9, 0.35))
    )
    for side: float in [-1.0, 1.0]:
        var foot := base + Vector2(side * (half_width + 0.3), 0) * s
        canvas.draw_line(foot, foot + Vector2(0, -1.8) * s, c(Color("2a5ac8")), maxf(1.0, 0.1 * s))
    # The jump sign: a yellow triangle on the left pole.
    var sign_at := base + Vector2(-(half_width + 0.3), -2.1) * s
    var sign_points := PackedVector2Array(
        [
            sign_at + Vector2(-0.4, 0.3) * s,
            sign_at + Vector2(0.4, 0.3) * s,
            sign_at + Vector2(0, -0.4) * s,
        ]
    )
    canvas.draw_colored_polygon(sign_points, c(Color("f2c14e")))
    _outline(canvas, sign_points, s)


static func stream(canvas: CanvasItem, base: Vector2, s: float, half_width: float) -> void:
    _ellipse(canvas, base, Vector2(half_width, 0.5) * s, c(Color("6aa8e0")))
    _ellipse(
        canvas,
        base + Vector2(0, -0.08) * s,
        Vector2(half_width * 0.8, 0.25) * s,
        c(Color("a8d4f4"))
    )


## A thing of the story of the mountain, floating above the snow (high up
## when [param air] is above 0: only a jump reaches it).
static func item(
    canvas: CanvasItem, base: Vector2, s: float, kind: String, color: Color, air: float
) -> void:
    var bob := sin(clock * 3.0 + base.x * 0.013) * 0.08
    var center := base + Vector2(0, -1.0 - air + bob) * s
    shadow(canvas, base, s, 1.0)
    var glow := 0.5 + 0.5 * sin(clock * 4.0 + base.x * 0.02)
    canvas.draw_circle(center, 0.85 * s, Color(1.0, 1.0, 0.8, 0.2 + 0.15 * glow))
    item_icon(canvas, center, 0.62 * s, kind, color)


## The picture of a thing of a story, in a circle of the [param r].
static func item_icon(
    canvas: CanvasItem, center: Vector2, r: float, kind: String, color: Color
) -> void:
    var fill := c(color)
    var ink := c(OUTLINE)
    var line := maxf(1.0, 0.1 * r)
    match kind:
        "mitten":
            canvas.draw_circle(center + Vector2(0.1, 0.0) * r, 0.62 * r, fill)
            canvas.draw_circle(center + Vector2(-0.62, -0.25) * r, 0.3 * r, fill)
            canvas.draw_rect(
                Rect2(center + Vector2(-0.5, 0.45) * r, Vector2(1.2, 0.4) * r), c(SNOW)
            )
            canvas.draw_arc(center + Vector2(0.1, 0.0) * r, 0.62 * r, PI, TAU, 12, ink, line)
        "bell":
            var bell := PackedVector2Array(
                [
                    center + Vector2(-0.45, -0.6) * r,
                    center + Vector2(0.45, -0.6) * r,
                    center + Vector2(0.75, 0.55) * r,
                    center + Vector2(-0.75, 0.55) * r,
                ]
            )
            canvas.draw_colored_polygon(bell, fill)
            _outline(canvas, bell, r * 3.0)
            canvas.draw_circle(center + Vector2(0, 0.7) * r, 0.18 * r, ink)
            canvas.draw_rect(
                Rect2(center + Vector2(-0.6, -0.85) * r, Vector2(1.2, 0.25) * r), c(Color("8a3a2a"))
            )
        "flower":
            for k in 6:
                var petal := center + Vector2.from_angle(TAU * k / 6.0) * 0.5 * r
                canvas.draw_circle(petal, 0.3 * r, fill)
            canvas.draw_circle(center, 0.25 * r, c(Color("f2c14e")))
        "cone":
            var cone := PackedVector2Array(
                [
                    center + Vector2(0, -0.85) * r,
                    center + Vector2(0.5, 0.0) * r,
                    center + Vector2(0, 0.85) * r,
                    center + Vector2(-0.5, 0.0) * r,
                ]
            )
            canvas.draw_colored_polygon(cone, fill)
            for k in 3:
                var y := (-0.4 + 0.4 * k) * r
                canvas.draw_line(
                    center + Vector2(-0.35, y), center + Vector2(0.35, y + 0.15 * r), ink, line
                )
        "fruit":
            canvas.draw_circle(center, 0.6 * r, fill)
            canvas.draw_circle(center + Vector2(-0.2, -0.2) * r, 0.15 * r, Color(1, 1, 1, 0.6))
            canvas.draw_line(
                center + Vector2(0, -0.55) * r, center + Vector2(0.1, -0.85) * r, ink, line
            )
            canvas.draw_circle(center + Vector2(0.3, -0.75) * r, 0.18 * r, c(Color("3a8a3a")))
        "feather":
            canvas.draw_line(
                center + Vector2(-0.6, 0.7) * r, center + Vector2(0.5, -0.7) * r, ink, line
            )
            var vane := PackedVector2Array(
                [
                    center + Vector2(-0.4, 0.45) * r,
                    center + Vector2(-0.3, -0.2) * r,
                    center + Vector2(0.5, -0.7) * r,
                    center + Vector2(0.25, 0.05) * r,
                ]
            )
            canvas.draw_colored_polygon(vane, fill)
        "hat":
            canvas.draw_rect(Rect2(center + Vector2(-0.85, 0.2) * r, Vector2(1.7, 0.25) * r), fill)
            canvas.draw_rect(Rect2(center + Vector2(-0.45, -0.5) * r, Vector2(0.9, 0.75) * r), fill)
            canvas.draw_rect(
                Rect2(center + Vector2(-0.45, 0.0) * r, Vector2(0.9, 0.15) * r), c(Color("d83a3a"))
            )
        "lantern":
            canvas.draw_circle(center, 0.62 * r, fill)
            canvas.draw_rect(
                Rect2(center + Vector2(-0.3, -0.8) * r, Vector2(0.6, 0.2) * r), c(Color("f2c14e"))
            )
            canvas.draw_rect(
                Rect2(center + Vector2(-0.3, 0.6) * r, Vector2(0.6, 0.2) * r), c(Color("f2c14e"))
            )
            canvas.draw_circle(center, 0.25 * r, Color(1.0, 0.95, 0.6, 0.8))
        "fish":
            var body := PackedVector2Array()
            for k in 12:
                var angle := TAU * k / 12.0
                body.append(center + Vector2(cos(angle) * 0.55, sin(angle) * 0.3) * r)
            canvas.draw_colored_polygon(body, fill)
            _triangle(
                canvas,
                center + Vector2(0.45, 0) * r,
                center + Vector2(0.9, -0.35) * r,
                center + Vector2(0.9, 0.35) * r,
                fill
            )
            canvas.draw_circle(center + Vector2(-0.3, -0.05) * r, 0.07 * r, ink)
        "star":
            var star := PackedVector2Array()
            for k in 10:
                var radius := 0.85 if k % 2 == 0 else 0.38
                star.append(center + Vector2.from_angle(-PI / 2.0 + TAU * k / 10.0) * radius * r)
            canvas.draw_colored_polygon(star, fill)
            _outline(canvas, star, r * 3.0)
        "wood":
            canvas.draw_rect(Rect2(center + Vector2(-0.8, -0.3) * r, Vector2(1.6, 0.6) * r), fill)
            _ellipse(
                canvas, center + Vector2(0.8, 0) * r, Vector2(0.15, 0.3) * r, c(Color("e0b080"))
            )
        "chocolate":
            canvas.draw_rect(Rect2(center + Vector2(-0.7, -0.5) * r, Vector2(1.4, 1.0) * r), fill)
            for k in 2:
                canvas.draw_line(
                    center + Vector2(-0.7 + 0.47 * (k + 1), -0.5) * r,
                    center + Vector2(-0.7 + 0.47 * (k + 1), 0.5) * r,
                    c(color.lightened(0.3)),
                    line
                )
            canvas.draw_line(
                center + Vector2(-0.7, 0) * r,
                center + Vector2(0.7, 0) * r,
                c(color.lightened(0.3)),
                line
            )
        "stone":
            _ellipse(canvas, center, Vector2(0.75, 0.5) * r, fill)
            _ellipse(
                canvas,
                center + Vector2(-0.2, -0.15) * r,
                Vector2(0.25, 0.12) * r,
                c(color.lightened(0.3))
            )
        _:
            canvas.draw_circle(center, 0.6 * r, fill)


static func flags(canvas: CanvasItem, base: Vector2, s: float) -> void:
    canvas.draw_line(base, base + Vector2(0, -1.6) * s, c(OUTLINE), maxf(1.0, 0.06 * s))
    _triangle(
        canvas,
        base + Vector2(0, -1.6) * s,
        base + Vector2(0.8, -1.35) * s,
        base + Vector2(0, -1.1) * s,
        c(Color("e03a3a"))
    )


static func edge_pole(canvas: CanvasItem, base: Vector2, s: float) -> void:
    canvas.draw_line(base, base + Vector2(0, -1.4) * s, c(Color("f07a20")), maxf(1.0, 0.09 * s))
    canvas.draw_line(
        base + Vector2(0, -1.4) * s, base + Vector2(0, -1.0) * s, c(OUTLINE), maxf(1.0, 0.09 * s)
    )


static func booster(canvas: CanvasItem, base: Vector2, s: float, kind: String) -> void:
    var bob := sin(clock * 2.4 + base.x * 0.01) * 0.12
    var center := base + Vector2(0, -1.3 + bob) * s
    var color: Color = BOOSTER_COLORS.get(kind, Color.WHITE)
    shadow(canvas, base, s, 1.2)
    canvas.draw_circle(center, 0.75 * s, c(Color(color.r, color.g, color.b, 0.3)))
    canvas.draw_arc(center, 0.75 * s, 0.0, TAU, 32, c(Color(1, 1, 1, 0.9)), maxf(1.0, 0.06 * s))
    canvas.draw_arc(
        center,
        0.6 * s,
        PI * 1.1 + clock,
        PI * 1.5 + clock,
        8,
        Color(1, 1, 1, 0.7),
        maxf(1.0, 0.05 * s)
    )
    booster_icon(canvas, center, 0.45 * s, kind)


## The picture of a booster, in a circle of the [param radius].
static func booster_icon(canvas: CanvasItem, center: Vector2, radius: float, kind: String) -> void:
    var color: Color = BOOSTER_COLORS.get(kind, Color.WHITE)
    var r := radius
    match kind:
        "wax":
            canvas.draw_rect(
                Rect2(center + Vector2(-0.8, -0.45) * r, Vector2(1.6, 0.9) * r), c(color)
            )
            canvas.draw_rect(
                Rect2(center + Vector2(-0.8, -0.45) * r, Vector2(1.6, 0.9) * r),
                c(OUTLINE),
                false,
                maxf(1.0, 0.1 * r)
            )
        "edges":
            canvas.draw_line(
                center + Vector2(-0.9, 0.5) * r,
                center + Vector2(0.9, -0.5) * r,
                c(OUTLINE),
                maxf(1.0, 0.35 * r)
            )
            canvas.draw_line(
                center + Vector2(-0.9, 0.35) * r,
                center + Vector2(0.9, -0.65) * r,
                c(Color.WHITE),
                maxf(1.0, 0.12 * r)
            )
        "springs":
            canvas.draw_rect(
                Rect2(center + Vector2(-0.5, -0.8) * r, Vector2(0.7, 0.8) * r), c(Color("3a3a48"))
            )
            var coil := PackedVector2Array()
            for k in 7:
                coil.append(center + Vector2(-0.15 + (0.3 if k % 2 == 0 else -0.3), k * 0.13) * r)
            canvas.draw_polyline(coil, c(color.darkened(0.3)), maxf(1.0, 0.15 * r))
        "mitten":
            canvas.draw_circle(center + Vector2(0, 0.1) * r, 0.6 * r, c(color))
            canvas.draw_circle(center + Vector2(-0.6, -0.15) * r, 0.28 * r, c(color))
            canvas.draw_rect(
                Rect2(center + Vector2(-0.5, 0.5) * r, Vector2(1.0, 0.35) * r), c(SNOW)
            )
        "magnet":
            canvas.draw_arc(
                center + Vector2(0, -0.1) * r, 0.55 * r, 0.0, PI, 12, c(color), maxf(1.0, 0.3 * r)
            )
            canvas.draw_arc(
                center + Vector2(0, -0.1) * r, 0.55 * r, PI, TAU, 12, c(color), maxf(1.0, 0.3 * r)
            )
            canvas.draw_rect(
                Rect2(center + Vector2(-0.7, -0.15) * r, Vector2(0.3, 0.3) * r), c(Color("e0e0e8"))
            )
            canvas.draw_rect(
                Rect2(center + Vector2(0.4, -0.15) * r, Vector2(0.3, 0.3) * r), c(Color("e0e0e8"))
            )


static func heart(canvas: CanvasItem, base: Vector2, s: float) -> void:
    var bob := sin(clock * 3.0 + base.x * 0.02) * 0.08
    var center := base + Vector2(0, -0.9 + bob) * s
    shadow(canvas, base, s, 0.8)
    heart_shape(canvas, center, 0.45 * s)


static func heart_shape(canvas: CanvasItem, center: Vector2, r: float) -> void:
    var points := PackedVector2Array()
    for k in 24:
        var t := TAU * k / 24.0
        var hx := 16.0 * pow(sin(t), 3)
        var hy := 13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t)
        points.append(center + Vector2(hx, -hy) * r / 16.0)
    canvas.draw_colored_polygon(points, c(Color("b8682a")))
    var closed := points.duplicate()
    closed.append(points[0])
    canvas.draw_polyline(closed, c(SNOW), maxf(1.0, r * 0.12))


static func hidden(canvas: CanvasItem, base: Vector2, s: float) -> void:
    var center := base + Vector2(0, -0.7 + sin(clock * 2.0) * 0.08) * s
    shadow(canvas, base, s, 0.7)
    var glow := 0.5 + 0.5 * sin(clock * 4.0)
    canvas.draw_circle(center, 0.55 * s, Color(1.0, 0.95, 0.5, 0.25 + 0.2 * glow))
    var star := PackedVector2Array()
    for k in 10:
        var radius := 0.4 if k % 2 == 0 else 0.17
        var angle := -PI / 2.0 + TAU * k / 10.0
        star.append(center + Vector2(cos(angle), sin(angle)) * radius * s)
    canvas.draw_colored_polygon(star, c(Color("f2c14e")))
    _outline(canvas, star, s)


## An animal of the [param id] (see [AnimalLooks]), walking to the
## [param facing] side (1 right, -1 left).
static func animal(
    canvas: CanvasItem, base: Vector2, s: float, id: String, facing: float, walking: bool
) -> void:
    var body := c(AnimalLooks.body(id))
    var detail := c(AnimalLooks.detail(id))
    var length := AnimalLooks.length(id)
    var height := AnimalLooks.height(id)
    var strip := _animal_strip(id)
    if strip != null:
        _painted_animal(canvas, base, s, strip, id, facing, walking)
        return
    if AnimalLooks.flies(id):
        var center := base + Vector2(0, -3.2) * s
        var flap := sin(clock * 9.0) * 0.5
        _ellipse(canvas, center, Vector2(length * 0.4, length * 0.18) * s, body)
        for side: float in [-1.0, 1.0]:
            _triangle(
                canvas,
                center + Vector2(side * 0.1, 0) * s,
                center + Vector2(side * length * 0.9, -flap * length) * s,
                center + Vector2(side * length * 0.3, 0.1) * s,
                body
            )
        canvas.draw_circle(
            center + Vector2(facing * length * 0.45, -0.05) * s, length * 0.13 * s, detail
        )
        shadow(canvas, base, s, length * 0.8)
        return
    shadow(canvas, base, s, length * 1.1)
    var leg_top := height * 0.55
    var step := sin(clock * 8.0) * 0.12 if walking else 0.0
    for k in 4:
        var lx := (-0.38 + 0.25 * k) * length
        var swing := step if k % 2 == 0 else -step
        canvas.draw_line(
            base + Vector2(lx, -leg_top) * s,
            base + Vector2(lx + swing, 0) * s,
            body.darkened(0.3),
            maxf(1.0, 0.09 * s)
        )
    var center := base + Vector2(0, -leg_top - height * 0.18) * s
    _ellipse(canvas, center, Vector2(length * 0.5, height * 0.25) * s, body)
    _ellipse(
        canvas,
        center + Vector2(0, height * 0.1) * s,
        Vector2(length * 0.35, height * 0.1) * s,
        detail
    )
    var head := center + Vector2(facing * length * 0.52, -height * 0.35) * s
    canvas.draw_circle(head, height * 0.2 * s, body)
    canvas.draw_circle(
        head + Vector2(facing * height * 0.12, height * 0.05) * s, height * 0.08 * s, detail
    )
    canvas.draw_circle(
        head + Vector2(facing * height * 0.05, -height * 0.05) * s,
        maxf(1.0, height * 0.035 * s),
        OUTLINE
    )


## The strip of the painted animal [param id], or null while it is not
## painted yet.
static func _animal_strip(id: String) -> Texture2D:
    return _strip(_animal_strips, "animals", id)


static func _strip(cache: Dictionary, folder: String, id: String) -> Texture2D:
    if not cache.has(id):
        var path := "res://scenes/run/view/%s/%s.png" % [folder, id]
        cache[id] = load(path) if ResourceLoader.exists(path) else null
    return cache[id]


## The size of the painted buddy [param id] in metres, across and up.
static func _buddy_size(id: String, strip: Texture2D) -> Vector2:
    var frame_size := Vector2(strip.get_width() / float(ANIMAL_FRAMES), strip.get_height())
    var tall := maxf(maxf(AnimalLooks.length(id) * 1.1, AnimalLooks.height(id) * 1.9), 0.95)
    if AnimalLooks.flies_along(id):
        tall = AnimalLooks.length(id) * 2.0 * frame_size.y / frame_size.x
    return Vector2(tall * frame_size.x / frame_size.y, tall)


## Where the skis of the buddy [param id] are now, seen [param facing] (as
## [method buddy] draws it): Vector2(how far the middle between them lies
## from the buddy, half the gap between them), across, in metres. A buddy
## without a painted strip keeps its skis under it, [param apart] from the
## middle.
static func buddy_skis(id: String, facing: float, apart: float) -> Vector2:
    var strip := _strip(_buddy_strips, "buddies", id)
    if strip == null:
        return Vector2(0.0, apart)
    if not _buddy_skis.has(id):
        _buddy_skis[id] = _measure_skis(strip)
    var frames: PackedVector2Array = _buddy_skis[id]
    # Between two frames, so that the grooves curve instead of stepping.
    var at := clock / ANIMAL_FRAME_SECONDS
    var frame := int(at) % ANIMAL_FRAMES
    var width := _buddy_size(id, strip).x
    var skis := frames[frame].lerp(frames[(frame + 1) % ANIMAL_FRAMES], at - floorf(at))
    return Vector2(skis.x * width * signf(facing + 0.001), skis.y * width)


## Find the skis in each frame of a buddy's strip: the red paint at the
## bottom (a long tail may hang lower), split at the widest gap into the left
## ski and the right one.
static func _measure_skis(strip: Texture2D) -> PackedVector2Array:
    var image := strip.get_image()
    if image.is_compressed():
        image.decompress()
    var width := image.get_width() / ANIMAL_FRAMES
    var height := image.get_height()
    var band := int(height * 0.08)
    var out := PackedVector2Array()
    for frame in ANIMAL_FRAMES:
        var bottom := -1
        for y in range(height - 1, -1, -1):
            for x in range(0, width, 2):
                if _ski_red(image.get_pixel(frame * width + x, y)):
                    bottom = y
                    break
            if bottom >= 0:
                break
        var columns: Array[int] = []
        if bottom >= 0:
            for x in width:
                for y in range(maxi(0, bottom - band), bottom + 1):
                    if _ski_red(image.get_pixel(frame * width + x, y)):
                        columns.append(x)
                        break
        if columns.is_empty():
            out.append(Vector2(0.0, 0.09))
            continue
        var split := columns.size()
        var gap := 0
        for i in columns.size() - 1:
            if columns[i + 1] - columns[i] > gap:
                gap = columns[i + 1] - columns[i]
                split = i + 1
        var left: Array[int] = columns.slice(0, split)
        var right: Array[int] = columns.slice(split)
        var middle_left: float = (left[0] + left[left.size() - 1]) * 0.5
        if gap <= 2 or right.is_empty():
            # The skis overlap, seen from aside: a usual stance.
            middle_left = (columns[0] + columns[columns.size() - 1]) * 0.5
            out.append(Vector2(middle_left / width - 0.5, 0.09))
            continue
        var middle_right: float = (right[0] + right[right.size() - 1]) * 0.5
        out.append(
            Vector2(
                (middle_left + middle_right) * 0.5 / width - 0.5,
                (middle_right - middle_left) * 0.5 / width
            )
        )
    return out


static func _ski_red(color: Color) -> bool:
    return color.a > 0.5 and color.r > 0.6 and color.g < 0.3 and color.b < 0.3


## A painted buddy, seen from behind on its skis with the yellow scarf: it
## sways (the strip), leans into the turns and looks towards the skier.
static func _painted_buddy(
    canvas: CanvasItem,
    base: Vector2,
    s: float,
    strip: Texture2D,
    id: String,
    lean: float,
    air: float,
    facing: float
) -> void:
    var frame_size := Vector2(strip.get_width() / float(ANIMAL_FRAMES), strip.get_height())
    var size := _buddy_size(id, strip) * s
    shadow(canvas, base, s, size.x / s * 0.6)
    var frame := int(clock / ANIMAL_FRAME_SECONDS) % ANIMAL_FRAMES
    var region := Rect2(Vector2(frame * frame_size.x, 0.0), frame_size)
    var tint := Color.WHITE.lerp(haze, fog)
    var mirror := Vector2(signf(facing + 0.001), 1.0)
    canvas.draw_set_transform(base + Vector2(0.0, -air * s), lean * 0.3, mirror)
    canvas.draw_texture_rect_region(
        strip, Rect2(Vector2(-size.x * 0.5, -size.y), size), region, tint
    )
    canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _painted_animal(
    canvas: CanvasItem,
    base: Vector2,
    s: float,
    strip: Texture2D,
    id: String,
    facing: float,
    walking: bool
) -> void:
    var frame_size := Vector2(strip.get_width() / float(ANIMAL_FRAMES), strip.get_height())
    var flies := AnimalLooks.flies(id)
    # The pictures show the whole animal: the antlers, the ears and the tail
    # stand out of the body which the rules know.
    var tall := maxf(AnimalLooks.height(id) * 1.9, 0.95)
    if flies:
        tall = AnimalLooks.length(id) * 2.0 * frame_size.y / frame_size.x
    var size := Vector2(tall * frame_size.x / frame_size.y, tall) * s
    var frame := 0
    if walking or flies:
        frame = int(clock / ANIMAL_FRAME_SECONDS) % ANIMAL_FRAMES
    var lift := 3.2 if flies else 0.0
    shadow(canvas, base, s, size.x / s * (0.5 if flies else 0.8))
    var region := Rect2(Vector2(frame * frame_size.x, 0.0), frame_size)
    var tint := Color.WHITE.lerp(haze, fog)
    canvas.draw_set_transform(
        base + Vector2(0.0, -lift * s), 0.0, Vector2(signf(facing + 0.001), 1.0)
    )
    canvas.draw_texture_rect_region(
        strip, Rect2(Vector2(-size.x * 0.5, -size.y), size), region, tint
    )
    canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## An animal of the mountain which skis along (see [Buddy]): on two little
## skis, with a red scarf, [param air] metres above the snow, leaning into the
## turns, waving its scarf when it leaves; a bird flies along.
static func buddy(
    canvas: CanvasItem,
    base: Vector2,
    s: float,
    id: String,
    lean: float,
    air: float,
    waving: bool,
    facing: float
) -> void:
    var strip := _strip(_buddy_strips, "buddies", id)
    if strip != null:
        _painted_buddy(canvas, base, s, strip, id, lean, air, facing)
        return
    if AnimalLooks.flies_along(id):
        animal(canvas, base + Vector2(0, -(air - 3.2)) * s, s, id, facing, true)
        return
    shadow(canvas, base, s, AnimalLooks.length(id) * 1.1)
    var length := AnimalLooks.length(id)
    var height := AnimalLooks.height(id)
    var lifted := base + Vector2(lean * 0.15, -air) * s
    # The skis, along its body, with their tips curled up.
    for k in 2:
        var y := (0.02 - 0.1 * k) * s
        var tail := lifted + Vector2(-0.75 * length * facing, 0) * s + Vector2(0, y)
        var tip := lifted + Vector2(0.75 * length * facing, 0) * s + Vector2(0, y)
        canvas.draw_line(tail, tip, c(Color("d83a3a")), maxf(1.5, 0.08 * s))
        canvas.draw_line(
            tip, tip + Vector2(0.12 * facing, -0.12) * s, c(Color("d83a3a")), maxf(1.5, 0.08 * s)
        )
    animal(canvas, lifted, s, id, facing, false)
    # The scarf at the neck, fluttering behind.
    var neck := lifted + Vector2(facing * length * 0.42, -height * 0.85) * s
    var flutter := sin(clock * (14.0 if waving else 8.0)) * 0.08
    canvas.draw_line(
        neck,
        neck + Vector2(-facing * (0.5 if waving else 0.35), -0.05 + flutter) * s,
        c(Color("f2c14e")),
        maxf(1.5, 0.1 * s)
    )


## The finish: a banner across the run between two poles.
static func finish(canvas: CanvasItem, base: Vector2, s: float, half_width: float) -> void:
    for side: float in [-1.0, 1.0]:
        var foot := base + Vector2(side * half_width, 0) * s
        canvas.draw_line(foot, foot + Vector2(0, -4.2) * s, c(OUTLINE), maxf(1.0, 0.2 * s))
    var squares := 24
    var width := half_width * 2.0 / squares
    for k in squares:
        for row in 2:
            var dark := (k + row) % 2 == 0
            canvas.draw_rect(
                Rect2(
                    base + Vector2(-half_width + k * width, -4.2 + row * 0.4) * s,
                    Vector2(width, 0.4) * s
                ),
                c(OUTLINE if dark else SNOW)
            )


## A skier seen from behind (DESIGN.md, 6.1): Leonie ([param index] 0) or Leo
## (1), leaning with the [param lean], crouched by the [param tuck], in the
## air at [param air] metres, tumbling by [param tumble] (0 standing, else the
## spin), with the looks of her [param abilities].
static func skier(
    canvas: CanvasItem,
    base: Vector2,
    s: float,
    index: int,
    lean: float,
    tuck: float,
    air: float,
    tumble: float,
    abilities: Abilities,
    alpha := 1.0
) -> void:
    var colors: Array = SKIER_COLORS[clampi(index, 0, 1)]
    var suit: Color = colors[0]
    var helmet: Color = colors[1]
    var mane: Color = colors[2]
    var fur := FUR
    if alpha < 1.0:
        suit = Color(1, 1, 1, alpha)
        helmet = Color(0.9, 0.95, 1.0, alpha)
        mane = Color(0.85, 0.9, 1.0, alpha)
        fur = Color(0.95, 0.97, 1.0, alpha)
    else:
        shadow(canvas, base, s, 1.3)
    var origin := base + Vector2(0, -air) * s
    # NOTE (mristin):
    # In a turn, the skier goes into her knees: the knees bend and push into
    # the turn (the inside knee more), the hips drop and the body leans in.
    var bend := maxf(tuck, 0.75 * absf(lean))
    var angle := lean * 0.25 + tumble
    canvas.draw_set_transform(origin, angle, Vector2.ONE)
    var crouch := 1.0 - 0.38 * bend
    var o := Vector2.ZERO
    var ink := Color(OUTLINE.r, OUTLINE.g, OUTLINE.b, alpha)
    var ski_color := Color("e8e8ee") if abilities.turns >= Abilities.LOOKS_FROM else Color("d83a3a")
    ski_color.a = alpha
    # The skis, pointing away from the camera.
    for side: float in [-1.0, 1.0]:
        var ski := Rect2(o + Vector2(side * 0.2 - 0.06, -0.6) * s, Vector2(0.12, 0.68) * s)
        canvas.draw_rect(ski, ski_color)
        if abilities.turns >= Abilities.LOOKS_FROM:
            canvas.draw_rect(
                Rect2(ski.position, Vector2(0.03 * s, ski.size.y)), Color(1.0, 0.85, 0.3, alpha)
            )
    # The boots, and the springs of the jumper.
    for side: float in [-1.0, 1.0]:
        canvas.draw_rect(
            Rect2(o + Vector2(side * 0.2 - 0.09, -0.3) * s, Vector2(0.18, 0.25) * s), ink
        )
        if abilities.jumps >= Abilities.LOOKS_FROM:
            var coil := PackedVector2Array()
            for k in 5:
                coil.append(
                    o + Vector2(side * 0.2 + (0.07 if k % 2 == 0 else -0.07), -0.05 + k * 0.025) * s
                )
            canvas.draw_polyline(coil, Color(0.4, 0.85, 0.4, alpha), maxf(1.0, 0.04 * s))
    # The legs, bent in a tuck.
    var hips := o + Vector2(lean * 0.12, -0.78 * crouch) * s
    for side: float in [-1.0, 1.0]:
        var inside := 1.0 if side * lean > 0.0 else 0.4
        var knee := o + Vector2(side * (0.2 + 0.1 * tuck) + lean * 0.22 * inside, -0.5 * crouch) * s
        var foot := o + Vector2(side * 0.2, -0.28) * s
        canvas.draw_line(foot, knee, suit.darkened(0.25), 0.2 * s)
        canvas.draw_line(knee, hips + Vector2(side * 0.12, 0) * s, suit.darkened(0.25), 0.22 * s)
    # The tail, with its tuft.
    var tail := PackedVector2Array(
        [
            hips + Vector2(0.05, 0) * s,
            hips + Vector2(0.25, 0.15) * s,
            hips + Vector2(0.42, 0.05) * s,
            hips + Vector2(0.5, -0.12) * s,
        ]
    )
    canvas.draw_polyline(tail, fur, 0.06 * s)
    canvas.draw_circle(hips + Vector2(0.5, -0.15) * s, 0.08 * s, mane)
    # The body, wider in a tuck.
    var top := hips + Vector2(0, -0.48 * crouch - 0.05) * s
    var width := 0.27 + 0.06 * tuck
    var body := PackedVector2Array(
        [
            hips + Vector2(-width, 0) * s,
            hips + Vector2(width, 0) * s,
            top + Vector2(width + 0.04, 0) * s,
            top + Vector2(-width - 0.04, 0) * s,
        ]
    )
    canvas.draw_colored_polygon(body, suit)
    if abilities.speed >= Abilities.LOOKS_FROM:
        for k in 2:
            var y := -0.12 - 0.14 * k
            canvas.draw_line(
                hips + Vector2(-width, y * crouch) * s,
                hips + Vector2(width, (y - 0.12) * crouch) * s,
                Color(1, 1, 1, alpha),
                0.05 * s
            )
    # The arms and the poles.
    for side: float in [-1.0, 1.0]:
        var shoulder := top + Vector2(side * (width + 0.02), 0.04) * s
        var hand := o + Vector2(side * (0.48 + 0.1 * tuck), -0.72 * crouch) * s
        canvas.draw_line(shoulder, hand, suit, 0.14 * s)
        canvas.draw_line(hand, hand + Vector2(side * 0.1, 0.75) * s, ink, maxf(1.0, 0.03 * s))
        canvas.draw_circle(hand, 0.07 * s, ink)
    # The head from behind: the mane, the helmet, the ears.
    var head := top + Vector2(0, -0.2 + 0.08 * tuck) * s
    canvas.draw_circle(head, (0.29 if index == 0 else 0.33) * s, mane)
    canvas.draw_circle(head + Vector2(0, -0.04) * s, 0.2 * s, fur)
    for side: float in [-1.0, 1.0]:
        canvas.draw_circle(head + Vector2(side * 0.17, -0.17) * s, 0.07 * s, fur)
        canvas.draw_circle(head + Vector2(side * 0.17, -0.17) * s, 0.035 * s, mane)
    canvas.draw_arc(head + Vector2(0, -0.02) * s, 0.2 * s, PI, TAU, 16, helmet, 0.14 * s)
    canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    if tumble != 0.0 and alpha >= 1.0:
        for k in 7:
            var angle_k := TAU * k / 7.0 + clock * 2.0
            canvas.draw_circle(
                base + Vector2(cos(angle_k) * 0.8, -0.5 + sin(angle_k) * 0.5) * s,
                (0.25 + 0.1 * sin(clock * 5.0 + k)) * s,
                Color(1, 1, 1, 0.85)
            )


## The rings of the boosters around the skier's feet, each shrinking as it
## runs out (DESIGN.md, 6.6).
static func booster_rings(
    canvas: CanvasItem, base: Vector2, s: float, boosters: Dictionary, seconds: float
) -> void:
    var ring := 0
    for kind: String in boosters.keys():
        var share := clampf(float(boosters[kind]) / seconds, 0.0, 1.0)
        var color: Color = BOOSTER_COLORS.get(kind, Color.WHITE)
        var radius := (0.75 + 0.14 * ring) * s
        var points := PackedVector2Array()
        var steps := maxi(2, int(40 * share))
        for k in steps + 1:
            var angle := -PI / 2.0 + TAU * share * k / steps
            points.append(base + Vector2(cos(angle) * radius, sin(angle) * radius * 0.3))
        canvas.draw_polyline(points, color, maxf(2.0, 0.06 * s))
        ring += 1
