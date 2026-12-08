extends SceneTree

## Check the rules of skiing headless: every level of every mountain, the free
## ride, the home run and the drills are well made (a free path, no blocked
## jump), and a careful bot who stands, steers along the free path, jumps at
## the jumps and picks up the things of the story near its way reaches the
## bottom of each in 1 to 3 minutes, even untrained (DESIGN.md, section 9:
## every level can be finished without any training).
##
## Prints "RESULT: OK" when all is well.

const DT := 1.0 / 60.0

var _failures: Array[String] = []


func _initialize() -> void:
    var mountains := Mountain.all()
    _expect(mountains.size() == 22, "22 mountains, got %d" % mountains.size())
    for mountain in mountains:
        for level in range(1, 6):
            var track := LevelMaker.level_of(mountain, level)
            _check_track(track, "%s %d" % [mountain.id, level])
            _ski(track, "%s %d" % [mountain.id, level], false)
            _ski(LevelMaker.level_of(mountain, level), "%s %d tuck" % [mountain.id, level], true)
        _check_track(LevelMaker.free_ride(mountain, 0), "%s free" % mountain.id)
        for ability in Abilities.KINDS:
            _ski(LevelMaker.drill(mountain, ability), "%s drill %s" % [mountain.id, ability], false)
    _ski(LevelMaker.home(Mountain.by_id("hoch_ybrig")), "home", false)
    _check_same_twice()
    _check_animal_bump()
    _check_tree_looks()
    _check_branches_hit()
    _check_crash_slide()
    _check_abilities()
    _check_tour()
    _check_save()
    if _failures.is_empty():
        print("RESULT: OK")
    else:
        for failure in _failures:
            printerr("FAIL: " + failure)
        print("RESULT: FAILED (%d)" % _failures.size())
    quit(0 if _failures.is_empty() else 1)


func _expect(condition: bool, message: String) -> void:
    if not condition:
        _failures.append(message)


func _check_track(track: Track, name: String) -> void:
    for problem in track.check():
        _failures.append("%s: %s" % [name, problem])


## Ski the [param track] with a careful bot; check the time and the bottom.
func _ski(track: Track, name: String, tucking: bool) -> void:
    var run := SkiRun.new(track, Abilities.new(), 0)
    var jumped_at := -INF
    var steps := 0
    var buddies := 0
    while not run.finished and steps < 60 * 400:
        steps += 1
        var ahead := run.z + maxf(run.speed, 4.0) * 0.5
        var wanted := track.path_at(ahead)
        # Chase the next thing of the story on the ground, if it is near
        # (as far as a player looks ahead: farther at speed).
        for thing in track.things_between(run.z + 2.0, run.z + maxf(22.0, run.speed * 1.2)):
            if thing.kind == RunThing.Kind.ITEM and not thing.taken and thing.height == 0.0:
                wanted = lerpf(track.path_at(thing.z), thing.x, 0.8)
                break
        # Aim from where the skier will be in a moment, as a player does: else
        # the bot overshoots its line at speed and hits what stands beside it.
        var soon := run.x + run.speed * sin(run.heading) * 0.4
        var steer := clampf((wanted - soon) * 0.6, -1.0, 1.0)
        var tuck := 0.0
        if tucking and track.open_at(run.z) and track.open_at(ahead + 20.0):
            tuck = 1.0
        if track.kind == Track.DRILL_SPEED:
            tuck = 0.0 if run.z >= track.flags_from else 1.0
        var jump := false
        for thing in track.things_between(run.z, run.z + run.speed * 0.6):
            if thing.jumpable() and run.time - jumped_at > 1.5:
                jump = true
                jumped_at = run.time
        track.step_animals(DT, [run.z] as Array[float], [run.speed] as Array[float])
        run.step(DT, steer, tuck, jump)
        if SkiRun.BUDDY in run.events:
            buddies += 1
        if run.buddies != null and run.buddies.current != null:
            var buddy := run.buddies.current
            _expect(
                absf(buddy.x) <= track.half_width,
                "%s: the buddy left the run (x = %.1f)" % [name, buddy.x]
            )
    _expect(run.finished, "%s: the bot did not reach the bottom (z = %.0f)" % [name, run.z])
    if not run.finished:
        return
    var is_drill := track.kind.begins_with("drill")
    if not is_drill:
        _expect(buddies >= 2, "%s: only %d animals skied along" % [name, buddies])
        if not track.mountain.animals.is_empty() and track.length > 600.0:
            _expect(
                track.count(RunThing.Kind.ANIMAL) >= 2,
                "%s: only %d animals cross" % [name, track.count(RunThing.Kind.ANIMAL)]
            )
    else:
        _expect(buddies == 0, "%s: an animal skied along in a drill" % name)
    var shortest := 25.0 if is_drill or track.mountain.id == "dubai" else 55.0
    _expect(
        run.finish_time >= shortest and run.finish_time <= 190.0,
        "%s: took %.0f s" % [name, run.finish_time]
    )
    _expect(run.crashes <= 3, "%s: the careful bot crashed %d times" % [name, run.crashes])
    _expect(run.stars() >= 1, "%s: no star at the bottom" % name)
    if track.kind == Track.WARM_UP:
        _expect(run.goal_reached(), "%s: the careful bot missed the story" % name)
        _expect(run.hearts > 0, "%s: no heart picked up" % name)
    if track.kind == Track.FOG:
        _expect(track.fog_banks.size() == 3, "%s: not three patches of fog" % name)
        _expect(track.fog_at(0.0) == 0.0, "%s: fog at the start" % name)
        _expect(track.fog_at(track.length) == 0.0, "%s: fog at the bottom" % name)
        var middle := (track.fog_banks[0].x + track.fog_banks[0].y) * 0.5
        _expect(track.fog_at(middle) == 1.0, "%s: no thick fog in a patch" % name)


