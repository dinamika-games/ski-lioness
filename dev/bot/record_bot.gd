extends Node

## Ski a level with a bot, to record how the run looks (for tuning, not a
## test): the bot follows the run around the trees, jumps over the logs it
## is told to and skis into the others, and runs into the rocks and the
## animals it is told to.
##
## Record a movie (the events go to the standard output with their frame)::
##
##     godot --path . --resolution 1280x720 --fixed-fps 30 \
##         --write-movie /tmp/bot.avi res://dev/bot/record_bot.tscn -- \
##         --no-camera --fresh --mountain=hoch_ybrig --level=3 \
##         --miss-logs=1,3 --hit-rocks=1 --hit-animals=1 --seconds=90
##
## The logs, the rocks and the animals are counted from 0 in the order she
## meets them.

const RUN_SCENE := preload("res://scenes/run/run.tscn")

var _run_node: Node = null
var _seconds := 90.0
var _time := 0.0
var _frame := 0
var _speed_before := 0.0


class BotControls:
    extends SkierControls

    ## Which of the logs she skis into, and which rocks and animals she hits
    ## (counted from 0).
    var miss_logs: Array[int] = []
    var hit_rocks: Array[int] = []
    var hit_animals: Array[int] = []

    var run: SkiRun = null

    var _seen := {}
    var _counts := {}
    var _jumped_for := {}

    func _init() -> void:
        super(0, 1, null)
        status = "Ready"

    ## The number of [param thing] among its kind, in the order met.
    func _number(thing: RunThing) -> int:
        if not _seen.has(thing):
            var n := int(_counts.get(thing.kind, 0))
            _counts[thing.kind] = n + 1
            _seen[thing] = n
        return int(_seen[thing])

    func _wants_to_hit(thing: RunThing) -> bool:
        match thing.kind:
            RunThing.Kind.LOG:
                return _number(thing) in miss_logs
            RunThing.Kind.ROCK:
                return _number(thing) in hit_rocks
            RunThing.Kind.ANIMAL:
                return _number(thing) in hit_animals
        return false

    func read(_delta: float) -> void:
        jumped = false
        tuck = 0.0
        if run == null or run.tumbling > 0.0:
            steer = 0.0
            return
        var track := run.track
        var target := track.path_at(run.z + 10.0)
        var aimed := false
        # Aim at the next thing to hit, or the next log (straight over it).
        for thing in track.things_between(run.z, run.z + 30.0):
            var wanted := thing.kind == RunThing.Kind.LOG or _wants_to_hit(thing)
            if thing.kind == RunThing.Kind.ANIMAL:
                wanted = wanted and thing.animal_state != RunThing.AnimalState.GONE
            if wanted:
                target = thing.x
                aimed = true
                break
        for animal in track.animals:
            if aimed:
                break
            if animal.z > run.z and animal.z < run.z + 35.0 and _wants_to_hit(animal):
                target = animal.x
                aimed = true
        # Steer around the trees and the rocks not to be hit.
        if not aimed:
            for thing in track.things_between(run.z, run.z + 18.0):
                if thing.kind != RunThing.Kind.TREE and thing.kind != RunThing.Kind.ROCK:
                    continue
                var clear := thing.radius + 1.3
                if absf(target - thing.x) < clear:
                    var away := signf(target - thing.x)
                    if away == 0.0:
                        away = 1.0
                    target = thing.x + away * clear
        var heading := atan2(target - run.x, 9.0)
        steer = clampf(heading / SkiRun.MAX_HEADING * 1.4, -1.0, 1.0)
        # Jump for a log in time, unless she is to ski into it.
        for thing in track.things_between(run.z, run.z + run.speed * 0.8):
            if thing.kind == RunThing.Kind.LOG and not _jumped_for.has(thing):
                if not _wants_to_hit(thing):
                    _jumped_for[thing] = true
                    jumped = true


func _ready() -> void:
    var bot := BotControls.new()
    for arg in OS.get_cmdline_user_args():
        var parts := arg.trim_prefix("--").split("=")
        if parts.size() != 2:
            continue
        match parts[0]:
            "mountain":
                Game.mountain_id = parts[1]
            "level":
                Game.level = int(parts[1])
            "seconds":
                _seconds = float(parts[1])
            "miss-logs":
                bot.miss_logs = _numbers(parts[1])
            "hit-rocks":
                bot.hit_rocks = _numbers(parts[1])
            "hit-animals":
                bot.hit_animals = _numbers(parts[1])
    Game.skiing = Game.Skiing.LEVEL
    _run_node = RUN_SCENE.instantiate()
    add_child(_run_node)
    bot.run = _run_node.get("_runs")[0]
    var controls: Array = _run_node.get("_controls")
    controls[0] = bot


static func _numbers(text: String) -> Array[int]:
    var numbers: Array[int] = []
    for part in text.split(",", false):
        numbers.append(int(part))
    return numbers


func _process(delta: float) -> void:
    _time += delta
    _frame += 1
    var run: SkiRun = _run_node.get("_runs")[0]
    for event in run.events:
        var fall := ""
        if event == SkiRun.CRASHED:
            fall = " (%s, %.1f s)" % [SkiRun.Fall.keys()[run.fall_kind], run.tumble_length]
            fall += " at %.1f m/s" % _speed_before
        print(
            (
                "frame %d t %.2f z %.1f x %.1f h %.2f: %s%s"
                % [_frame, _time, run.z, run.x, run.height, event, fall]
            )
        )
    _speed_before = run.speed
    if _time >= _seconds or (run.finished and run.time - run.finish_time > 2.0):
        get_tree().quit()
