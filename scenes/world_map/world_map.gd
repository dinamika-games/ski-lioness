extends Screen

## The world map (DESIGN.md, 7.5): an old map with the real coastlines (no
## borders), the regions of the tour as big cards, and in a region its
## mountains with their snowflakes, the ability they like, their stars and
## their stamp. The chosen mountain is flown to by Aunt Lina's little plane;
## within Switzerland, the little red train goes. The map wraps around east
## to west, so the plane takes the short way across the Pacific.
##
## In the free ride, only the mountains the skiers have been to can be chosen
## (Hoch-Ybrig before any).

const MAP_FILE := "res://scenes/world_map/world_map.json"

## Aunt Lina's plane, from above and from the side (cut by
## dev/pickups/make_pickups.py).
const PLANE_TOP: Texture2D = preload("res://scenes/world_map/plane_top.png")
const PLANE_SIDE: Texture2D = preload("res://scenes/world_map/plane_side.png")

## The map shows the latitudes from [constant NORTH] down to [constant SOUTH].
const NORTH := 78.0
const SOUTH := -62.0

## The map is centred on this longitude.
const CENTER_LONGITUDE := 20.0

## The flight takes this long on the screen (tune), then the welcome.
const FLIGHT_SECONDS := 4.5

const SEA := Color("cfe2ec")
const LAND := Color("efe4c8")
const COAST := Color("8a7a5a")

## The names of the regions, translated.
const REGION_NAMES := {
    # TRANSLATORS: a region of the world tour
    "switzerland": "Switzerland",
    # TRANSLATORS: a region of the world tour
    "balkans": "The Balkans and Greece",
    # TRANSLATORS: a region of the world tour
    "arabia_africa": "Arabia and Africa",
    # TRANSLATORS: a region of the world tour
    "silk_road": "The Silk Road",
    # TRANSLATORS: a region of the world tour
    "far_east": "The Far East",
    # TRANSLATORS: a region of the world tour
    "down_under": "Down Under",
    # TRANSLATORS: a region of the world tour
    "andes": "The Andes",
    # TRANSLATORS: a region of the world tour
    "north_america": "North America",
}

var _land: Array[PackedVector2Array] = []

## The land, its coasts and the grid of the map, triangulated once into a
## mesh, three times side by side: the map draws in one call, and leaves the
## time to the hand detector.
var _map_mesh: ArrayMesh = null
var _region := ""
var _cards: Array[DwellButton] = []
var _flight_to: Mountain = null
var _flight_from: Mountain = null
var _flight_time := 0.0


func build() -> void:
    background = SEA
    _read_map()
    _project_land()
    _show_regions()


func _read_map() -> void:
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MAP_FILE))
    if not parsed is Dictionary:
        return
    var data: Dictionary = parsed
    var rings: Array = data.get("land", [])
    for ring: Array in rings:
        var points := PackedVector2Array()
        for k in range(0, ring.size() - 1, 2):
            points.append(Vector2(float(ring[k]), float(ring[k + 1])))
        _land.append(points)


## Project the land once, three times side by side, so that it wraps, and
## put it into the mesh of the map.
func _project_land() -> void:
    var land := PackedVector2Array()
    var lines := PackedVector2Array()
    for ring in _land:
        var points := PackedVector2Array()
        var first := _project(ring[0].x, ring[0].y)
        for point in ring:
            var at := _project(point.x, point.y)
            # NOTE (mristin):
            # Keep a ring in one piece where it crosses the edge of the map.
            if absf(at.x - first.x) > size.x * 0.5:
                at.x += size.x if at.x < first.x else -size.x
            points.append(at)
        var triangles := Geometry2D.triangulate_polygon(points)
        if triangles.is_empty():
            continue
        for copy: float in [-1.0, 0.0, 1.0]:
            var shift := Vector2(copy * size.x, 0)
            for index in triangles:
                land.append(points[index] + shift)
            for k in points.size():
                lines.append(points[k] + shift)
                lines.append(points[(k + 1) % points.size()] + shift)
    # The grid of an old map.
    var grid := PackedVector2Array()
    for latitude in range(-60, 80, 30):
        var y := _project(0.0, latitude).y
        grid.append(Vector2(0, y))
        grid.append(Vector2(size.x, y))
    for longitude in range(-180, 180, 30):
        var x := _project(longitude, 0.0).x
        grid.append(Vector2(x, 150))
        grid.append(Vector2(x, size.y - 180))
    _map_mesh = ArrayMesh.new()
    _add_surface(Mesh.PRIMITIVE_TRIANGLES, land, LAND)
    _add_surface(Mesh.PRIMITIVE_LINES, lines, COAST)
    _add_surface(Mesh.PRIMITIVE_LINES, grid, Color(COAST, 0.25))


