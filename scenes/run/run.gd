class_name RunScene
extends Control

## A run: the start gate (with the practice on the first level of a session),
## the 2.5D view behind each skier (split in halves for two), the camera
## panel, a small corner with the things of the story and the hearts, the pause,
## and the finish (DESIGN.md, sections 5.4, 5.5, 6 and 12).

enum Phase { START, PRACTICE, COUNTDOWN, SKIING, DONE, PAUSED }

## The practice moves, each held until seen (DESIGN.md, 5.4).
const PRACTICE := ["lunge_left", "lunge_right", "tuck", "jump"]

## The pause comes when nobody is seen for this long, or the hands are up.
const ABSENT_PAUSE_SECONDS := 2.0

## After a pause because nobody was seen, the run goes on by itself when a
## player was seen again for this long (DESIGN.md, 5.5).
const BACK_SECONDS := 0.5
const HANDS_UP_SECONDS := 1.0

## After the finish, the bottom screen comes after this long.
const DONE_SECONDS := 2.5

## A drill ends after this long at the latest (DESIGN.md, section 9).
const DRILL_SECONDS := 55.0

## A drill done this well gives a medal.
const DRILL_WELL := 0.7

## The painted card of the story at the start gate, with where its medallion
## and its panel for the text lie, as fractions of its size (the radius of the
## medallion as a fraction of its width).
const STORY_CARD: Texture2D = preload("res://scenes/run/view/story_card.png")

## Leonie at the start gate, behind the card of the story; it fades out in the
## last second of the countdown, so that the run shows before the start.
const STORY_BACKGROUND: Texture2D = preload("res://scenes/run/view/story_background.jpg")
const MEDALLION_CENTER := Vector2(0.177, 0.597)
const MEDALLION_RADIUS := 0.082
const TEXT_AREA := Rect2(0.30, 0.30, 0.64, 0.56)

var _tracks: Array[Track] = []
var _runs: Array[SkiRun] = []
var _views: Array[RoadView] = []
var _controls: Array[SkierControls] = []
var _panel: CameraPanel = null
var _hud: Control = null
var _phase := Phase.START
var _phase_before_pause := Phase.SKIING
var _countdown := 0.0
var _done_for := 0.0
var _absent_for := 0.0
var _paused_absent := false
var _back_for := 0.0
var _hands_up_for := 0.0
var _practice_step := 0
var _pause_buttons: Array[DwellButton] = []
var _skip_button: DwellButton = null
var _cursor: HandCursor = null

## The messages over each view: [text, seconds left].
var _messages: Array[Array] = [[], []]

## For the drill of speed: the seconds tucked before the flags and standing
## at them, and the seconds of each.
var _drill_tucked: Array[float] = [0.0, 0.0]
var _drill_before: Array[float] = [0.0, 0.0]
var _drill_stood: Array[float] = [0.0, 0.0]
var _drill_at_flags: Array[float] = [0.0, 0.0]


func _ready() -> void:
    set_anchors_preset(Control.PRESET_FULL_RECT)
    size = get_viewport_rect().size
    Game.start()
    var service := Game.vision()
    _tracks = Game.tracks()
    for skier in Game.players:
        var run := SkiRun.new(_tracks[skier], Game.tour.abilities[skier], skier)
        run.quiet = Game.quiet
        _runs.append(run)
        _controls.append(SkierControls.new(skier, Game.players, service))
    var half := size.x / Game.players
    for skier in Game.players:
        var view := RoadView.new()
        view.track = _tracks[skier]
        view.position = Vector2(half * skier, 0)
        view.size = Vector2(half, size.y)
        if Game.players == 2 and _tracks[0] == _tracks[1]:
            view.runs = _runs
        else:
            view.runs = [_runs[skier]] as Array[SkiRun]
        view.me = skier if view.runs.size() > 1 else 0
        if Game.skiing == Game.Skiing.LEVEL and Game.players == 1:
            view.ghost = Game.tour.ghost_of(Game.mountain_id, Game.level)
        add_child(view)
        _views.append(view)
    _hud = Control.new()
    _hud.set_anchors_preset(Control.PRESET_FULL_RECT)
    _hud.size = size
    _hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
    # The heart is drawn from a picture, much smaller than the picture.
    _hud.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    _hud.draw.connect(_draw_hud)
    add_child(_hud)
    _panel = CameraPanel.new()
    _panel.size = Vector2(512, 384) if Game.players == 1 else Vector2(420, 315)
    _panel.position = Vector2(size.x - _panel.size.x - 24, 24)
    if Game.players == 2:
        _panel.position = Vector2((size.x - _panel.size.x) * 0.5, size.y - _panel.size.y - 24)
    add_child(_panel)
    _cursor = HandCursor.new()
    _cursor.mirror = false
    add_child(_cursor)
    _start_gate()


