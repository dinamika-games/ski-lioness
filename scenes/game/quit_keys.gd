extends Node

## Escape twice quickly, on any screen, saves the game and quits; so does
## closing the window (DESIGN.md, section 11).

## The second escape within this many seconds of the first quits.
const DOUBLE_SECONDS := 0.5

var _last_escape := -INF


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    get_tree().auto_accept_quit = false


func _input(event: InputEvent) -> void:
    var key := event as InputEventKey
    if key == null or not key.pressed or key.echo or key.keycode != KEY_ESCAPE:
        return
    var now := Time.get_ticks_msec() / 1000.0
    if now - _last_escape <= DOUBLE_SECONDS:
        get_viewport().set_input_as_handled()
        Game.quit()
        return
    _last_escape = now


func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_CLOSE_REQUEST:
        Game.quit()
