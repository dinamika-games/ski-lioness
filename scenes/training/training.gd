class_name Training
extends Screen

## The stamp and the training after a mountain (DESIGN.md, sections 7.6 and
## 9): the stamp of the mountain in the passport, then Mrs. Ibex asks "What
## shall we train?", each skier chooses speed, turns or jumps (with two
## skiers, each in her half), skis a short drill of that move, and gets one
## step of it, and a medal if the drill went well.

enum Stage { CHOOSE, RESULT }

## Mrs. Ibex, the ski teacher, and the medals of the drills (cut by
## dev/pickups/make_pickups.py).
const MRS_IBEX: Texture2D = preload("res://scenes/training/mrs_ibex.png")
const MEDALS := {
    "speed": preload("res://scenes/training/medal_speed.png"),
    "turns": preload("res://scenes/training/medal_turns.png"),
    "jumps": preload("res://scenes/training/medal_jumps.png"),
}

## The stage the screen shows next, and the scores of the last drills.
static var stage := Stage.CHOOSE
static var scores: Array[float] = []
static var well_from := 0.7

var _chosen: Array[String] = ["", ""]
var _cards: Array[DwellButton] = []
var _stamped_new := false
var _shown := 0.0


## The drills are done: note the training and show the result.
static func finish_drills(drill_scores: Array[float], well: float) -> void:
    scores = drill_scores
    well_from = well
    for skier in drill_scores.size():
        Game.tour.train(skier, Game.drills[skier], drill_scores[skier] >= well, Game.mountain_id)
    stage = Stage.RESULT
    Game.save()
    Game.goto(Game.TRAINING)


func build() -> void:
    if stage == Stage.CHOOSE:
        _stamped_new = Game.tour.stamp(Game.mountain_id)
        _show_choices()
    else:
        # TRANSLATORS: after the training: on to the world map
        var on := card(tr("World map"), _on_world_map)
        on.band = Color("3aa04a")
        add_row([on] as Array[DwellButton], size.y - 300)


func _show_choices() -> void:
    var half := size.x / Game.players
    for skier in Game.players:
        var buttons: Array[DwellButton] = []
        for ability in Abilities.KINDS:
            var button := card(
                Screen.ability_name(ability), _on_chosen.bind(skier, ability), Vector2(260, 260)
            )
            button.picture = _ability_picture.bind(ability)
            var step := Game.tour.abilities[skier].step_of(ability)
            # TRANSLATORS: the step of an ability on its card, e.g., "Step 3 of 10"
            button.detail = tr("Step {step} of {top}").format(
                {"step": step, "top": Abilities.MAX_STEP}
            )
            button.enabled = step < Abilities.MAX_STEP
            buttons.append(button)
        var width := 3 * 260 + 2 * 20
        var x := half * skier + (half - width) * 0.5
        for k in buttons.size():
            buttons[k].position = Vector2(x + k * 280, 520)
            if Game.players == 1:
                buttons[k].key = (KEY_1 + k) as Key
            add_child(buttons[k])
            _cards.append(buttons[k])


func _on_chosen(skier: int, ability: String) -> void:
    _chosen[skier] = ability
    for button in _cards:
        button.queue_redraw()
    for k in Game.players:
        if _chosen[k].is_empty():
            return
    stage = Stage.RESULT
    var chosen: Array[String] = []
    for k in Game.players:
        chosen.append(_chosen[k])
    Game.ski_drills(chosen)


func _on_world_map() -> void:
    stage = Stage.CHOOSE
    Game.goto(Game.WORLD_MAP)


func _process(delta: float) -> void:
    super._process(delta)
    _shown += delta


func _ability_picture(canvas: CanvasItem, box: Rect2, ability: String) -> void:
    var center := box.get_center() + Vector2(0, box.size.y * 0.35)
    Drawings.fog = 0.0
    Drawings.clock = _shown
    var lean := 0.0
    var tuck := 0.0
    var air := 0.0
    match ability:
        "speed":
            tuck = 1.0
        "turns":
            lean = sin(_shown * 2.5)
        "jumps":
            air = maxf(0.0, sin(_shown * 3.0)) * 0.5
    Drawings.skier(canvas, center, box.size.y * 0.5, 0, lean, tuck, air, 0.0, Abilities.new())


