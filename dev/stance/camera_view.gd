extends Control

## Show the camera picture as the players see it (mirrored), with the joystick
## of each player, as in Baugenossen: the middle of the hips as a yellow dot,
## two dashed lines up and down where the full steer is to the left and to the
## right, and two dashed lines across: the standing height (above it, a jump)
## and the full tuck. No skeleton: it only clutters.
##
## For the stance experiment (dev/stance/record_stance.gd) only.

const YELLOW := Color(1.0, 0.8, 0.1)
const SHADOW := Color(0, 0, 0, 0.7)
const PLAYER_COLORS := [Color(1.0, 0.8, 0.1), Color("5ec8f2")]

var service: Node


func _process(_delta: float) -> void:
    queue_redraw()


func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0))
    if service == null:
        return
    var rect := _picture_rect()
    var texture: Texture2D = service.GetCameraTexture()
    if texture != null:
        # NOTE (mristin):
        # The picture is mirrored, as the players see it, and drawn whole,
        # letterboxed, so that the joystick lands on the body.
        draw_set_transform(Vector2(rect.end.x, rect.position.y), 0.0, Vector2(-1, 1))
        draw_texture_rect(texture, Rect2(Vector2.ZERO, rect.size), false)
        draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

    var count: int = service.GetPlayerCount()
    if count == 2:
        var middle := size.x / 2.0
        draw_line(Vector2(middle, 0), Vector2(middle, size.y), Color(1, 1, 1, 0.4), 2.0)
    for player in range(count):
        _draw_joystick(player, rect)


## The rectangle of the picture in the control, keeping the aspect ratio.
func _picture_rect() -> Rect2:
    var picture: Vector2 = service.GetPictureSize()
    var scale := minf(size.x / picture.x, size.y / picture.y)
    var shown := picture * scale
    return Rect2((size - shown) / 2.0, shown)


func _draw_joystick(player: int, rect: Rect2) -> void:
    var joystick: PackedFloat32Array = service.GetJoystick(player)
    if joystick.size() != 6:
        return
    var color: Color = PLAYER_COLORS[player]
    for i: int in [2, 3]:
        var x := rect.position.x + joystick[i] * rect.size.x
        _dashed(Vector2(x, rect.position.y), Vector2(x, rect.end.y), color)
    for i: int in [4, 5]:
        var y := rect.position.y + joystick[i] * rect.size.y
        _dashed(Vector2(rect.position.x, y), Vector2(rect.end.x, y), color)

    var at := rect.position + Vector2(joystick[0], joystick[1]) * rect.size
    draw_circle(at, 12.0, color)
    draw_arc(at, 12.0, 0.0, TAU, 24, Color.BLACK, 3.0)


func _dashed(from: Vector2, to: Vector2, color: Color) -> void:
    draw_dashed_line(from, to, SHADOW, 5.0, 10.0)
    draw_dashed_line(from, to, color, 3.0, 10.0)