func _start_gate() -> void:
    var practice := Game.skiing == Game.Skiing.LEVEL and not Game.practiced and _panel.running()
    _phase = Phase.PRACTICE if practice else Phase.START
    # NOTE (mristin):
    # The hand detector runs only while there are buttons: it costs the pose
    # its speed.
    _set_hands(practice)
    _practice_step = 0
    if _skip_button == null:
        # TRANSLATORS: a button at the start gate which skips the practice of the moves
        _skip_button = DwellButton.make(tr("Skip"), Vector2(220, 120), _on_skip)
        _skip_button.key = KEY_ENTER
        _skip_button.position = Vector2(40, size.y - 170)
        add_child(_skip_button)
    _skip_button.visible = _phase == Phase.PRACTICE


func _on_skip() -> void:
    Game.practiced = true
    _skip_button.visible = false
    _phase = Phase.START
    _set_hands(false)


func _set_hands(on: bool) -> void:
    var service := Game.vision()
    if service != null:
        service.call("SetHandTracking", on)
    if _cursor != null:
        _cursor.visible = on


func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
        if _phase == Phase.PAUSED:
            _resume()
        elif _phase != Phase.DONE:
            _pause()


func _process(delta: float) -> void:
    for skier in _controls.size():
        _controls[skier].read(delta)
    for k in _messages.size():
        var kept: Array = []
        for message: Array in _messages[k]:
            message[1] = float(message[1]) - delta
            if float(message[1]) > 0.0:
                kept.append(message)
        _messages[k] = kept
    match _phase:
        Phase.START:
            _process_gate(delta)
        Phase.PRACTICE:
            _process_practice()
        Phase.COUNTDOWN:
            _process_countdown(delta)
        Phase.SKIING:
            _process_skiing(delta)
        Phase.DONE:
            _process_done(delta)
        Phase.PAUSED:
            _process_paused(delta)
    _hud.queue_redraw()


## Whether every player stands ready at the start gate (always, without camera).
func _all_ready() -> bool:
    if not _panel.running():
        return true
    for controls in _controls:
        if controls.status != "Ready":
            return false
    return true


func _process_gate(_delta: float) -> void:
    _mirror_stance()
    _panel.command = CameraPanel.command_of(_worst_status())
    if _all_ready():
        _phase = Phase.COUNTDOWN
        _countdown = 3.0
        _skip_button.visible = false


func _worst_status() -> String:
    for controls in _controls:
        if controls.status != "Ready":
            return controls.status
    return "Ready"


func _process_practice() -> void:
    _mirror_stance()
    _panel.command = ""
    var controls := _controls[0]
    var done := false
    match str(PRACTICE[_practice_step]):
        "lunge_left":
            done = controls.steer < -0.6
        "lunge_right":
            done = controls.steer > 0.6
        "tuck":
            done = controls.tuck > 0.6
        "jump":
            done = controls.jumped
    if done:
        # TRANSLATORS: praise when a move of the practice is seen
        _say(0, tr("Good!"))
        _practice_step += 1
        if _practice_step >= PRACTICE.size():
            Game.practiced = true
            _skip_button.visible = false
            _phase = Phase.START
            _set_hands(false)


## At the start gate, the skier copies the player's stance at once (DESIGN.md,
## section 3), without moving.
func _mirror_stance() -> void:
    for skier in _runs.size():
        _runs[skier].steer = _controls[skier].steer
        _runs[skier].tuck = _controls[skier].tuck


func _process_countdown(delta: float) -> void:
    _mirror_stance()
    _panel.command = ""
    var before := ceili(_countdown)
    _countdown -= delta
    if ceili(_countdown) != before and _countdown > 0.0:
        pass
    if _countdown <= 0.0:
        _phase = Phase.SKIING
        _set_hands(false)
        # TRANSLATORS: the start gate opens
        _say_all(tr("Go!"))


