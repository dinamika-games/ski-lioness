extends Screen

## The start screen (DESIGN.md, section 12): the world tour or the free ride,
## one or two skiers, and quit. The quiet mode (DESIGN.md, 6.4) is not on
## this screen: the game is always with jumps, unless started with --quiet.

var _players_button: DwellButton = null

## Leonie and Leo as on the run (see SkierModel), swaying on the snow.
var _models: Array[SkierModel] = []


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
    add_row([tour, free, _players_button, quit] as Array[DwellButton], 640.0)
    for skier in 2:
        var model := SkierModel.new(skier)
        add_child(model)
        _models.append(model)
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


func draw_screen() -> void:
    var mountain := Mountain.by_id("hoch_ybrig")
    var top := Rect2(0, 0, size.x, 560)
    Backdrop.draw(self, top, 330.0, mountain, 0.0)
    draw_rect(Rect2(0, 330, size.x, 230), Color("f4f8fc"))
    Drawings.fog = 0.0
    Drawings.clock = Time.get_ticks_msec() / 1000.0
    var lean := sin(Drawings.clock * 1.3)
    var places: Array[float] = [0.0]
    if Game.players == 2:
        places = [-120.0, 120.0]
    for skier in places.size():
        # Leo sways the other way.
        var sway := lean if skier == 0 else -lean
        var model := _models[skier]
        model.pose(sway * 0.6, 0.3, sway * 0.25, 0.0)
        model.draw_on(self, Vector2(size.x * 0.5 + places[skier], 540), 150.0, 0.0)
    # TRANSLATORS: the title of the game on the start screen, at most 30 characters
    draw_title(tr("Ski Lioness"), 150.0, 110)
