extends Screen

## The lift between the levels (DESIGN.md, 7.4): a calm ride up of about 15 s
## (tune), with the mountain going by, its friend waving and its fun fact
## told; then the choice of the next level on the mountain screen. A hand on
## the card skips it.

const RIDE_SECONDS := 15.0

var _ride := 0.0


func build() -> void:
    # TRANSLATORS: a card which skips the ride up with the lift
    var skip := card(tr("Up!"), _on_top, Vector2(220, 130))
    skip.key = KEY_ENTER
    skip.position = Vector2(size.x - 260, size.y - 170)
    add_child(skip)


func _on_top() -> void:
    Game.goto(Game.MOUNTAIN)


func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
        _on_top()


func _process(delta: float) -> void:
    super._process(delta)
    _ride += delta
    if _ride >= RIDE_SECONDS:
        _ride = -INF
        _on_top()


func draw_screen() -> void:
    var mountain := Game.mountain()
    var share := clampf(_ride / RIDE_SECONDS, 0.0, 1.0)
    Backdrop.draw(self, Rect2(0, 0, size.x, size.y), size.y * 0.55, mountain, -share * 400.0)
    # The snowy slope below the cable.
    draw_colored_polygon(
        PackedVector2Array(
            [
                Vector2(0, size.y),
                Vector2(0, size.y * 0.75),
                Vector2(size.x, size.y * 0.45),
                Vector2(size.x, size.y)
            ]
        ),
        Color("f4f8fc")
    )
    var bottom := Vector2(-100, size.y * 0.7)
    var top := Vector2(size.x + 100, size.y * 0.1)
    draw_line(bottom, top, Screen.INK, 4.0)
    for k in 4:
        var pylon := bottom.lerp(top, (k + 0.5) / 4.0)
        draw_line(pylon, pylon + Vector2(0, size.y), Color("6a6a74"), 10.0)
    # The chairs, Leonie (and Leo) on the first.
    var spacing := 0.25
    for k in 5:
        var t := fposmod(share * 0.6 + k * spacing, 1.0)
        var hook := bottom.lerp(top, t)
        var seat := hook + Vector2(0, 110)
        draw_line(hook, seat, Screen.INK, 4.0)
        draw_rect(Rect2(seat - Vector2(50, 0), Vector2(100, 12)), Color("d83a3a"))
        if k == 0:
            Drawings.fog = 0.0
            Drawings.clock = _ride
            for skier in Game.players:
                Drawings.skier(
                    self,
                    seat + Vector2(-20 + skier * 40, 6),
                    70.0,
                    skier,
                    0.2 * sin(_ride * 2.0 + skier),
                    0.6,
                    0.0,
                    0.0,
                    Game.tour.abilities[skier]
                )
    # The friend, waving from the snow.
    var friend := mountain.friend
    if AnimalLooks.has(friend):
        Drawings.animal(self, Vector2(size.x * 0.3, size.y * 0.85), 90.0, friend, 1.0, false)
    var panel := Rect2(size.x * 0.5 - 560, 40, 1120, 170)
    draw_panel(panel)
    var font := ThemeDB.fallback_font
    # TRANSLATORS: the lift: the local friend tells the fun fact, e.g., "The kea says:"
    var says := tr("The {friend} says:").format({"friend": tr(friend.replace("_", " "))})
    draw_string(
        font, panel.position + Vector2(24, 48), says, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, INK
    )
    var y := panel.position.y + 96
    for line in DwellButton._wrap(font, tr(mountain.fact), panel.size.x - 48, 32):
        draw_string(
            font, Vector2(panel.position.x + 24, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, INK
        )
        y += 40