func _add_surface(primitive: Mesh.PrimitiveType, points: PackedVector2Array, color: Color) -> void:
    if points.is_empty():
        return
    var colors := PackedColorArray()
    colors.resize(points.size())
    colors.fill(color)
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = points
    arrays[Mesh.ARRAY_COLOR] = colors
    _map_mesh.add_surface_from_arrays(primitive, arrays)


func _free() -> bool:
    return Game.mode == Game.Mode.FREE_RIDE


func _clear_cards() -> void:
    for button in _cards:
        button.queue_free()
    _cards.clear()


func _show_regions() -> void:
    _clear_cards()
    _region = ""
    for region in Mountain.REGIONS:
        var mountains := Mountain.of_region(region)
        var button := card(
            tr(str(REGION_NAMES[region])), _on_region.bind(region), Vector2(230, 130)
        )
        var stamped := 0
        var open := false
        for mountain in mountains:
            if mountain.id in Game.tour.stamps:
                stamped += 1
            if not _free() or _can_free_ride(mountain):
                open = true
        # TRANSLATORS: the stamps of a region on the world map, e.g., "Stamps: 1 / 3"
        button.detail = tr("Stamps: {stamped} / {total}").format(
            {"stamped": stamped, "total": mountains.size()}
        )
        button.enabled = open
        var at := _region_center(region) - button.size * 0.5
        button.position = at.clamp(Vector2(10, 160), size - button.size - Vector2(10, 220))
        add_child(button)
        _cards.append(button)
    _spread(_cards)
    # TRANSLATORS: a card back to the start screen
    var back := card(tr("Start"), _on_start, Vector2(200, 120))
    back.key = KEY_ESCAPE
    back.position = Vector2(30, size.y - 150)
    add_child(back)
    _cards.append(back)
    if Game.tour.ready_for_home() and not _free():
        # TRANSLATORS: a card on the world map: Aunt Lina flies the skiers home to Hoch-Ybrig
        var home := card(tr("Home!"), _on_home, Vector2(240, 150))
        home.band = Color("f2c14e")
        home.position = Vector2(size.x - 280, size.y - 180)
        add_child(home)
        _cards.append(home)


## Push the cards apart until none covers another (the regions of Europe lie
## close together), keeping them on the map.
func _spread(buttons: Array[DwellButton]) -> void:
    var gap := 24.0
    for _round in 60:
        var moved := false
        for a in buttons.size():
            for b in range(a + 1, buttons.size()):
                var one := buttons[a].get_rect().grow(gap * 0.5)
                var other := buttons[b].get_rect().grow(gap * 0.5)
                if not one.intersects(other):
                    continue
                moved = true
                var overlap := one.intersection(other).size
                var away := other.get_center() - one.get_center()
                var push := Vector2.ZERO
                if overlap.x < overlap.y:
                    push.x = (overlap.x * 0.5 + 1.0) * (1.0 if away.x >= 0.0 else -1.0)
                else:
                    push.y = (overlap.y * 0.5 + 1.0) * (1.0 if away.y >= 0.0 else -1.0)
                buttons[a].position -= push
                buttons[b].position += push
        for button in buttons:
            button.position = button.position.clamp(
                Vector2(10, 160), size - button.size - Vector2(10, 220)
            )
        if not moved:
            return


func _can_free_ride(mountain: Mountain) -> bool:
    if Game.tour.visited(mountain.id):
        return true
    return mountain.id == "hoch_ybrig"


func _region_center(region: String) -> Vector2:
    var sum := Vector2.ZERO
    var mountains := Mountain.of_region(region)
    for mountain in mountains:
        sum += _project(mountain.longitude, mountain.latitude)
    return sum / maxf(1.0, mountains.size())


func _on_region(region: String) -> void:
    _clear_cards()
    _region = region
    var buttons: Array[DwellButton] = []
    for mountain in Mountain.of_region(region):
        var button := card(tr(mountain.name), _on_mountain.bind(mountain), Vector2(330, 300))
        # TRANSLATORS: a mountain's country and liked ability, e.g., "Switzerland · likes Turns"
        button.detail = tr("{country} · likes {ability}").format(
            {"country": tr(mountain.country), "ability": Screen.ability_name(mountain.likes)}
        )
        button.picture = _mountain_picture.bind(mountain)
        button.stars = -1
        button.enabled = not _free() or _can_free_ride(mountain)
        buttons.append(button)
    add_row(buttons, size.y - 470)
    _cards.append_array(buttons)
    # TRANSLATORS: a card back to the regions of the world map
    var back := card(tr("Back"), _show_regions, Vector2(200, 120))
    back.key = KEY_ESCAPE
    back.position = Vector2(30, size.y - 150)
    add_child(back)
    _cards.append(back)