func _process_skiing(delta: float) -> void:
    _panel.command = ""
    var zs: Array[float] = []
    var speeds: Array[float] = []
    for run in _runs:
        zs.append(run.z)
        speeds.append(run.speed)
    var stepped := {}
    for track in _tracks:
        if not stepped.has(track):
            stepped[track] = true
            track.step_animals(delta, zs, speeds)
    var all_finished := true
    var anyone_seen := not _panel.running()
    var hands_up := false
    for skier in _runs.size():
        var run := _runs[skier]
        var controls := _controls[skier]
        if not _panel.running() or controls.status != "Absent":
            anyone_seen = true
        hands_up = hands_up or controls.hands_up
        run.step(delta, controls.steer, controls.tuck, controls.jumped)
        _measure_drill(skier, delta)
        for event in run.events:
            _on_event(skier, event)
        if Game.skiing == Game.Skiing.DRILL and run.time >= DRILL_SECONDS and not run.finished:
            run.finished = true
            run.finish_time = run.time
        all_finished = all_finished and run.finished
    _absent_for = 0.0 if anyone_seen else _absent_for + delta
    _hands_up_for = _hands_up_for + delta if hands_up else 0.0
    if _absent_for >= ABSENT_PAUSE_SECONDS or _hands_up_for >= HANDS_UP_SECONDS:
        var absent := _absent_for >= ABSENT_PAUSE_SECONDS
        _absent_for = 0.0
        _hands_up_for = 0.0
        _pause()
        _paused_absent = absent
        return
    if all_finished:
        _phase = Phase.DONE
        _done_for = 0.0


func _measure_drill(skier: int, delta: float) -> void:
    if Game.skiing != Game.Skiing.DRILL:
        return
    var run := _runs[skier]
    var track := _tracks[skier]
    if track.kind != Track.DRILL_SPEED or run.finished:
        return
    if run.z < track.flags_from:
        if run.z > 60.0:
            _drill_before[skier] += delta
            if run.tuck > 0.5:
                _drill_tucked[skier] += delta
    else:
        _drill_at_flags[skier] += delta
        if run.tuck < 0.3:
            _drill_stood[skier] += delta


## How well the skier did the drill, from 0 to 1.
func _drill_score(skier: int) -> float:
    var run := _runs[skier]
    match _tracks[skier].kind:
        Track.DRILL_SPEED:
            var tucked := _drill_tucked[skier] / maxf(1.0, _drill_before[skier])
            var stood := _drill_stood[skier] / maxf(0.5, _drill_at_flags[skier])
            return 0.5 * tucked + 0.5 * stood
        Track.DRILL_TURNS:
            return float(run.items) / maxf(1.0, run.track.count(RunThing.Kind.ITEM))
        Track.DRILL_JUMPS:
            return float(run.jumps_made) / maxf(1.0, run.jump_count())
    return 1.0


func _on_event(skier: int, event: String) -> void:
    match event:
        SkiRun.ITEM:
            # TRANSLATORS: a thing of the story picked up, e.g., one more mitten found
            _say(skier, tr("+1"))
        SkiRun.JUMPED:
            # TRANSLATORS: the skier flew off a kicker or jumped over a log in time
            _say(skier, tr("Hop!"))
        SkiRun.CRASHED:
            # TRANSLATORS: the skier tumbled into the snow; the animals laugh
            _say(skier, tr("Oops!"))
        SkiRun.BOUNCED:
            # TRANSLATORS: the lucky mitten turned a crash into a bounce
            _say(skier, tr("Phew!"))
        SkiRun.STUMBLED:
            # TRANSLATORS: the skier stumbled over a log without jumping
            _say(skier, tr("Jump over the logs!"))
        SkiRun.BOOSTER:
            _say(skier, _booster_name(_runs[skier]))
        SkiRun.HEART:
            # TRANSLATORS: a gingerbread heart picked up
            _say(skier, tr("Heart!"))
        SkiRun.HIDDEN:
            # TRANSLATORS: the hidden thing of the mountain was found, e.g., "A lost mitten!"
            _say(skier, tr("You found it: {thing}!").format({"thing": tr(Game.mountain().hidden)}))
        SkiRun.CLOUD_CAUGHT:
            # TRANSLATORS: the snow cloud caught the skier; she pops out covered in white
            _say(skier, tr("Poof! Snow everywhere!"))
        SkiRun.BUDDY:
            # TRANSLATORS: an animal comes to ski along, e.g., "The ibex skis with you!"
            _say(
                skier,
                tr("The {animal} skis with you!").format(
                    {"animal": tr(_runs[skier].buddy_joined.replace("_", " "))}
                )
            )
        SkiRun.ANIMAL_BUMPED:
            # TRANSLATORS: the skier bumped into an animal crossing the run; it leaps aside
            _say(skier, tr("Sorry, little one!"))
        SkiRun.FINISHED:
            # TRANSLATORS: the skier reached the bottom of the run
            _say(skier, tr("The bottom!"))


