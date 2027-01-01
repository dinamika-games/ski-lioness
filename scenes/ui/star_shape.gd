class_name StarShape
extends RefCounted

## A five-pointed star: gold when earned, a faint grey when not; painted
## when there is a picture (see Drawings.pickup), else drawn.


static func draw(canvas: CanvasItem, center: Vector2, radius: float, earned: bool) -> void:
    var picture := Drawings.pickup("star")
    if picture != null:
        # The painted star's points reach about as far as the drawn one's.
        var half := Vector2(radius, radius) * 1.12
        var tint := Color.WHITE if earned else Color(0.55, 0.55, 0.62, 0.3)
        canvas.draw_texture_rect(picture, Rect2(center - half, half * 2.0), false, tint)
        return
    var points := PackedVector2Array()
    for k in 10:
        var r := radius if k % 2 == 0 else radius * 0.45
        var angle := -PI / 2.0 + TAU * k / 10.0
        points.append(center + Vector2(cos(angle), sin(angle)) * r)
    if earned:
        canvas.draw_colored_polygon(points, Color("f2c14e"))
    else:
        canvas.draw_colored_polygon(points, Color(0.5, 0.5, 0.55, 0.25))
    var closed := points.duplicate()
    closed.append(points[0])
    canvas.draw_polyline(closed, Color("6a4a10") if earned else Color(0.4, 0.4, 0.45), 2.0)