## The picture on a card of a mountain: its snowflakes, its five level marks
## (filled when done) and its stamp.
func _mountain_picture(canvas: CanvasItem, box: Rect2, mountain: Mountain) -> void:
    Backdrop.draw(canvas, box, box.size.y * 0.85, mountain, 0.0)
    canvas.draw_rect(
        Rect2(box.position.x, box.position.y + box.size.y * 0.85, box.size.x, box.size.y * 0.15),
        Color("f4f8fc")
    )
    for k in mountain.snowflakes:
        _snowflake(canvas, box.position + Vector2(20 + k * 30, 20), 11.0)
    var stars := Game.tour.stars_of(mountain.id)
    for k in Tour.LEVELS_PER_MOUNTAIN:
        var center := box.position + Vector2(box.size.x - 20 - (4 - k) * 22, box.size.y - 12)
        if stars[k] > 0:
            canvas.draw_circle(center, 8.0, Color("e0457b"))
        canvas.draw_arc(center, 8.0, 0.0, TAU, 12, INK, 2.0)
    if mountain.id in Game.tour.stamps:
        var at := box.position + Vector2(box.size.x - 40, 36)
        canvas.draw_arc(at, 28.0, 0.0, TAU, 24, Color("b8332a"), 4.0)
        StarShape.draw(canvas, at, 16.0, true)


static func _snowflake(canvas: CanvasItem, center: Vector2, radius: float) -> void:
    for k in 3:
        var direction := Vector2.from_angle(PI * k / 3.0) * radius
        canvas.draw_line(center - direction, center + direction, Color("2a6ad8"), 3.0)


func _on_mountain(mountain: Mountain) -> void:
    _clear_cards()
    if _free():
        Game.mountain_id = mountain.id
        Game.ski_free_ride()
        return
    _flight_from = Mountain.by_id(Game.tour.at)
    _flight_to = mountain
    _flight_time = 0.0
    if _flight_from == null or _flight_from == mountain:
        _arrive()


func _arrive() -> void:
    Game.mountain_id = _flight_to.id
    Game.tour.at = _flight_to.id
    Game.goto(Game.MOUNTAIN)


func _on_home() -> void:
    Game.ski_home()


func _on_start() -> void:
    Game.goto(Game.START)


func _process(delta: float) -> void:
    super._process(delta)
    if _flight_to != null:
        _flight_time += delta
        if _flight_time >= FLIGHT_SECONDS:
            _arrive()
            _flight_to = null


func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_cancel") and _flight_to == null:
        get_viewport().set_input_as_handled()
        if _region.is_empty():
            _on_start()
        else:
            _show_regions()


## The screen position of a place, in the band of the map.
func _project(longitude: float, latitude: float) -> Vector2:
    var x := fposmod(longitude - CENTER_LONGITUDE + 180.0, 360.0) / 360.0 * size.x
    var y := 150.0 + (NORTH - latitude) / (NORTH - SOUTH) * (size.y - 330.0)
    return Vector2(x, y)


func draw_screen() -> void:
    if _map_mesh != null:
        draw_mesh(_map_mesh, null)
    # The places of the tour.
    for mountain in Mountain.all():
        var at := _project(mountain.longitude, mountain.latitude)
        var done := mountain.id in Game.tour.stamps
        draw_circle(at, 7.0, Color("b8332a") if done else INK)
        draw_circle(at, 4.0, Color.WHITE)
    # Where the skiers are, or the flight.
    if _flight_to != null:
        _draw_flight()
    else:
        var here := Mountain.by_id(Game.tour.at)
        if here != null:
            _draw_plane(_project(here.longitude, here.latitude) + Vector2(0, -24), 0.0, false)
    draw_rect(Rect2(0, 0, size.x, 140), Color(SEA, 0.85))
    if _flight_to != null:
        # TRANSLATORS: the flight on the world map, e.g., "To Niseko!"
        draw_title(tr("To {mountain}!").format({"mountain": tr(_flight_to.name)}), 100.0)
    elif _free():
        # TRANSLATORS: the title of the world map in the free ride
        draw_title(tr("Where shall we ride?"), 100.0)
    elif _region.is_empty():
        # TRANSLATORS: the title of the world map in the world tour
        draw_title(tr("Where shall we fly?"), 100.0)
    else:
        draw_title(tr(str(REGION_NAMES[_region])), 100.0)
    _draw_passport()
    for skier in Game.players:
        Screen.draw_skier_card(
            self,
            Vector2(size.x - 360 - skier * 350, size.y - 195),
            skier,
            Game.tour.abilities[skier]
        )