func _booster_name(run: SkiRun) -> String:
    var newest := ""
    var most := -1.0
    for kind: String in run.boosters.keys():
        if float(run.boosters[kind]) > most:
            most = float(run.boosters[kind])
            newest = kind
    return booster_name(newest)


static func booster_name(kind: String) -> String:
    match kind:
        "wax":
            # TRANSLATORS: a booster: the skis glide faster
            return TranslationServer.translate("Wax!")
        "edges":
            # TRANSLATORS: a booster: sharper turns
            return TranslationServer.translate("Sharp edges!")
        "springs":
            # TRANSLATORS: a booster: higher and longer jumps
            return TranslationServer.translate("Spring boots!")
        "mitten":
            # TRANSLATORS: a booster: the next crash is a bounce
            return TranslationServer.translate("Lucky mitten!")
        "magnet":
            # TRANSLATORS: a booster: pulls the hearts and the other things nearby
            return TranslationServer.translate("Magnet!")
    return kind


func _say(skier: int, text: String) -> void:
    _messages[clampi(skier, 0, 1)].append([text, 1.4])


func _say_all(text: String) -> void:
    for skier in _runs.size():
        _say(skier, text)


func _process_done(delta: float) -> void:
    for skier in _runs.size():
        _runs[skier].step(delta, 0.0, 0.0, false)
    _done_for += delta
    if _done_for >= DONE_SECONDS:
        _phase = Phase.PAUSED
        if Game.skiing == Game.Skiing.DRILL:
            var scores: Array[float] = []
            for skier in _runs.size():
                scores.append(_drill_score(skier))
            Training.finish_drills(scores, DRILL_WELL)
        else:
            Game.finish_run(_runs)


## A player who left the picture skis on when they are back: no button to
## press (DESIGN.md, 5.5).
func _process_paused(delta: float) -> void:
    if not _paused_absent:
        return
    var seen := false
    for controls in _controls:
        seen = seen or controls.status != "Absent"
    _back_for = _back_for + delta if seen else 0.0
    if _back_for >= BACK_SECONDS:
        _go_on()


func _pause() -> void:
    if _phase == Phase.PAUSED:
        return
    _paused_absent = false
    _back_for = 0.0
    _phase_before_pause = _phase
    _phase = Phase.PAUSED
    _set_hands(true)
    _pause_buttons.clear()
    # TRANSLATORS: the pause menu: go on skiing
    _pause_buttons.append(DwellButton.make(tr("Go on"), Vector2(300, 200), _resume))
    # TRANSLATORS: the pause menu: back to the mountain (or the world map)
    _pause_buttons.append(DwellButton.make(tr("Back"), Vector2(300, 200), _back))
    # TRANSLATORS: the pause menu: quit the game
    _pause_buttons.append(DwellButton.make(tr("Quit"), Vector2(300, 200), _quit))
    var x := (size.x - 3 * 300 - 2 * 40) * 0.5
    for k in _pause_buttons.size():
        var button := _pause_buttons[k]
        button.position = Vector2(x + k * 340, size.y * 0.5 - 60)
        button.key = (KEY_1 + k) as Key
        add_child(button)


## Ski on from where the pause came, at once.
func _go_on() -> void:
    _clear_pause()
    _phase = _phase_before_pause
    _set_hands(_phase == Phase.PRACTICE)


func _clear_pause() -> void:
    _paused_absent = false
    _back_for = 0.0
    for button in _pause_buttons:
        button.queue_free()
    _pause_buttons.clear()


