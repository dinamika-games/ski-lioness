class_name Items
extends RefCounted

## The things of the stories of the mountains on the run (DESIGN.md, 6.5):
## the thing the skier collects and the hidden souvenir, painted
## (dev/items/make_items.py) or, until they are, drawn in code.

static var _pictures := {}


## The painting of the thing of the story of the mountain [param mountain_id]
## (or, when [param souvenir], of its hidden souvenir), or null while it is
## not painted yet.
static func painting(mountain_id: String, souvenir := false) -> Texture2D:
    var id := mountain_id + ("_hidden" if souvenir else "")
    if not _pictures.has(id):
        var path := "res://scenes/run/view/items/%s.png" % id
        _pictures[id] = load(path) if ResourceLoader.exists(path) else null
    return _pictures[id]


## A thing of the story of the mountain, floating above the snow (high up
## when [param air] is above 0: only a jump reaches it).
static func item(
    canvas: CanvasItem,
    base: Vector2,
    s: float,
    kind: String,
    color: Color,
    air: float,
    picture: Texture2D = null
) -> void:
    var bob := sin(Drawings.clock * 3.0 + base.x * 0.013) * 0.08
    var center := base + Vector2(0, -1.0 - air + bob) * s
    Drawings.shadow(canvas, base, s, 1.0)
    var glow := 0.5 + 0.5 * sin(Drawings.clock * 4.0 + base.x * 0.02)
    canvas.draw_circle(center, 0.85 * s, Color(1.0, 1.0, 0.8, 0.2 + 0.15 * glow))
    icon(canvas, center, 0.62 * s, kind, color, picture)


## A painting fitted into a circle of [param r] around [param center].
static func _fitted(canvas: CanvasItem, center: Vector2, r: float, picture: Texture2D) -> void:
    var size := Vector2(picture.get_size())
    var half := size * (r / maxf(size.x, size.y))
    Drawings.picture(canvas, picture, Rect2(center - half, half * 2.0))