## Bumping into an animal is a crash, and the animal leaps aside.
func _check_animal_bump() -> void:
    var track := LevelMaker.level_of(Mountain.by_id("davos"), 1)
    var run := SkiRun.new(track, Abilities.new(), 0)
    var animal := RunThing.new(RunThing.Kind.ANIMAL, run.z + 1.0, run.x)
    animal.what = "chamois"
    animal.from_x = -20.0
    animal.to_x = 20.0
    animal.radius = 0.6
    animal.height = 0.8
    animal.solid = true
    track.add(animal)
    track.sort()
    run.speed = 8.0
    for _k in 30:
        run.step(DT, 0.0, 0.0, false)
    _expect(run.crashes == 1, "bumping into an animal was no crash")
    _expect(
        animal.animal_state == RunThing.AnimalState.LEAPING, "the bumped animal did not leap aside"
    )


## Every painted tree and rock has its foot measured (run
## `dev/trees/measure_trees.py` after painting).
func _check_tree_looks() -> void:
    for kind: String in Mountain.TREES + ["rock"]:
        var pictures := 0
        while ResourceLoader.exists("res://scenes/run/view/trees/%s_%d.png" % [kind, pictures]):
            pictures += 1
        _expect(
            TreeLooks.count(kind) == pictures,
            (
                "%s: %d pictures, but %d feet measured in data/trees.json"
                % [kind, pictures, TreeLooks.count(kind)]
            )
        )


## A skier who skis into the low branches of a wide tree, beside its trunk,
## crashes (2026-12-08: she skied through them).
func _check_branches_hit() -> void:
    for kind: String in ["spruce", "fir", "juniper"]:
        var track := LevelMaker.level_of(Mountain.by_id("davos"), 1)
        var run := SkiRun.new(track, Abilities.new(), 0)
        var tree := RunThing.new(RunThing.Kind.TREE, run.z + 2.0, run.x + 1.2)
        tree.what = kind
        LevelMaker.shape_obstacle(tree, 1.0)
        track.add(tree)
        track.sort()
        run.speed = 8.0
        for _k in 30:
            run.step(DT, 0.0, 0.0, false)
        _expect(run.crashes == 1, "she skied through the low branches of a %s" % kind)


