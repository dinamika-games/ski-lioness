extends SceneTree

## Check that the skier does not wobble on the screen when the player stands
## still (DESIGN.md, 6.1): with no steer, the run and its curves may carry her
## sideways, but smoothly, never back and forth. The view once summed the
## curves from the next segment on, and the skier jumped sideways each time
## the camera passed a segment, four times a second.
##
## Then the player steers left for a second and stands still again: the skier
## must then stay where she is on the screen. The camera once followed her with
## a delay, so she slid back to the middle of the screen after a turn, which
## the player took for a turn the other way.
##
## Prints "RESULT: OK" when all is well.

## The skier on the screen may change her sideways speed by at most this many
## pixels a frame, frame to frame (the jumps were 7 px).
const MAX_JERK := 0.5

## Ski this many seconds without steering, from the start of the run.
const SECONDS := 8.0

## Then steer left for this long...
const STEER_SECONDS := 1.0

## ...and after a moment to straighten the skis, she may move on the screen
## at most this many pixels for this many seconds.
const SETTLE_SECONDS := 0.6
const AFTER_SECONDS := 2.0
const MAX_DRIFT := 3.0

var _scene: Node = null
var _xs: Array[float] = []
var _done := false
var _steered_at := -1.0
var _after: Array[float] = []


func _initialize() -> void:
    _scene = load("res://scenes/run/run.tscn").instantiate()
    root.add_child(_scene)


func _process(_delta: float) -> bool:
    if _done:
        return false
    var runs: Array = _scene.get("_runs")
    var views: Array = _scene.get("_views")
    if runs.is_empty() or views.is_empty():
        return false
    var run: SkiRun = runs[0]
    var view: RoadView = views[0]
    # NOTE (mristin):
    # The view draws after the first frame; the countdown starts at once
    # without the camera, so the skier skis from about 3 s on.
    if run.time > 0.2 and run.time < SECONDS:
        _xs.append(view.skier_screen_x())
    if run.time >= SECONDS and _steered_at < 0.0:
        _steered_at = run.time
        _press(true)
    if _steered_at >= 0.0:
        var since := run.time - _steered_at
        if since >= STEER_SECONDS and Input.is_physical_key_pressed(KEY_LEFT):
            _press(false)
        if since >= STEER_SECONDS + SETTLE_SECONDS:
            _after.append(view.skier_screen_x())
        if since >= STEER_SECONDS + SETTLE_SECONDS + AFTER_SECONDS:
            _done = true
            _check()
    return false


func _press(pressed: bool) -> void:
    var key := InputEventKey.new()
    key.keycode = KEY_LEFT
    key.physical_keycode = KEY_LEFT
    key.pressed = pressed
    Input.parse_input_event(key)


func _check() -> void:
    var failures: Array[String] = []
    if _xs.size() < 120:
        failures.append("the skier skied only %d frames" % _xs.size())
    var worst := 0.0
    var at := 0
    for k in range(2, _xs.size()):
        var jerk := absf((_xs[k] - _xs[k - 1]) - (_xs[k - 1] - _xs[k - 2]))
        if jerk > worst:
            worst = jerk
            at = k
    if worst > MAX_JERK:
        failures.append(
            (
                "the skier wobbles: her sideways speed on the screen changed by %.1f px at frame %d"
                % [worst, at]
            )
        )
    var drift := 0.0
    if _after.size() < 60:
        failures.append("too few frames after the turn: %d" % _after.size())
    else:
        drift = _after.max() - _after.min()
    if drift > MAX_DRIFT:
        failures.append(
            "after a turn, the skier slides %.0f px across the screen, standing still" % drift
        )
    if failures.is_empty():
        var message := "RESULT: OK (the worst change of the sideways speed: %.2f px; "
        message += "after a turn: %.1f px)"
        print(message % [worst, drift])
    else:
        for failure in failures:
            print("FAIL: " + failure)
        print("RESULT: FAILED (%d)" % failures.size())
    quit(0 if failures.is_empty() else 1)
