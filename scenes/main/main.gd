extends Screen

## The start screen (DESIGN.md, section 12): the world tour or the free ride,
## one or two skiers, the quiet mode, and quit.

var _players_button: DwellButton = null
var _quiet_button: DwellButton = null


func build() -> void:
    # TRANSLATORS: the start screen: the main mode, around the world
    var tour := card(tr("World tour"), _on_tour)
    tour.band = Color("e0457b")
    # TRANSLATORS: the start screen: the free ride for the smaller children
    var free := card(tr("Free ride"), _on_free_ride)
    free.band = Color("3aa04a")
    _players_button = card("", _on_players)
    _quiet_button = card("", _on_quiet)
    # TRANSLATORS: the start screen: quit the game
    var quit := card(tr("Quit"), _on_quit, Vector2(220, 250))
    add_row([tour, free, _players_button, _quiet_button, quit] as Array[DwellButton], 640.0)
    _update_cards()


func _update_cards() -> void:
    # TRANSLATORS: the start screen: how many ski, side by side
    _players_button.title = tr("One skier") if Game.players == 1 else tr("Two skiers")
    # TRANSLATORS: the start screen: press to change the number of skiers
    _players_button.detail = tr("(change)")
    # TRANSLATORS: the start screen: the quiet mode, in which no jumps are needed
    _quiet_button.title = tr("Quiet: no jumps") if Game.quiet else tr("With jumps")
    _quiet_button.detail = tr("(change)")
    _players_button.queue_redraw()
    _quiet_button.queue_redraw()


func _on_tour() -> void:
    Game.mode = Game.Mode.TOUR
    Game.goto(Game.WORLD_MAP)


func _on_free_ride() -> void:
    Game.mode = Game.Mode.FREE_RIDE
    Game.goto(Game.WORLD_MAP)


func _on_players() -> void:
    Game.set_players(2 if Game.players == 1 else 1)
    _update_cards()


func _on_quiet() -> void:
    Game.quiet = not Game.quiet
    _update_cards()


func _on_quit() -> void:
    get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_cancel"):
        get_tree().quit()


func draw_screen() -> void:
    var mountain := Mountain.by_id("hoch_ybrig")
    var top := Rect2(0, 0, size.x, 560)
    Backdrop.draw(self, top, 330.0, mountain, 0.0)
    draw_rect(Rect2(0, 330, size.x, 230), Color("f4f8fc"))
    Drawings.fog = 0.0
    Drawings.clock = Time.get_ticks_msec() / 1000.0
    var lean := sin(Drawings.clock * 1.3)
    Drawings.skier(
        self,
        Vector2(size.x * 0.5 - 120, 540),
        150.0,
        0,
        lean,
        0.3,
        0.0,
        0.0,
        Game.tour.abilities[0]
    )
    if Game.players == 2:
        Drawings.skier(
            self,
            Vector2(size.x * 0.5 + 120, 540),
            150.0,
            1,
            -lean,
            0.3,
            0.0,
            0.0,
            Game.tour.abilities[1]
        )
    # TRANSLATORS: the title of the game on the start screen, at most 30 characters
    draw_title(tr("Ski Lioness"), 150.0, 110)
