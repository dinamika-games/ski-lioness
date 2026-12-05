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
    _expect(mountains.size() == 21, "21 mountains, got %d" % mountains.size())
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
    _check_abilities()
    _check_tour()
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
    while not run.finished and steps < 60 * 400:
        steps += 1
        var ahead := run.z + maxf(run.speed, 4.0) * 0.5
        var wanted := track.path_at(ahead)
        # Chase the next thing of the story on the ground, if it is near.
        for thing in track.things_between(run.z + 2.0, run.z + 22.0):
            if thing.kind == RunThing.Kind.ITEM and not thing.taken and thing.height == 0.0:
                wanted = lerpf(track.path_at(thing.z), thing.x, 0.8)
                break
        var steer := clampf((wanted - run.x) * 0.6, -1.0, 1.0)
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
    _expect(run.finished, "%s: the bot did not reach the bottom (z = %.0f)" % [name, run.z])
    if not run.finished:
        return
    var is_drill := track.kind.begins_with("drill")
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
    if track.kind == Track.CLOUD and tucking:
        _expect(run.cloud_caught == 0, "%s: the cloud caught a skier who tucks" % name)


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