func _draw_flight() -> void:
    var from := _project(_flight_from.longitude, _flight_from.latitude)
    var to := _project(_flight_to.longitude, _flight_to.latitude)
    # The short way: across the edge of the map if shorter.
    if absf(to.x - from.x) > size.x * 0.5:
        to.x += size.x if to.x < from.x else -size.x
    var share := clampf(_flight_time / FLIGHT_SECONDS, 0.0, 1.0)
    var eased := share * share * (3.0 - 2.0 * share)
    var arc := -minf(160.0, from.distance_to(to) * 0.2)
    var trail := PackedVector2Array()
    var steps := 40
    for k in steps + 1:
        var t := eased * k / steps
        trail.append(from.lerp(to, t) + Vector2(0, arc * 4.0 * t * (1.0 - t)))
    for copy: float in [-1.0, 0.0, 1.0]:
        var moved := PackedVector2Array()
        for point in trail:
            moved.append(point + Vector2(copy * size.x, 0))
        if moved.size() >= 2:
            for k in moved.size() - 1:
                if k % 2 == 0:
                    draw_line(moved[k], moved[k + 1], Color("b8332a"), 4.0)
    var at := trail[trail.size() - 1]
    var before := trail[maxi(0, trail.size() - 3)]
    var direction := (at - before).angle() if at != before else 0.0
    var train := _flight_from.country == "Switzerland" and _flight_to.country == "Switzerland"
    for copy: float in [-1.0, 0.0, 1.0]:
        var shown := at + Vector2(copy * size.x, 0)
        if train:
            draw_rect(Rect2(shown - Vector2(26, 12), Vector2(52, 24)), Color("d83a3a"))
            draw_rect(Rect2(shown - Vector2(20, 8), Vector2(12, 8)), Color("cfe8f8"))
            draw_rect(Rect2(shown - Vector2(2, 8), Vector2(12, 8)), Color("cfe8f8"))
        else:
            _draw_plane(shown, direction)


## Aunt Lina's plane at [param at]: seen from above while it flies along
## [param direction], from the side while it waits at a mountain.
func _draw_plane(at: Vector2, direction: float, flying := true) -> void:
    var picture := PLANE_TOP if flying else PLANE_SIDE
    var wide := 72.0 if flying else 84.0
    var shown := Vector2(wide, wide * picture.get_height() / picture.get_width())
    draw_set_transform(at, direction if flying else 0.0, Vector2.ONE)
    draw_texture_rect(picture, Rect2(-shown * 0.5, shown), false)
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The passport: a stamp for every continent (DESIGN.md, 7.6).
func _draw_passport() -> void:
    var font := ThemeDB.fallback_font
    var rect := Rect2(260, size.y - 160, 760, 130)
    draw_panel(rect)
    # TRANSLATORS: the passport of the skiers on the world map
    draw_string(
        font,
        rect.position + Vector2(16, 36),
        tr("Passport"),
        HORIZONTAL_ALIGNMENT_LEFT,
        -1,
        28,
        INK
    )
    var stamped := Game.tour.stamped_continents()
    for k in Mountain.CONTINENTS.size():
        var continent := Mountain.CONTINENTS[k]
        var center := rect.position + Vector2(70 + k * 120, 88)
        var done := continent in stamped
        draw_arc(center, 30.0, 0.0, TAU, 24, Color("b8332a") if done else Color(INK, 0.3), 4.0)
        if done:
            StarShape.draw(self, center, 18.0, true)
        draw_string(
            font,
            center + Vector2(-60, -38),
            _continent_name(continent),
            HORIZONTAL_ALIGNMENT_CENTER,
            120,
            16,
            INK
        )


static func _continent_name(continent: String) -> String:
    match continent:
        "europe":
            # TRANSLATORS: a continent in the passport
            return TranslationServer.translate("Europe")
        "asia":
            # TRANSLATORS: a continent in the passport
            return TranslationServer.translate("Asia")
        "africa":
            # TRANSLATORS: a continent in the passport
            return TranslationServer.translate("Africa")
        "oceania":
            # TRANSLATORS: a continent in the passport
            return TranslationServer.translate("Oceania")
        "south_america":
            # TRANSLATORS: a continent in the passport
            return TranslationServer.translate("South America")
    # TRANSLATORS: a continent in the passport
    return TranslationServer.translate("North America")
