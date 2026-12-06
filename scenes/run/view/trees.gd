class_name Trees
extends RefCounted

## The trees and the rocks of the run (DESIGN.md, 6.1): painted where
## pictures exist ([code]scenes/run/view/trees/<kind>_<n>.png[/code] and
## [code]rock_<n>.png[/code], cut by dev/trees/make_trees.py), several of a
## kind so that the forest does not look uniform; otherwise drawn in code.

## How tall a painted tree of each kind stands, in metres (before its size).
const TREE_HEIGHTS := {
    "spruce": 7.0,
    "fir": 7.0,
    "larch": 7.5,
    "pine": 6.5,
    "cedar": 5.5,
    "juniper": 3.2,
    "birch": 6.5,
    "snow_gum": 5.5,
    "lenga": 5.5,
}

## How wide a painted rock lies, in metres (before its size).
const ROCK_WIDTH := 1.9

static var _pictures := {}


## A tree of the [param kind] (see [constant Mountain.TREES]); a painted
## kind shows its picture number [param variant] (wrapped around; every
## second round mirrored).
static func tree(
    canvas: CanvasItem, base: Vector2, s: float, kind: String, size: float, variant := 0
) -> void:
    var k := s * size
    if _painted(canvas, base, k, kind, variant):
        return
    Drawings.shadow(canvas, base, k, 2.4)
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
                Drawings.ellipse(
                    canvas, center, Vector2(layer.z, 0.42) * k, Drawings.c(Color("3a5a2a"))
                )
                Drawings.ellipse(
                    canvas,
                    center - Vector2(0, 0.18 * k),
                    Vector2(layer.z * 0.85, 0.2) * k,
                    Drawings.c(Drawings.SNOW)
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
                    Rect2(base + Vector2(-0.11, y) * k, Vector2(0.14, 0.1) * k),
                    Drawings.c(Drawings.OUTLINE)
                )
            Drawings.ellipse(
                canvas,
                base + Vector2(0, -4.4) * k,
                Vector2(1.3, 1.7) * k,
                Drawings.c(Color(0.55, 0.42, 0.5, 0.55))
            )
        "snow_gum":
            var trunk := PackedVector2Array()
            for p: Vector2 in [
                Vector2(-0.2, 0), Vector2(0.3, -1.2), Vector2(-0.1, -2.4), Vector2(0.4, -3.4)
            ]:
                trunk.append(base + p * k)
            canvas.draw_polyline(trunk, Drawings.c(Color("e8dccf")), maxf(1.0, 0.35 * k))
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
        Rect2(base + Vector2(-width * 0.5, -height) * k, Vector2(width, height) * k),
        Drawings.c(color)
    )


## A round crown, with snow on its top: [x, height, radius].
static func _blob(canvas: CanvasItem, base: Vector2, k: float, blob: Vector3, color: Color) -> void:
    var center := base + Vector2(blob.x, -blob.y) * k
    canvas.draw_circle(center, blob.z * k, Drawings.c(color.darkened(0.25)))
    canvas.draw_circle(center + Vector2(0, 0.06) * k, blob.z * 0.92 * k, Drawings.c(color))
    canvas.draw_circle(
        center + Vector2(0, -blob.z * 0.55) * k, blob.z * 0.5 * k, Drawings.c(Drawings.SNOW)
    )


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
        canvas.draw_colored_polygon(points, Drawings.c(green))
        Drawings.outline(canvas, points, k)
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
            Drawings.c(Drawings.SNOW)
        )
    var tip := base + Vector2(0, -(0.7 + (tiers - 1) * 1.25 + 2.4)) * k
    canvas.draw_circle(tip + Vector2(0, 0.25) * k, 0.25 * k, Drawings.c(Drawings.SNOW))


## Draw a painted tree of the [param kind], [param k] pixels a metre; false
## when the kind is not painted.
static func _painted(
    canvas: CanvasItem, base: Vector2, k: float, kind: String, variant: int
) -> bool:
    var pictures := _pictures_of(kind)
    if pictures.is_empty():
        return false
    var tall := float(TREE_HEIGHTS.get(kind, 6.0))
    _standing(canvas, base, k, pictures, variant, Vector2(0.0, tall))
    return true


## Draw a painted rock, [param k] pixels a metre; false when there are no
## pictures of rocks.
static func painted_rock(canvas: CanvasItem, base: Vector2, k: float, variant: int) -> bool:
    var pictures := _pictures_of("rock")
    if pictures.is_empty():
        return false
    _standing(canvas, base, k, pictures, variant, Vector2(ROCK_WIDTH, 0.0))
    return true


## The painted pictures of the [param kind] of tree (or of the rocks), or none.
static func _pictures_of(kind: String) -> Array[Texture2D]:
    if not _pictures.has(kind):
        var pictures: Array[Texture2D] = []
        while true:
            var path := "res://scenes/run/view/trees/%s_%d.png" % [kind, pictures.size()]
            if not ResourceLoader.exists(path):
                break
            pictures.append(load(path))
        _pictures[kind] = pictures
    return _pictures[kind]


## A painted tree or rock, [param metres] wide or tall (the other one 0:
## from the picture); its picture number [param variant] (wrapped around;
## every second round mirrored).
static func _standing(
    canvas: CanvasItem,
    base: Vector2,
    k: float,
    pictures: Array[Texture2D],
    variant: int,
    metres: Vector2
) -> void:
    var picture := pictures[variant % pictures.size()]
    var aspect := float(picture.get_width()) / picture.get_height()
    var tall := (metres.y if metres.y > 0.0 else metres.x / aspect) * k
    var wide := tall * aspect
    Drawings.shadow(canvas, base, 1.0, wide * 0.55)
    if (variant / pictures.size()) % 2 == 1:
        wide = -wide
    # Sunk a little, so that the snow at its foot lies on the slope.
    var rect := Rect2(base + Vector2(-wide * 0.5, -tall * 0.98), Vector2(wide, tall))
    canvas.draw_texture_rect(picture, rect, false, Color.WHITE.lerp(Drawings.haze, Drawings.fog))
