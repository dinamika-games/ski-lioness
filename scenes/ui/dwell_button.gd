class_name DwellButton
extends Control

## A big card of the screens, which a hand clicks by holding its cursor (see
## [HandCursor]) still over it for [constant DWELL_SECONDS]: frost creeps
## around the card meanwhile and snow piles up in it (dwell_frost.gdshader;
## DESIGN.md, 5.6). The card itself is a sheet of paper with a cap of snow,
## which lifts and glows gold under a hand (card_face.gdshader). The mouse
## clicks it, too, and so does the keyboard: the [member key] (e.g., 1 to 6),
## or Enter when it is the only card.
##
## The card shows a title, an optional detail (a second line), an optional
## colour (a band at the top), optional stars, and an optional drawing (a
## Callable which draws into the box at the top of the card).

signal pressed

## Every card is in this group, so that the cursor sees which one a hand
## presses (see [method HandCursor.pressing]).
const GROUP := "dwell_buttons"

## The hand holds still this long to click.
const DWELL_SECONDS := 2.0

## The face lies this far around the card, for its shadow and its glow.
const _FACE_MARGIN := 24.0

## The card lights up (and fades) in about this many seconds.
const _LIGHT_SECONDS := 0.15

## The frost lies this far around the card, in pixels.
const _FROST_MARGIN := 26.0

const _FROST := preload("res://scenes/ui/dwell_frost.gdshader")
const _FACE := preload("res://scenes/ui/card_face.gdshader")
const _INK := Color("1e2a3a")

var title := ""
var detail := ""
var band := Color.TRANSPARENT
var enabled := true

## The stars to show, -1 for none.
var stars := -1

## Draws the picture of the card: func(canvas: CanvasItem, box: Rect2).
var picture := Callable()

## A key which presses the card, or KEY_NONE.
var key := KEY_NONE

## How far the hand has held still, in [0, 1].
var progress := 0.0

var _mouse_inside := false
var _frost: ColorRect = null
var _face: ColorRect = null

## How lit the card is now, eased towards 1 under a hand and 0 without.
var _lit := 0.0


static func make(card_title: String, card_size: Vector2, on_pressed: Callable) -> DwellButton:
    var button := DwellButton.new()
    button.title = card_title
    button.custom_minimum_size = card_size
    button.size = card_size
    button.pressed.connect(on_pressed)
    return button


func _ready() -> void:
    add_to_group(GROUP)
    mouse_filter = Control.MOUSE_FILTER_STOP
    mouse_entered.connect(func() -> void: _mouse_inside = true)
    mouse_exited.connect(func() -> void: _mouse_inside = false)
    _face = ColorRect.new()
    _face.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _face.show_behind_parent = true
    _face.material = ShaderMaterial.new()
    (_face.material as ShaderMaterial).shader = _FACE
    (_face.material as ShaderMaterial).set_shader_parameter("seed", randf() * 10.0)
    add_child(_face)
    _frost = ColorRect.new()
    _frost.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _frost.material = ShaderMaterial.new()
    (_frost.material as ShaderMaterial).shader = _FROST
    _frost.visible = false
    add_child(_frost)


func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouseButton:
        var click: InputEventMouseButton = event
        if click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
            accept_event()
            press()


func _unhandled_key_input(event: InputEvent) -> void:
    if key == KEY_NONE or not is_visible_in_tree():
        return
    var key_event: InputEventKey = event
    if key_event.pressed and not key_event.echo and key_event.physical_keycode == key:
        get_viewport().set_input_as_handled()
        press()


func _process(delta: float) -> void:
    if is_visible_in_tree() and enabled and _hand_inside():
        progress += delta / DWELL_SECONDS
        if progress >= 1.0:
            progress = 0.0
            press()
    else:
        progress = 0.0
    var target := 1.0 if enabled and hovered() else 0.0
    _lit = move_toward(_lit, target, delta / _LIGHT_SECONDS)
    _show_face()
    _show_frost()
    queue_redraw()


## The paper of the card, lit as far as [member _lit].
func _show_face() -> void:
    var rect := Rect2(Vector2.ZERO, size).grow(_FACE_MARGIN)
    _face.position = rect.position
    _face.size = rect.size
    var material := _face.material as ShaderMaterial
    material.set_shader_parameter("size", rect.size)
    material.set_shader_parameter("margin", _FACE_MARGIN)
    material.set_shader_parameter("lit", ease(_lit, -2.0))
    material.set_shader_parameter("enabled", 1.0 if enabled else 0.0)
    material.set_shader_parameter("band", band)


## Frost and snow on the card, as far as the dwell came.
func _show_frost() -> void:
    _frost.visible = progress > 0.0
    if not _frost.visible:
        return
    var rect := Rect2(Vector2.ZERO, size).grow(_FROST_MARGIN)
    _frost.position = rect.position
    _frost.size = rect.size
    var material := _frost.material as ShaderMaterial
    material.set_shader_parameter("progress", progress)
    material.set_shader_parameter("size", rect.size)
    material.set_shader_parameter("margin", _FROST_MARGIN)


func press() -> void:
    if not enabled:
        return
    progress = 0.0
    pressed.emit()


func hovered() -> bool:
    return _hand_inside() or (_mouse_inside and not HandCursor.by_hand)


func _hand_inside() -> bool:
    var rect := get_global_rect()
    for point in HandCursor.points():
        if rect.has_point(point):
            return true
    return false


func _draw() -> void:
    # The paper, its band and its outline are the face (card_face.gdshader).
    var font := ThemeDB.fallback_font
    var top := 24.0
    var box_height := 0.0
    if picture.is_valid():
        box_height = size.y * 0.45
        picture.call(self, Rect2(12, top, size.x - 24, box_height))
        top += box_height + 6
    elif stars >= 0:
        _draw_stars(Vector2(size.x * 0.5, top + 26))
        top += 56
    var title_size := 30 if size.x >= 260 else 24
    var lines := _wrap(font, title, size.x - 28, title_size)
    if box_height == 0.0 and stars < 0:
        top = (
            (size.y - lines.size() * (title_size + 6) - (30 if not detail.is_empty() else 0)) * 0.5
        )
    for line in lines:
        top += title_size + 4
        draw_string(
            font,
            Vector2(14, top),
            line,
            HORIZONTAL_ALIGNMENT_CENTER,
            size.x - 28,
            title_size,
            _INK if enabled else Color(_INK, 0.5)
        )
    if not detail.is_empty():
        var detail_size := 22
        for line in _wrap(font, detail, size.x - 28, detail_size):
            top += detail_size + 6
            draw_string(
                font,
                Vector2(14, top),
                line,
                HORIZONTAL_ALIGNMENT_CENTER,
                size.x - 28,
                detail_size,
                Color(_INK, 0.75)
            )
    if picture.is_valid() and stars >= 0:
        _draw_stars(Vector2(size.x * 0.5, size.y - 30))


func _draw_stars(center: Vector2) -> void:
    for k in 3:
        var at := center + Vector2((k - 1) * 44.0, 0)
        StarShape.draw(self, at, 20.0, k < stars)


static func _wrap(font: Font, text: String, width: float, font_size: int) -> Array[String]:
    var lines: Array[String] = []
    var line := ""
    for word in text.split(" "):
        var tried := word if line.is_empty() else line + " " + word
        if font.get_string_size(tried, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
            if not line.is_empty():
                lines.append(line)
            line = word
        else:
            line = tried
    if not line.is_empty():
        lines.append(line)
    return lines