func _resume() -> void:
    _clear_pause()
    if _phase_before_pause == Phase.SKIING:
        # NOTE (mristin):
        # Back at the start gate of 5.4, without the practice.
        _phase = Phase.START
    else:
        _phase = _phase_before_pause
    _set_hands(_phase == Phase.PRACTICE)


func _back() -> void:
    match Game.skiing:
        Game.Skiing.LEVEL:
            Game.goto(Game.MOUNTAIN)
        Game.Skiing.DRILL:
            Game.goto(Game.TRAINING)
        _:
            Game.goto(Game.WORLD_MAP)


func _quit() -> void:
    Game.quit()


func _draw_hud() -> void:
    var font := ThemeDB.fallback_font
    _draw_story_background()
    var half := size.x / _runs.size()
    for skier in _runs.size():
        var run := _runs[skier]
        var left := half * skier
        if not _story_told():
            _draw_corner(Vector2(left + 24, 24), run)
        var y := size.y * 0.2
        for message: Array in _messages[skier]:
            var alpha := clampf(float(message[1]) / 0.4, 0.0, 1.0)
            var text := str(message[0])
            _hud.draw_string(
                font,
                Vector2(left + 4, y + 4),
                text,
                HORIZONTAL_ALIGNMENT_CENTER,
                half,
                64,
                Color(0, 0, 0, 0.5 * alpha)
            )
            _hud.draw_string(
                font,
                Vector2(left, y),
                text,
                HORIZONTAL_ALIGNMENT_CENTER,
                half,
                64,
                Color(1.0, 0.85, 0.2, alpha)
            )
            y += 72
    match _phase:
        Phase.PRACTICE:
            _draw_banner(_practice_text())
        Phase.START:
            if _panel.running():
                _draw_banner(CameraPanel.command_of(_worst_status()))
            else:
                # TRANSLATORS: the start gate without the camera: the keyboard plays
                _draw_banner(tr("Arrows steer, down tucks, space jumps"))
        Phase.COUNTDOWN:
            # TRANSLATORS: Mrs. Ibex counts down at the start gate, e.g., "3"
            _draw_banner(tr("{count}…").format({"count": ceili(_countdown)}))
        Phase.PAUSED:
            if not _pause_buttons.is_empty():
                _hud.draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.35))
                # TRANSLATORS: the title of the pause menu
                var title := tr("Pause")
                if _paused_absent:
                    # TRANSLATORS: the pause after the player left the picture
                    title = tr("Step back in to ski on!")
                _draw_banner(title)
    if _story_told():
        _draw_story()


## The name of the things of the story of the mountain, e.g., "Mittens".
static func story_things(mountain: Mountain) -> String:
    var name := TranslationServer.translate(mountain.item_name)
    return name.substr(0, 1).to_upper() + name.substr(1)


func _practice_text() -> String:
    match str(PRACTICE[_practice_step]):
        "lunge_left":
            # TRANSLATORS: the practice at the start gate: a lateral lunge to the left
            return tr("Lunge to the left!")
        "lunge_right":
            # TRANSLATORS: the practice at the start gate: a lateral lunge to the right
            return tr("Lunge to the right!")
        "tuck":
            # TRANSLATORS: the practice at the start gate: hips down into a tuck
            return tr("Tuck: hips down!")
    # TRANSLATORS: the practice at the start gate: a real jump
    return tr("Jump!")


## The friend of the mountain asks for help at the start (DESIGN.md, 6.5),
## on a painted card: the thing to collect in the medallion on the left, the
## story on the panel on the right.
func _draw_story() -> void:
    var mountain := _tracks[0].mountain
    var font := ThemeDB.fallback_font
    var width := size.x * 0.66
    var height := width * STORY_CARD.get_height() / STORY_CARD.get_width()
    var rect := Rect2((size.x - width) * 0.5, size.y - height - 24, width, height)
    _hud.draw_texture_rect(STORY_CARD, rect, false)
    Drawings.fog = 0.0
    Items.icon(
        _hud,
        rect.position + rect.size * MEDALLION_CENTER,
        width * MEDALLION_RADIUS * 0.7,
        mountain.item,
        mountain.item_color,
        Items.painting(mountain.id)
    )
    var text := Rect2(rect.position + rect.size * TEXT_AREA.position, rect.size * TEXT_AREA.size)
    var font_size := 36
    var line_height := 48.0
    var lines := DwellButton._wrap(font, tr(mountain.story_intro), text.size.x, font_size)
    var y := text.get_center().y - line_height * lines.size() * 0.5 + font_size * 0.95
    for line in lines:
        _hud.draw_string(
            font,
            Vector2(text.position.x, y),
            line,
            HORIZONTAL_ALIGNMENT_CENTER,
            text.size.x,
            font_size,
            Screen.INK
        )
        y += line_height


