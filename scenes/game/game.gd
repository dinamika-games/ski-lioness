class_name Game
extends RefCounted

## The state of the game across the screens: the tour, the mode, the skiers,
## what is being skied, and the result of the last run, in static variables,
## so they outlive the scenes. The tour is saved when the game quits and at
## the bottom of every level, and read at the start (DESIGN.md, section 11).

enum Mode { TOUR, FREE_RIDE }

## What a run is.
enum Skiing { LEVEL, FREE_RIDE, DRILL, HOME }

const START := "res://scenes/main/main.tscn"
const WORLD_MAP := "res://scenes/world_map/world_map.tscn"
const MOUNTAIN := "res://scenes/mountain/mountain.tscn"
const RUN := "res://scenes/run/run.tscn"
const BOTTOM := "res://scenes/bottom/bottom.tscn"
const LIFT := "res://scenes/lift/lift.tscn"
const TRAINING := "res://scenes/training/training.tscn"
const FEAST := "res://scenes/feast/feast.tscn"

## Where the tour is saved; --fresh starts a new tour and saves nothing.
const SAVE_FILE := "user://save.dat"
const SAVE_VERSION := 1

static var tour := Tour.new()
static var mode := Mode.TOUR

## One or two skiers, side by side (DESIGN.md, section 8).
static var players := 1

## No jumps needed (DESIGN.md, 6.4).
static var quiet := false

## Whether the camera is off (--no-camera): the keyboard plays.
static var no_camera := false

## What is skied next: the mountain, the level (1 to 5), and how.
static var mountain_id := "hoch_ybrig"
static var level := 1
static var skiing := Skiing.LEVEL

## For a drill: the ability each skier trains.
static var drills: Array[String] = ["speed", "speed"]

## The laps of the free ride, so each lap is a new run.
static var lap := 0

## Whether the practice at the start gate was done in this session.
static var practiced := false

## The runs of the last level, for the bottom screen.
static var last_runs: Array[SkiRun] = []
static var last_best := false

static var fresh := false

static var _started := false


## Read the arguments of the command line, once, at the start.
static func start() -> void:
    if _started:
        return
    _started = true
    no_camera = "--no-camera" in OS.get_cmdline_user_args()
    for arg in OS.get_cmdline_user_args():
        if arg == "--quiet":
            quiet = true
        elif arg == "--fresh":
            fresh = true
        elif arg.begins_with("--players="):
            players = clampi(int(arg.trim_prefix("--players=")), 1, 2)
    load_saved()


## Read the saved tour, if there is one.
static func load_saved() -> void:
    if fresh or not FileAccess.file_exists(SAVE_FILE):
        return
    var file := FileAccess.open(SAVE_FILE, FileAccess.READ)
    if file == null:
        return
    var data: Variant = file.get_var()
    if not data is Dictionary or data.get("version") != SAVE_VERSION:
        push_warning("The save %s is not readable; a new tour starts." % SAVE_FILE)
        return
    if data.get("tour") is Dictionary:
        tour = Tour.from_data(data["tour"])
        mountain_id = tour.at


## Save the tour.
static func save() -> void:
    if fresh:
        return
    var file := FileAccess.open(SAVE_FILE, FileAccess.WRITE)
    if file == null:
        push_warning("Could not save to %s: %s" % [SAVE_FILE, FileAccess.get_open_error()])
        return
    file.store_var({"version": SAVE_VERSION, "tour": tour.to_data()})


## Save and quit.
static func quit() -> void:
    save()
    _tree().quit()


static func mountain() -> Mountain:
    var found := Mountain.by_id(mountain_id)
    return found if found != null else Mountain.all()[0]


## The vision service (C#), or null without the camera.
static func vision() -> Node:
    var node := _tree().root.get_node_or_null("/root/Vision")
    if node == null:
        return null
    var service: Node = node.get("service")
    return service


static func set_players(count: int) -> void:
    players = clampi(count, 1, 2)
    var service := vision()
    if service != null:
        service.call("SetPlayerCount", players)


static func goto(path: String) -> void:
    _tree().change_scene_to_file.call_deferred(path)


static func _tree() -> SceneTree:
    return Engine.get_main_loop() as SceneTree


## Ski the level [param chosen] of the current mountain.
static func ski_level(chosen: int) -> void:
    level = chosen
    skiing = Skiing.LEVEL
    goto(RUN)


static func ski_free_ride() -> void:
    skiing = Skiing.FREE_RIDE
    lap += 1
    goto(RUN)


static func ski_home() -> void:
    mountain_id = "hoch_ybrig"
    skiing = Skiing.HOME
    goto(RUN)


static func ski_drills(chosen: Array[String]) -> void:
    drills = chosen
    skiing = Skiing.DRILL
    goto(RUN)


## The tracks of the next run, one per skier.
static func tracks() -> Array[Track]:
    var made: Array[Track] = []
    for skier in players:
        match skiing:
            Skiing.LEVEL:
                made.append(LevelMaker.level_of(mountain(), level))
            Skiing.FREE_RIDE:
                made.append(LevelMaker.free_ride(mountain(), lap))
            Skiing.HOME:
                made.append(LevelMaker.home(mountain()))
            Skiing.DRILL:
                made.append(LevelMaker.drill(mountain(), drills[skier]))
    # NOTE (mristin):
    # Both skiers ski the same run, except in the drills of different abilities.
    if players == 2 and skiing != Skiing.DRILL:
        made[1] = made[0]
    return made


## Note the end of a run of all the skiers, and go to the bottom.
static func finish_run(runs: Array[SkiRun]) -> void:
    last_runs = runs
    last_best = false
    if skiing == Skiing.LEVEL:
        var earned := 0
        var time := INF
        var fastest: SkiRun = runs[0]
        for run in runs:
            earned = maxi(earned, run.stars())
            if run.finish_time < time:
                time = run.finish_time
                fastest = run
            if run.found_hidden:
                tour.find(mountain_id)
        var found_items := 0
        for thing in runs[0].track.things:
            if thing.kind == RunThing.Kind.ITEM and thing.taken:
                found_items += 1
        last_best = tour.finish_level(mountain_id, level, earned, time, fastest.trace, found_items)
        tour.at = mountain_id
    elif skiing == Skiing.HOME:
        tour.home_done = true
    save()
    goto(BOTTOM)
