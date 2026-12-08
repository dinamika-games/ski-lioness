class_name MountainScreen
extends Screen

## The mountain (DESIGN.md, section 12): its picture with its landmark, its
## name, the local friend's welcome, the five levels in their colours with
## their stars, the fun fact told by the local friend, and the way back to the
## world map.

## How long the welcome of a new mountain shows.
const WELCOME_SECONDS := 4.0

var _mountain: Mountain = null
var _shown := 0.0


func build() -> void:
    _mountain = Game.mountain()
    var buttons: Array[DwellButton] = []
    for level in range(1, Tour.LEVELS_PER_MOUNTAIN + 1):
        var button := card(level_name(level), _on_level.bind(level), Vector2(270, 260))
        button.band = level_color(_mountain, level)
        button.stars = Game.tour.stars_of(_mountain.id)[level - 1]
        button.enabled = Game.tour.level_open(_mountain.id, level)
        if not button.enabled:
            # TRANSLATORS: a level which opens when the one before is skied to the bottom
            button.detail = tr("(closed)")
        buttons.append(button)
    add_row(buttons, 560.0, 24.0)
    # TRANSLATORS: a card back to the world map
    var back := card(tr("World map"), _on_world_map, Vector2(240, 130))
    back.key = KEY_ESCAPE
    back.position = Vector2(30, size.y - 160)
    add_child(back)


func _on_level(level: int) -> void:
    Game.ski_level(level)


func _on_world_map() -> void:
    Game.goto(Game.WORLD_MAP)


func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
        _on_world_map()


func _process(delta: float) -> void:
    super._process(delta)
    _shown += delta


static func level_name(level: int) -> String:
    match level:
        1:
            # TRANSLATORS: the first level of every mountain
            return TranslationServer.translate("Warm-up")
        2:
            # TRANSLATORS: the second level of every mountain
            return TranslationServer.translate("Slalom in the forest")
        3:
            # TRANSLATORS: the third level of every mountain
            return TranslationServer.translate("Jumps")
        4:
            # TRANSLATORS: the fourth level of every mountain, through patches of fog
            return TranslationServer.translate("In the fog")
    # TRANSLATORS: the fifth level of every mountain, from the very top
    return TranslationServer.translate("The summit run")


## The colour of a level, as on the piste maps: green, blue, red or black.
static func level_color(mountain: Mountain, level: int) -> Color:
    var green := Color("3aa04a")
    var blue := Color("2a6ad8")
    var red := Color("d83a3a")
    var black := Color("2a2a2a")
    match level:
        1:
            return green if mountain.snowflakes == 1 else blue
        2:
            return blue if mountain.snowflakes <= 2 else red
        5:
            return red if mountain.snowflakes <= 2 else black
    return red


func draw_screen() -> void:
    var top := Rect2(0, 0, size.x, 500)
    # The panorama stays below the name and the country, low on the horizon,
    # as on the run.
    Backdrop.draw(self, top, 400.0, _mountain, 0.0, Callable(), 230.0)
    draw_rect(Rect2(0, 400, size.x, size.y - 400), Color(0.96, 0.98, 1.0, 0.8))
    # The photographer of the panorama, as the licence of the photo asks
    # (CREDITS.md lists the sources and the licences).
    var photo := Backdrop.credit(_mountain.id)
    if photo != "":
        # TRANSLATORS: under the painted panorama, e.g., "Painted after a photo by Tiob, CC0"
        var credit := tr("Painted after a photo by {credit}").format({"credit": photo})
        var at := Vector2(0, 366)
        var font_size := 16
        draw_string_outline(
            ThemeDB.fallback_font,
            at,
            credit,
            HORIZONTAL_ALIGNMENT_RIGHT,
            size.x - 16,
            font_size,
            4,
            Color(0.12, 0.17, 0.3, 0.6)
        )
        draw_string(
            ThemeDB.fallback_font,
            at,
            credit,
            HORIZONTAL_ALIGNMENT_RIGHT,
            size.x - 16,
            font_size,
            Color(1, 1, 1, 0.9)
        )
    draw_title(tr(_mountain.name), 100.0, 72)
    var font := ThemeDB.fallback_font
    draw_string(
        font, Vector2(0, 160), tr(_mountain.country), HORIZONTAL_ALIGNMENT_CENTER, size.x, 36, INK
    )
    var panel := Rect2(size.x * 0.5 - 600, 410, 1200, 120)
    draw_panel(panel)
    # The story of the mountain, and how much of it is done.
    var found := Game.tour.story_found(_mountain.id)
    var total := Tour.story_total(_mountain)
    # TRANSLATORS: the progress of the story on the mountain screen, e.g., "Found: 12 of 80"
    var progress := tr("Found: {found} of {total}").format({"found": found, "total": total})
    var text := tr(_mountain.story_intro) + "  " + progress
    if _shown < WELCOME_SECONDS and Game.tour.total_stars(_mountain.id) == 0:
        # TRANSLATORS: the local friend welcomes, e.g., "The ibex says: welcome to Davos!"
        text = tr("The {friend} says: welcome to {mountain}!").format(
            {"friend": tr(_mountain.friend.replace("_", " ")), "mountain": tr(_mountain.name)}
        )
    var lines := DwellButton._wrap(font, text, panel.size.x - 40, 30)
    var y := panel.position.y + 48
    for line in lines:
        draw_string(
            font,
            Vector2(panel.position.x + 20, y),
            line,
            HORIZONTAL_ALIGNMENT_CENTER,
            panel.size.x - 40,
            30,
            INK
        )
        y += 38
    _draw_fact(font)
    for skier in Game.players:
        Screen.draw_skier_card(
            self,
            Vector2(size.x - 360 - skier * 350, size.y - 195),
            skier,
            Game.tour.abilities[skier]
        )


## The fun fact, told by the local friend, at the bottom between the card back
## to the world map and the cards of the skiers (two of them leave room up to
## x = 1210).
func _draw_fact(font: Font) -> void:
    if _mountain.fact == "":
        return
    var panel := Rect2(300, size.y - 180, 880, 150)
    draw_panel(panel)
    # TRANSLATORS: the local friend tells the fun fact of the mountain, e.g., "The kea says:"
    var says := tr("The {friend} says:").format({"friend": tr(_mountain.friend.replace("_", " "))})
    draw_string(
        font, panel.position + Vector2(24, 44), says, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, INK
    )
    var y := panel.position.y + 84
    for line in DwellButton._wrap(font, tr(_mountain.fact), panel.size.x - 48, 28):
        draw_string(
            font, Vector2(panel.position.x + 24, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, INK
        )
        y += 36