## After a crash, she slides on down the snow past the obstacle (tripped by a
## rock, tossed over it) and slows to a stop, never into another solid thing;
## then she stands up.
func _check_crash_slide() -> void:
    var track := LevelMaker.level_of(Mountain.by_id("davos"), 1)
    var run := SkiRun.new(track, Abilities.new(), 0)
    var rock := RunThing.new(RunThing.Kind.ROCK, run.z + 2.0, run.x)
    LevelMaker.shape_obstacle(rock, 1.0)
    track.add(rock)
    track.sort()
    run.speed = 10.0
    var crash_z := -INF
    var stopped := false
    for _k in 300:
        run.step(DT, 0.0, 0.0, false)
        if SkiRun.CRASHED in run.events:
            crash_z = run.z
            _expect(run.speed > 0.0, "she stopped dead at the rock")
        if run.tumbling > 0.0 and run.speed <= 0.0:
            stopped = true
        if crash_z > -INF and run.tumbling <= 0.0:
            break
    # She trips at the near side of the rock and is tossed over it.
    _expect(crash_z > rock.z - 1.0, "she tripped far before the rock")
    _expect(run.z > rock.z, "she did not end up past the rock")
    _expect(run.z > crash_z + 1.0, "she did not slide on after the crash")
    _expect(stopped, "she did not come to a stop in the tumble")


func _check_same_twice() -> void:
    var mountain := Mountain.by_id("zermatt")
    var one := LevelMaker.level_of(mountain, 2)
    var two := LevelMaker.level_of(mountain, 2)
    _expect(one.things.size() == two.things.size(), "a level is not the same twice")


func _check_abilities() -> void:
    var skier := Abilities.new()
    for _i in 20:
        skier.train("speed")
    _expect(skier.speed == Abilities.MAX_STEP, "the speed went over the top")
    _expect(skier.speed_factor() > 1.0, "the speed did not help")
    var fresh := Abilities.new()
    _expect(fresh.dead_zone() >= skier.dead_zone(), "training made the steer worse")


func _check_tour() -> void:
    var tour := Tour.new()
    _expect(tour.level_open("davos", 1), "the first level is closed")
    _expect(not tour.level_open("davos", 2), "the second level is open before the first")
    tour.finish_level("davos", 1, 2, 80.0, PackedVector2Array(), 10)
    _expect(tour.story_found("davos") == 10, "the things of the story were not kept")
    _expect(Tour.story_total(Mountain.by_id("davos")) >= 60, "too few things in the story")
    _expect(tour.level_open("davos", 2), "the second level stays closed")
    _expect(not tour.ready_for_home(), "home before the stamps")
    for id: String in ["davos", "cedars", "afriski", "thredbo", "portillo", "whistler"]:
        tour.stamp(id)
    _expect(tour.ready_for_home(), "not home with a stamp from every continent")


## The tour survives a save: through the bytes, as in the file.
func _check_save() -> void:
    var tour := Tour.new()
    tour.at = "zermatt"
    tour.finish_level("zermatt", 2, 3, 61.5, PackedVector2Array([Vector2(1, 2)]), 4)
    tour.stamps.append("zermatt")
    tour.train(1, "jumps", true, "zermatt")
    tour.home_done = true
    var back := Tour.from_data(bytes_to_var(var_to_bytes(tour.to_data())))
    _expect(back.at == "zermatt", "save: where the skiers are")
    _expect(back.stars_of("zermatt")[1] == 3, "save: the stars")
    _expect(back.items_of("zermatt")[1] == 4, "save: the things found")
    _expect(back.best_time_of("zermatt", 2) == 61.5, "save: the best time")
    _expect(back.ghost_of("zermatt", 2).size() == 1, "save: the ghost")
    _expect(back.stamps == tour.stamps and back.medals == tour.medals, "save: stamps, medals")
    _expect(back.abilities[1].jumps == 2, "save: the abilities")
    _expect(back.home_done, "save: home done")
    _expect(Tour.from_data({"stars": 3, "at": "nowhere"}).at == "hoch_ybrig", "save: bad data")
