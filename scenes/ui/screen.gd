class_name Screen
extends Control

## The base of the screens between the runs (DESIGN.md, 5.6): the players
## see themselves dimly, mirrored, behind the screen, every raised hand moves
## its own cursor, and holding it on a card presses it. The keyboard and the
## mouse work too.

const INK := Color("1e2a3a")
const PAPER := Color("fffaf0")

## The cards are this large by default.
const CARD := Vector2(300, 250)

## Leonie at the start gate, painted: on the start screen, and behind the
## story at the start of a level.
const LEONIE: Texture2D = preload("res://scenes/ui/leonie_start.jpg")

## The stamp of a mountain in the passport: red ink, a star on the top, peaks
## at the bottom and room for the name in the middle (cut by
## dev/pickups/make_pickups.py).
const STAMP: Texture2D = preload("res://scenes/ui/stamp.png")

var cursor: HandCursor = null

## The colour behind the mirror.
var background := Color("cfe0f0")


func _ready() -> void:
    set_anchors_preset(Control.PRESET_FULL_RECT)
    # The stamp and Mrs. Ibex are drawn much smaller than painted: without
    # their mipmaps they glitter.
    texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    size = get_viewport_rect().size
    Game.start()
    var service := Game.vision()
    if service != null:
        service.call("SetHandTracking", true)
    cursor = HandCursor.new()
    build()
    add_child(cursor)


## Build the screen: override.
func build() -> void:
    pass


func _process(_delta: float) -> void:
    queue_redraw()


func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO, size), background)
    if cursor != null:
        cursor.draw_mirror(self, size)
    draw_screen()


## Draw on the screen behind the cards: override.
func draw_screen() -> void:
    pass


## A row of cards centred at the height [param y]; the keys 1, 2, ... press them.
func add_row(buttons: Array[DwellButton], y: float, gap := 40.0) -> void:
    var width := 0.0
    for button in buttons:
        width += button.size.x
    width += gap * (buttons.size() - 1)
    var x := (size.x - width) * 0.5
    for k in buttons.size():
        var button := buttons[k]
        button.position = Vector2(x, y)
        if button.key == KEY_NONE and k < 9:
            button.key = (KEY_1 + k) as Key
        add_child(button)
        x += button.size.x + gap


func card(title: String, on_pressed: Callable, card_size := CARD) -> DwellButton:
    return DwellButton.make(title, card_size, on_pressed)


## The stamp around [param center], [param radius] pixels to its rim, a
## little transparent by [param alpha], as pressed in ink.
static func draw_stamp(canvas: CanvasItem, center: Vector2, radius: float, alpha := 1.0) -> void:
    var wide := radius * 2.0
    var tall := wide * STAMP.get_height() / STAMP.get_width()
    canvas.draw_texture_rect(
        STAMP,
        Rect2(center - Vector2(wide, tall) * 0.5, Vector2(wide, tall)),
        false,
        Color(1, 1, 1, alpha)
    )


## A title at the top of the screen, with a shadow.
func draw_title(text: String, y := 110.0, font_size := 64) -> void:
    draw_text_centered(text, y, font_size, INK)


func draw_text_centered(text: String, y: float, font_size: int, color: Color) -> void:
    var font := ThemeDB.fallback_font
    draw_string(
        font,
        Vector2(3, y + 3),
        text,
        HORIZONTAL_ALIGNMENT_CENTER,
        size.x,
        font_size,
        Color(1, 1, 1, 0.7)
    )
    draw_string(font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, color)


## Draw [param picture] over [param rect], cut to cover it without stretching.
static func draw_cover(
    canvas: CanvasItem, picture: Texture2D, rect: Rect2, color := Color.WHITE
) -> void:
    var whole := picture.get_size()
    var zoom := maxf(rect.size.x / whole.x, rect.size.y / whole.y)
    var shown := rect.size / zoom
    canvas.draw_texture_rect_region(picture, rect, Rect2((whole - shown) * 0.5, shown), color)


## A panel of paper behind text, so it reads over the mirror.
func draw_panel(rect: Rect2) -> void:
    draw_rect(Rect2(rect.position + Vector2(6, 8), rect.size), Color(0, 0, 0, 0.25))
    draw_rect(rect, Color(PAPER, 0.92))
    draw_rect(rect, INK, false, 3.0)


## The card of a skier: her name and three rows of pips, one per ability
## (DESIGN.md, section 9).
static func draw_skier_card(
    canvas: CanvasItem, at: Vector2, skier: int, abilities: Abilities
) -> void:
    var font := ThemeDB.fallback_font
    var rect := Rect2(at, Vector2(330, 170))
    canvas.draw_rect(Rect2(rect.position + Vector2(5, 7), rect.size), Color(0, 0, 0, 0.25))
    canvas.draw_rect(rect, Color(PAPER, 0.95))
    var colors: Array = Drawings.SKIER_COLORS[skier]
    var suit: Color = colors[0]
    canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 12)), suit)
    canvas.draw_rect(rect, INK, false, 3.0)
    # TRANSLATORS: the names of the two skiers, Leonie the lioness and Leo the lion
    var name := TranslationServer.translate("Leonie" if skier == 0 else "Leo")
    canvas.draw_string(font, at + Vector2(16, 46), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, INK)
    var labels := [ability_name("speed"), ability_name("turns"), ability_name("jumps")]
    for row in 3:
        var y := at.y + 78 + row * 30
        canvas.draw_string(
            font,
            Vector2(at.x + 16, y + 8),
            str(labels[row]),
            HORIZONTAL_ALIGNMENT_LEFT,
            -1,
            22,
            INK
        )
        var step := abilities.step_of(Abilities.KINDS[row])
        for pip in Abilities.MAX_STEP:
            var center := Vector2(at.x + 120 + pip * 20, y)
            if pip < step:
                canvas.draw_circle(center, 7.0, suit)
            canvas.draw_arc(center, 7.0, 0.0, TAU, 12, INK, 2.0)


## The name of an ability, translated.
static func ability_name(ability: String) -> String:
    match ability:
        "speed":
            # TRANSLATORS: the ability of the tuck, trained after a mountain
            return TranslationServer.translate("Speed")
        "turns":
            # TRANSLATORS: the ability of the lunge, trained after a mountain
            return TranslationServer.translate("Turns")
        "jumps":
            # TRANSLATORS: the ability of the jump, trained after a mountain
            return TranslationServer.translate("Jumps")
    return ability