func draw_screen() -> void:
    var mountain := Game.mountain()
    Backdrop.draw(self, Rect2(0, 0, size.x, 420), 420.0, mountain, 0.0)
    var font := ThemeDB.fallback_font
    if stage == Stage.CHOOSE:
        # The stamp, pressed onto the passport.
        var press := clampf(_shown / 0.6, 0.0, 1.0)
        var center := Vector2(size.x * 0.5, 230)
        var radius := lerpf(220.0, 120.0, press)
        draw_circle(center, radius * 1.02, Color(1, 1, 1, 0.85))
        Screen.draw_stamp(self, center, radius)
        # The name in the middle of the stamp, between its star and its peaks.
        var name_width := radius * 1.5
        var name_size := int(radius * 0.3)
        while (
            name_size > 14
            and (
                font.get_string_size(tr(mountain.name), HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x
                > name_width
            )
        ):
            name_size -= 2
        draw_string(
            font,
            center + Vector2(-name_width * 0.5, name_size * 0.35),
            tr(mountain.name),
            HORIZONTAL_ALIGNMENT_CENTER,
            name_width,
            name_size,
            Color("b8332a")
        )
        # Mrs. Ibex stands on the snow beside the stamp, and asks.
        var tall := 380.0
        var wide := tall * MRS_IBEX.get_width() / MRS_IBEX.get_height()
        var feet := Vector2(size.x * 0.5 - 420.0, 412.0)
        Drawings.shadow(self, feet, 100.0, 1.6)
        draw_texture_rect(
            MRS_IBEX, Rect2(feet - Vector2(wide * 0.5, tall), Vector2(wide, tall)), false
        )
        # TRANSLATORS: Mrs. Ibex, the ski teacher, asks after every mountain
        draw_title(tr("Mrs. Ibex: What shall we train?"), 470.0, 48)
        for skier in Game.players:
            if not _chosen[skier].is_empty():
                var half := size.x / Game.players
                # TRANSLATORS: a skier chose what to train, e.g., "Leonie trains: Jumps"
                var text := tr("{name} trains: {ability}").format(
                    {
                        "name": tr("Leonie") if skier == 0 else tr("Leo"),
                        "ability": Screen.ability_name(_chosen[skier])
                    }
                )
                draw_string(
                    font,
                    Vector2(half * skier, 860),
                    text,
                    HORIZONTAL_ALIGNMENT_CENTER,
                    half,
                    36,
                    INK
                )
        return
    # TRANSLATORS: the title after the training drill
    draw_title(tr("Well trained!"), 110.0, 64)
    for skier in scores.size():
        var half := size.x / scores.size()
        var ability := Game.drills[skier]
        var y := 220.0
        # TRANSLATORS: the step of an ability gained in the training, e.g., "+1 Speed"
        var gained := tr("+1 {ability}").format({"ability": Screen.ability_name(ability)})
        draw_string(
            font, Vector2(half * skier, y + 60), gained, HORIZONTAL_ALIGNMENT_CENTER, half, 56, INK
        )
        if scores[skier] >= well_from:
            var medal := Vector2(half * skier + half * 0.5, y + 170)
            var picture: Texture2D = MEDALS.get(ability, MEDALS["speed"])
            var tall := 150.0
            var wide := tall * picture.get_width() / picture.get_height()
            draw_texture_rect(
                picture, Rect2(medal - Vector2(wide, tall) * 0.5, Vector2(wide, tall)), false
            )
            # TRANSLATORS: the drill went well: a medal for the passport
            draw_string(
                font,
                Vector2(half * skier, y + 270),
                tr("A medal for the passport!"),
                HORIZONTAL_ALIGNMENT_CENTER,
                half,
                32,
                INK
            )
        Screen.draw_skier_card(
            self, Vector2(half * skier + half * 0.5 - 165, 560), skier, Game.tour.abilities[skier]
        )