## Whether the story is told: at the start gate and in the countdown of a level.
func _story_told() -> bool:
    if Game.skiing == Game.Skiing.DRILL:
        return false
    return _phase == Phase.START or _phase == Phase.COUNTDOWN


## Leonie at the start gate fills the screen behind the story, cut to cover it.
func _draw_story_background() -> void:
    if not _story_told():
        return
    var alpha := 1.0
    if _phase == Phase.COUNTDOWN:
        alpha = clampf(_countdown - 0.2, 0.0, 1.0)
    var picture := STORY_BACKGROUND.get_size()
    var zoom := maxf(size.x / picture.x, size.y / picture.y)
    var shown := size / zoom
    _hud.draw_texture_rect_region(
        STORY_BACKGROUND,
        Rect2(Vector2.ZERO, size),
        Rect2((picture - shown) * 0.5, shown),
        Color(1, 1, 1, alpha)
    )


## A banner across the middle; while the story is told, on the right under the
## camera, beside Leonie at the start gate. A long text gets a smaller font.
func _draw_banner(text: String) -> void:
    var font := ThemeDB.fallback_font
    var rect := Rect2(size.x * 0.2, size.y * 0.34, size.x * 0.6, 120)
    if _story_told():
        rect = Rect2(size.x * 0.5, size.y * 0.4, size.x * 0.47, 120)
    var font_size := 64
    var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
    if width > rect.size.x - 48:
        font_size = maxi(28, floori(font_size * (rect.size.x - 48) / width))
    _hud.draw_rect(rect, Color(0.12, 0.16, 0.24, 0.75))
    _hud.draw_string(
        font,
        Vector2(rect.position.x, rect.position.y + 60 + font_size * 0.35),
        text,
        HORIZONTAL_ALIGNMENT_CENTER,
        rect.size.x,
        font_size,
        Color.WHITE
    )


func _draw_corner(at: Vector2, run: SkiRun) -> void:
    var font := ThemeDB.fallback_font
    var lines: Array[String] = []
    var total := run.track.count(RunThing.Kind.ITEM)
    if total > 0:
        # TRANSLATORS: the things of the story found of all, e.g., "Mittens 3 / 12"
        lines.append(
            tr("{things} {found} / {total}").format(
                {"things": story_things(run.track.mountain), "found": run.items, "total": total}
            )
        )
    var jumps := run.jump_count()
    if jumps > 0:
        # TRANSLATORS: the jumps made of all, in the corner of the run
        lines.append(tr("Jumps {made} / {total}").format({"made": run.jumps_made, "total": jumps}))
    if run.cloud_z != -INF:
        # TRANSLATORS: how far the snow cloud is behind, in metres
        lines.append(
            tr("Cloud {metres} m behind").format({"metres": maxi(0, int(run.z - run.cloud_z))})
        )
    var rect := Rect2(at, Vector2(330, 56 + 40 * lines.size()))
    _hud.draw_rect(rect, Color(1, 1, 1, 0.75))
    Drawings.fog = 0.0
    Drawings.heart_shape(_hud, at + Vector2(34, 30), 18.0)
    _hud.draw_string(
        font,
        at + Vector2(64, 42),
        "× %d" % run.hearts,
        HORIZONTAL_ALIGNMENT_LEFT,
        -1,
        34,
        Screen.INK
    )
    var y := at.y + 88
    for line in lines:
        _hud.draw_string(
            font, Vector2(at.x + 16, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Screen.INK
        )
        y += 40
    # The progress down the run.
    var share := clampf(run.z / run.track.length, 0.0, 1.0)
    _hud.draw_rect(Rect2(at.x, rect.end.y + 8, rect.size.x, 10), Color(1, 1, 1, 0.6))
    _hud.draw_rect(Rect2(at.x, rect.end.y + 8, rect.size.x * share, 10), Color("e0457b"))
