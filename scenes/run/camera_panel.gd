class_name CameraPanel
extends Control

## The camera panel of the run (DESIGN.md, section 12): the mirrored camera
## picture, the joystick of each player (the middle of the hips as a dot, the
## dashed lines of the full steer and of the standing height and the full
## tuck; DESIGN.md, 5.3), and the command word of the start gate, and of the
## run when a player stands too far, too close or out of the picture (5.4).

const PLAYER_COLORS := [Color(1.0, 0.8, 0.1), Color("5ec8f2")]

## The command word over the picture, or empty.
var command := ""

var _service: Node = null


## The command word of a stance status of the vision.
static func command_of(status: String) -> String:
    match status:
        "Absent":
            # TRANSLATORS: the command at the start gate when nobody is seen
            return TranslationServer.translate("STEP IN FRONT")
        "HipsHidden", "NoHeadroom", "TooClose":
            # TRANSLATORS: the command at the start gate when the player is too close
            return TranslationServer.translate("STEP BACK")
        "TooFar":
            # TRANSLATORS: the command at the start gate when the player is too far
            return TranslationServer.translate("COME CLOSER")
        "NarrowStance":
            # TRANSLATORS: the command at the start gate when the feet are too close together
            return TranslationServer.translate("FEET WIDER")
    # TRANSLATORS: the start gate is ready
    return TranslationServer.translate("READY")


## Whether the [param status] asks the player to move: closer, back or into
## the picture (told during the run, too).
static func asks_to_move(status: String) -> bool:
    return status in ["HipsHidden", "NoHeadroom", "TooFar", "TooClose"]


func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    _service = Game.vision()


func _process(_delta: float) -> void:
    queue_redraw()


func running() -> bool:
    return _service != null and bool(_service.call("IsRunning"))


func _draw() -> void:
    if not running():
        return
    var rect := Rect2(Vector2.ZERO, size)
    draw_rect(Rect2(rect.position + Vector2(5, 7), rect.size), Color(0, 0, 0, 0.3))
    draw_rect(rect, Color.BLACK)
    var texture: Texture2D = _service.call("GetCameraTexture")
    if texture != null:
        draw_set_transform(Vector2(rect.end.x, rect.position.y), 0.0, Vector2(-1, 1))
        draw_texture_rect(texture, Rect2(Vector2.ZERO, rect.size), false)
        draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    var count := int(_service.call("GetPlayerCount"))
    if count == 2:
        draw_line(Vector2(size.x / 2.0, 0), Vector2(size.x / 2.0, size.y), Color(1, 1, 1, 0.5), 2.0)
    for player in count:
        _draw_joystick(player, rect)
    draw_rect(rect, Color.WHITE, false, 3.0)
    if not command.is_empty():
        var font := ThemeDB.fallback_font
        var at := Vector2(0, size.y * 0.55)
        draw_string(
            font, at + Vector2(3, 3), command, HORIZONTAL_ALIGNMENT_CENTER, size.x, 48, Color.BLACK
        )
        draw_string(font, at, command, HORIZONTAL_ALIGNMENT_CENTER, size.x, 48, Color.WHITE)


func _draw_joystick(player: int, rect: Rect2) -> void:
    var joystick: PackedFloat32Array = _service.call("GetJoystick", player)
    if joystick.size() != 6:
        return
    var color: Color = PLAYER_COLORS[player]
    for i: int in [2, 3]:
        var x := rect.position.x + joystick[i] * rect.size.x
        _dashed(Vector2(x, rect.position.y), Vector2(x, rect.end.y), color)
    for i: int in [4, 5]:
        var y := rect.position.y + joystick[i] * rect.size.y
        _dashed(Vector2(rect.position.x, y), Vector2(rect.end.x, y), color)
    # NOTE (mristin):
    # The lines show even when the player is not seen (DESIGN.md, 5.3): they
    # tell the child where to stand.
    if is_nan(joystick[0]) or is_nan(joystick[1]):
        return
    var at := rect.position + Vector2(joystick[0], joystick[1]) * rect.size
    draw_circle(at, 10.0, color)
    draw_arc(at, 10.0, 0.0, TAU, 24, Color.BLACK, 3.0)


func _dashed(from: Vector2, to: Vector2, color: Color) -> void:
    draw_dashed_line(from, to, Color(0, 0, 0, 0.7), 4.0, 10.0)
    draw_dashed_line(from, to, color, 2.0, 10.0)
