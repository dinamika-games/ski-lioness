extends Screen

## The bottom of a run (DESIGN.md, section 12): the stars of the level, big,
## one after the other; the things of the story, the jumps, the hearts and the
## hidden thing found;
## the best time if beaten. Then the lift, or after the fifth level the stamp
## and the training.

## A star comes this long after the one before.
const STAR_SECONDS := 0.6

var _shown := 0.0


func build() -> void:
    var buttons: Array[DwellButton] = []
    match Game.skiing:
        Game.Skiing.LEVEL:
            if Game.level >= Tour.LEVELS_PER_MOUNTAIN:
                # TRANSLATORS: after the fifth level: the stamp in the passport and the training
                var stamp := card(tr("The stamp!"), _on_stamp)
                stamp.band = Color("f2c14e")
                buttons.append(stamp)
            else:
                # TRANSLATORS: after a level: up with the lift to the next level
                var lift := card(tr("On to the lift"), _on_lift)
                lift.band = Color("3aa04a")
                buttons.append(lift)
            # TRANSLATORS: ski the same level again, for more stars
            buttons.append(card(tr("Again"), _on_again))
        Game.Skiing.FREE_RIDE:
            # TRANSLATORS: in the free ride: the lift takes the skiers up again
            var again := card(tr("Up again"), _on_up_again)
            again.band = Color("3aa04a")
            buttons.append(again)
            buttons.append(card(tr("World map"), _on_world_map))
        Game.Skiing.HOME:
            # TRANSLATORS: after the last level of the tour: the feast at the hut
            var feast := card(tr("The feast!"), _on_feast)
            feast.band = Color("f2c14e")
            buttons.append(feast)
    add_row(buttons, size.y - 320)


func _on_again() -> void:
    Game.ski_level(Game.level)


func _on_up_again() -> void:
    Game.ski_free_ride()


func _on_world_map() -> void:
    Game.goto(Game.WORLD_MAP)


func _on_feast() -> void:
    Game.goto(Game.FEAST)


func _on_lift() -> void:
    Game.goto(Game.LIFT)


func _on_stamp() -> void:
    Game.goto(Game.TRAINING)


func _process(delta: float) -> void:
    super._process(delta)
    _shown += delta


func draw_screen() -> void:
    var mountain := Game.mountain()
    Backdrop.draw(self, Rect2(0, 0, size.x, 360), 360.0, mountain, 0.0)
    var font := ThemeDB.fallback_font
    var title := ""
    match Game.skiing:
        Game.Skiing.LEVEL:
            title = "%s · %s" % [tr(mountain.name), MountainScreen.level_name(Game.level)]
        Game.Skiing.FREE_RIDE:
            # TRANSLATORS: the title at the bottom of the free ride, e.g., "Free ride · Davos"
            title = tr("Free ride · {mountain}").format({"mountain": tr(mountain.name)})
        _:
            # TRANSLATORS: the title at the bottom of the last level of the tour
            title = tr("Home in the spring snow")
    draw_title(title, 90.0, 56)
    var half := size.x / Game.last_runs.size()
    for skier in Game.last_runs.size():
        var run := Game.last_runs[skier]
        var left := half * skier
        var panel := Rect2(left + half * 0.5 - 380, 150, 760, 560)
        draw_panel(panel)
        if Game.skiing == Game.Skiing.LEVEL:
            var earned := run.stars()
            for k in 3:
                var visible_after := STAR_SECONDS * (k + 1)
                var center := Vector2(panel.get_center().x + (k - 1) * 150, panel.position.y + 110)
                StarShape.draw(self, center, 64.0, k < earned and _shown >= visible_after)
        var lines: Array[String] = []
        var total := run.track.count(RunThing.Kind.ITEM)
        if total > 0:
            lines.append(
                tr("{things} {found} / {total}").format(
                    {"things": RunScene.story_things(mountain), "found": run.items, "total": total}
                )
            )
        if run.jump_count() > 0:
            lines.append(
                tr("Jumps {made} / {total}").format(
                    {"made": run.jumps_made, "total": run.jump_count()}
                )
            )
        # TRANSLATORS: the gingerbread hearts picked up in the run
        lines.append(tr("Hearts {count}").format({"count": run.hearts}))
        if run.track.kind == Track.CLOUD:
            if run.cloud_caught == 0:
                # TRANSLATORS: the skier stayed ahead of the snow cloud all the way
                lines.append(tr("Ahead of the snow cloud!"))
            else:
                # TRANSLATORS: how often the snow cloud caught the skier
                lines.append(
                    tr("The cloud caught you {count} times").format({"count": run.cloud_caught})
                )
        if run.crashes > 0:
            # TRANSLATORS: how often the skier tumbled in the run
            lines.append(tr("Tumbles {count}").format({"count": run.crashes}))
        if run.found_hidden:
            lines.append(tr("You found it: {thing}!").format({"thing": tr(mountain.hidden)}))
        # TRANSLATORS: the time of the run, in seconds
        var time_line := tr("Time {seconds} s").format({"seconds": int(run.finish_time)})
        if Game.last_best and Game.skiing == Game.Skiing.LEVEL:
            # TRANSLATORS: the time of the run beat the best time of the level
            time_line += "  " + tr("Best time!")
        lines.append(time_line)
        if Game.skiing == Game.Skiing.LEVEL and Game.level >= Tour.LEVELS_PER_MOUNTAIN:
            lines.append(tr(mountain.story_end))
        elif Game.skiing == Game.Skiing.LEVEL:
            # TRANSLATORS: the friend of the mountain thanks the skiers after a level
            lines.append(
                tr("The {friend} says: thank you!").format(
                    {"friend": tr(mountain.friend.replace("_", " "))}
                )
            )
        var y := panel.position.y + (230 if Game.skiing == Game.Skiing.LEVEL else 80)
        for line in lines:
            draw_string(
                font,
                Vector2(panel.position.x, y),
                line,
                HORIZONTAL_ALIGNMENT_CENTER,
                panel.size.x,
                36,
                INK
            )
            y += 48
