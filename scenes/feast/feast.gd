extends Screen

## The end of the tour (DESIGN.md, 7.6): home at Hoch-Ybrig in the spring
## snow, the feast at the hut with friends from every mountain. After the
## feast, the tour goes on: the other mountains wait for their stamps.

## The hut at Hoch-Ybrig (cut by dev/pickups/make_pickups.py).
const HUT: Texture2D = preload("res://scenes/feast/hut.png")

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
    # The hut, painted, standing on the snow.
    var hut := Vector2(size.x * 0.5, 572)
    var wide := 560.0
    var tall := wide * HUT.get_height() / HUT.get_width()
    draw_texture_rect(HUT, Rect2(hut + Vector2(-wide * 0.5, -tall), Vector2(wide, tall)), false)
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
