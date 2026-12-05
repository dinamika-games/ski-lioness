extends Screen

## The end of the tour (DESIGN.md, 7.6): home at Hoch-Ybrig in the spring
## snow, the feast at the hut with friends from every mountain. After the
## feast, the tour goes on: the other mountains wait for their stamps.

var _shown := 0.0


func build() -> void:
    # TRANSLATORS: after the feast: on to the world map, the tour goes on
    var on := card(tr("World map"), _on_world_map)
    on.band = Color("3aa04a")
    add_row([on] as Array[DwellButton], size.y - 300)


func _on_world_map() -> void:
    Game.goto(Game.WORLD_MAP)


func _process(delta: float) -> void:
    super._process(delta)
    _shown += delta


func draw_screen() -> void:
    Backdrop.draw(self, Rect2(0, 0, size.x, 520), 520.0, Mountain.by_id("hoch_ybrig"), 0.0)
    draw_rect(Rect2(0, 520, size.x, size.y - 520), Color("e8f0d8"))
    # The hut.
    var hut := Vector2(size.x * 0.5, 560)
    draw_rect(Rect2(hut + Vector2(-180, -150), Vector2(360, 150)), Color("8a5a32"))
    draw_colored_polygon(
        PackedVector2Array(
            [hut + Vector2(-220, -150), hut + Vector2(220, -150), hut + Vector2(0, -280)]
        ),
        Color("5a3a22")
    )
    draw_rect(Rect2(hut + Vector2(-40, -90), Vector2(80, 90)), Color("3a2214"))
    # The friends from every mountain, in a row in front of the hut.
    Drawings.fog = 0.0
    Drawings.clock = _shown
    var friends: Array[String] = []
    for id in Game.tour.stamps:
        var mountain := Mountain.by_id(id)
        if mountain != null and AnimalLooks.has(mountain.friend) and not mountain.friend in friends:
            friends.append(mountain.friend)
    for k in friends.size():
        var x := size.x * (k + 1) / (friends.size() + 1)
        var hop := absf(sin(_shown * 3.0 + k)) * 12.0
        Drawings.animal(
            self, Vector2(x, 700 - hop), 70.0, friends[k], 1.0 if k % 2 == 0 else -1.0, false
        )
    for skier in Game.players:
        Drawings.skier(
            self,
            Vector2(size.x * 0.5 - 60 + skier * 120, 760),
            110.0,
            skier,
            0.0,
            0.0,
            absf(sin(_shown * 4.0)) * 0.3,
            0.0,
            Game.tour.abilities[skier]
        )
    # TRANSLATORS: the end of the world tour: the feast at the hut at Hoch-Ybrig
    draw_title(tr("Home! The feast at the hut with friends from every mountain"), 110.0, 48)