## The picture of a thing of a story, in a circle of the [param r]: its
## [param picture] once it is painted, drawn in code until then.
static func icon(
    canvas: CanvasItem,
    center: Vector2,
    r: float,
    kind: String,
    color: Color,
    picture: Texture2D = null
) -> void:
    if picture != null:
        _fitted(canvas, center, r * 1.25, picture)
        return
    var fill := Drawings.c(color)
    var ink := Drawings.c(Drawings.OUTLINE)
    var line := maxf(1.0, 0.1 * r)
    match kind:
        "mitten":
            canvas.draw_circle(center + Vector2(0.1, 0.0) * r, 0.62 * r, fill)
            canvas.draw_circle(center + Vector2(-0.62, -0.25) * r, 0.3 * r, fill)
            canvas.draw_rect(
                Rect2(center + Vector2(-0.5, 0.45) * r, Vector2(1.2, 0.4) * r),
                Drawings.c(Drawings.SNOW)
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
            Drawings.outline(canvas, bell, r * 3.0)
            canvas.draw_circle(center + Vector2(0, 0.7) * r, 0.18 * r, ink)
            canvas.draw_rect(
                Rect2(center + Vector2(-0.6, -0.85) * r, Vector2(1.2, 0.25) * r),
                Drawings.c(Color("8a3a2a"))
            )
        "flower":
            for k in 6:
                var petal := center + Vector2.from_angle(TAU * k / 6.0) * 0.5 * r
                canvas.draw_circle(petal, 0.3 * r, fill)
            canvas.draw_circle(center, 0.25 * r, Drawings.c(Color("f2c14e")))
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
            canvas.draw_circle(
                center + Vector2(0.3, -0.75) * r, 0.18 * r, Drawings.c(Color("3a8a3a"))
            )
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
                Rect2(center + Vector2(-0.45, 0.0) * r, Vector2(0.9, 0.15) * r),
                Drawings.c(Color("d83a3a"))
            )
        "lantern":
            canvas.draw_circle(center, 0.62 * r, fill)
            canvas.draw_rect(
                Rect2(center + Vector2(-0.3, -0.8) * r, Vector2(0.6, 0.2) * r),
                Drawings.c(Color("f2c14e"))
            )
            canvas.draw_rect(
                Rect2(center + Vector2(-0.3, 0.6) * r, Vector2(0.6, 0.2) * r),
                Drawings.c(Color("f2c14e"))
            )
            canvas.draw_circle(center, 0.25 * r, Color(1.0, 0.95, 0.6, 0.8))
        "fish":
            var body := PackedVector2Array()
            for k in 12:
                var angle := TAU * k / 12.0
                body.append(center + Vector2(cos(angle) * 0.55, sin(angle) * 0.3) * r)
            canvas.draw_colored_polygon(body, fill)
            Drawings.triangle(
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
            Drawings.outline(canvas, star, r * 3.0)
        "wood":
            canvas.draw_rect(Rect2(center + Vector2(-0.8, -0.3) * r, Vector2(1.6, 0.6) * r), fill)
            Drawings.ellipse(
                canvas,
                center + Vector2(0.8, 0) * r,
                Vector2(0.15, 0.3) * r,
                Drawings.c(Color("e0b080"))
            )
        "chocolate":
            canvas.draw_rect(Rect2(center + Vector2(-0.7, -0.5) * r, Vector2(1.4, 1.0) * r), fill)
            for k in 2:
                canvas.draw_line(
                    center + Vector2(-0.7 + 0.47 * (k + 1), -0.5) * r,
                    center + Vector2(-0.7 + 0.47 * (k + 1), 0.5) * r,
                    Drawings.c(color.lightened(0.3)),
                    line
                )
            canvas.draw_line(
                center + Vector2(-0.7, 0) * r,
                center + Vector2(0.7, 0) * r,
                Drawings.c(color.lightened(0.3)),
                line
            )
        "leaf":
            # A maple leaf: five points around the middle, the top one longest.
            var leaf := PackedVector2Array()
            for k in 10:
                var angle := -PI / 2.0 + TAU * k / 10.0
                var reach := 0.35
                if k % 2 == 0:
                    reach = 0.95 if k == 0 else 0.8
                leaf.append(center + Vector2.from_angle(angle) * reach * r)
            canvas.draw_colored_polygon(leaf, fill)
            Drawings.outline(canvas, leaf, r * 3.0)
            canvas.draw_line(center, center + Vector2(0, 0.95) * r, ink, line)
        "tie":
            var tie := PackedVector2Array(
                [
                    center + Vector2(-0.25, -0.85) * r,
                    center + Vector2(0.25, -0.85) * r,
                    center + Vector2(0.12, -0.55) * r,
                    center + Vector2(0.4, 0.55) * r,
                    center + Vector2(0.0, 0.9) * r,
                    center + Vector2(-0.4, 0.55) * r,
                    center + Vector2(-0.12, -0.55) * r,
                ]
            )
            canvas.draw_colored_polygon(tie, fill)
            Drawings.outline(canvas, tie, r * 3.0)
        _:
            canvas.draw_circle(center, 0.6 * r, fill)


## The hidden souvenir of the mountain: its [param picture] once it is
## painted, a star until then.
static func hidden(canvas: CanvasItem, base: Vector2, s: float, picture: Texture2D = null) -> void:
    var center := base + Vector2(0, -0.7 + sin(Drawings.clock * 2.0) * 0.08) * s
    Drawings.shadow(canvas, base, s, 0.7)
    var glow := 0.5 + 0.5 * sin(Drawings.clock * 4.0)
    canvas.draw_circle(center, 0.55 * s, Color(1.0, 0.95, 0.5, 0.25 + 0.2 * glow))
    if picture != null:
        _fitted(canvas, center, 0.5 * s, picture)
        return
    var star := PackedVector2Array()
    for k in 10:
        var radius := 0.4 if k % 2 == 0 else 0.17
        var angle := -PI / 2.0 + TAU * k / 10.0
        star.append(center + Vector2(cos(angle), sin(angle)) * radius * s)
    canvas.draw_colored_polygon(star, Drawings.c(Color("f2c14e")))
    Drawings.outline(canvas, star, s)
