extends Screen

## The start screen (DESIGN.md, section 12): the world tour or the free ride,
## one or two skiers, and quit. The quiet mode (DESIGN.md, 6.4) is not on
## this screen: the game is always with jumps, unless started with --quiet.

var _players_button: DwellButton = null


func build() -> void:
    # TRANSLATORS: the start screen: the main mode, around the world
    var tour := card(tr("World tour"), _on_tour)
    tour.band = Color("e0457b")
    # TRANSLATORS: the start screen: the free ride for the smaller children
    var free := card(tr("Free ride"), _on_free_ride)
    free.band = Color("3aa04a")
    _players_button = card("", _on_players)
    # TRANSLATORS: the start screen: quit the game
    var quit := card(tr("Quit"), _on_quit, Vector2(220, 250))
    add_row([tour, free, _players_button, quit] as Array[DwellButton], 800.0)
    _update_cards()


func _update_cards() -> void:
    # TRANSLATORS: the start screen: how many ski, side by side
    _players_button.title = tr("One skier") if Game.players == 1 else tr("Two skiers")
    # TRANSLATORS: the start screen: press to change the number of skiers
    _players_button.detail = tr("(change)")
    _players_button.queue_redraw()


func _on_tour() -> void:
    Game.mode = Game.Mode.TOUR
    Game.goto(Game.WORLD_MAP)


func _on_free_ride() -> void:
    Game.mode = Game.Mode.FREE_RIDE
    Game.goto(Game.WORLD_MAP)


func _on_players() -> void:
    Game.set_players(2 if Game.players == 1 else 1)
    _update_cards()


func _on_quit() -> void:
    Game.quit()


func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_cancel"):
        Game.quit()


## Leonie at the start gate, painted, and the title in the sky beside her.
func draw_screen() -> void:
    Screen.draw_cover(self, Screen.LEONIE, Rect2(Vector2.ZERO, size))
    var font := ThemeDB.fallback_font
    # TRANSLATORS: the title of the game on the start screen, at most 30 characters
    var title := tr("Ski Lioness")
    var at := Vector2(size.x * 0.48, 300)
    for offset: Vector2 in [Vector2(4, 5), Vector2.ZERO]:
        draw_string(
            font,
            at + offset,
            title,
            HORIZONTAL_ALIGNMENT_CENTER,
            size.x * 0.5,
            120,
            Color.WHITE if offset == Vector2.ZERO else INK
        )
