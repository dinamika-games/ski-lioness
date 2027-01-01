extends SceneTree

## Try the stance controls with the camera and record what the vision measures
## (DESIGN.md, section 5; "Order of work", step 2).
##
## [codeblock]
## $GODOT --path . --script dev/stance/record_stance.gd -- \
##     [--plan] [--no-record] [--note=TEXT] [--frames] [--log-pose[=N]] \
##     [--players=2] [<recording.jsonl>]
## [/codeblock]
##
## It needs the camera and a display (not --headless). The screen shows the
## mirrored camera picture with the skeleton and the lines of the stance, the
## command word of the start gate (5.4), the steer and the tuck as bars, a
## lamp for every jump, a small slope to ski on, and the signals over the
## last seconds.
##
## Without [code]--plan[/code], move as you like; Space marks a moment. With
## [code]--plan[/code], the tool calls the moves one after the other (stand,
## lunge left, lunge right, tuck, tuck and lunge, slalom, jumps, quick
## stand-ups, hands up), each with a beep, and labels the recording with the
## move, so that dev/stance/analyze.py can tell whether the stance was read
## right. There is no calibration: the plan starts as soon as the player
## stands where the camera sees them well. Escape quits.
##
## The recording (only numbers: the key points and the signals, see
## VisionRecorder) goes to ~/Downloads/stance_recordings/<plan|free>-<time>.jsonl
## by default; [code]--no-record[/code] records nothing. [code]--frames[/code]
## also saves every camera frame as a picture next to it: only for developing
## the vision, only with the consent of the players (of the children, with
## the consent of their parents), and never committed.
## [code]--log-pose[/code] prints the stance into the log (see vision.gd).

const CameraView := preload("res://dev/stance/camera_view.gd")
const StanceGraphs := preload("res://dev/stance/stance_graphs.gd")
const SkiPreview := preload("res://dev/stance/ski_preview.gd")

const BACKGROUND := Color("0c0e14")
const PAPER := Color("f1f0ea")
const GOLD := Color("f2c14e")
const GREY := Color("9aa0ad")
const RED := Color("ff5a4f")
const GREEN := Color("7be0a0")

## The command words of the start gate by the status of the stance (5.4).
const COMMANDS := {
    "Absent": "STEP IN FRONT",
    "HipsHidden": "STEP BACK",
    "NoHeadroom": "STEP BACK",
    "TooFar": "COME CLOSER",
    "TooClose": "STEP BACK",
    "NarrowStance": "FEET WIDER",
    "Ready": "READY",
}

## How long the jump lamp glows after a jump, in seconds.
const JUMP_GLOW := 0.6


## A move the plan calls: its [member label] in the recording, the [member call]
## on the screen, and how many [member seconds] it lasts.
class Step:
    extends RefCounted
    var label: String
    var call: String
    var seconds: float

    func _init(a_label: String, a_call: String, some_seconds: float) -> void:
        label = a_label
        call = a_call
        seconds = some_seconds


## The moves of the plan, about a minute and a half; dev/stance/analyze.py
## knows what each should read.
var plan: Array[Step] = [
    Step.new("stand", "Stand with your feet wide, knees soft, and hold still", 6.0),
    Step.new("lunge_left", "Lunge to the LEFT and hold", 4.0),
    Step.new("stand", "Back to the middle", 3.0),
    Step.new("lunge_right", "Lunge to the RIGHT and hold", 4.0),
    Step.new("stand", "Back to the middle", 3.0),
    Step.new("lunge_left_small", "A SMALL lunge to the LEFT", 4.0),
    Step.new("stand", "Back to the middle", 3.0),
    Step.new("lunge_right_small", "A SMALL lunge to the RIGHT", 4.0),
    Step.new("stand", "Back to the middle", 3.0),
    Step.new("tuck", "Go down into a TUCK and hold", 5.0),
    Step.new("stand", "Stand up", 3.0),
    Step.new("tuck_lunge_left", "TUCK and lunge LEFT", 4.0),
    Step.new("tuck_lunge_right", "TUCK and lunge RIGHT", 4.0),
    Step.new("stand", "Stand up in the middle", 3.0),
    Step.new("slalom", "Lunge left and right, as in a slalom", 10.0),
    Step.new("stand", "Stand in the middle", 3.0),
    Step.new("jump", "JUMP!", 3.0),
    Step.new("jump", "JUMP!", 3.0),
    Step.new("jump", "JUMP!", 3.0),
    Step.new("stand", "Stand still", 3.0),
    Step.new("tuck_up_fast", "Tuck and stand up QUICKLY, a few times; do not jump", 8.0),
    Step.new("stand", "Stand still", 3.0),
    Step.new("hands_up", "Both hands up above your head, and hold", 4.0),
    Step.new("stand", "Hands down; that is all", 3.0),
]

var _service: Node
var _path := ""
var _note := ""
var _frames := false
var _record := true
var _guided := false

var _recording := false
var _moving := false
var _done := false
var _time := 0.0
var _started_at := 0.0
var _marks := 0
var _step := -1
var _step_until := 0.0

var _keys_down := {}
var _jumps_seen := 0
var _jump_glow := 0.0

var _graphs: Control
var _preview: Control
var _meters: Control
var _title: Label
var _command: Label
var _text: Label
var _status: Label
var _beep: AudioStreamPlayer


func _initialize() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg == "--frames":
            _frames = true
        elif arg == "--plan":
            _guided = true
        elif arg == "--no-record":
            _record = false
        elif arg.begins_with("--note="):
            _note = arg.trim_prefix("--note=")
        elif not arg.begins_with("--"):
            _path = arg
    if _path == "":
        _path = (
            "%s/Downloads/stance_recordings/%s-%s.jsonl"
            % [
                OS.get_environment("HOME"),
                "plan" if _guided else "free",
                Time.get_datetime_string_from_system().replace(":", "").replace("T", "-")
            ]
        )
    _build.call_deferred()


func _build() -> void:
    _service = root.get_node("Vision").service
    _service.ResetPlayers()

    var screen := ColorRect.new()
    screen.color = BACKGROUND
    screen.set_anchors_preset(Control.PRESET_FULL_RECT)
    root.add_child(screen)

    var camera: Control = CameraView.new()
    camera.service = _service
    camera.position = Vector2(20, 90)
    camera.size = Vector2(960, 720)
    screen.add_child(camera)

    _command = _label(camera, Vector2(0, 16), Vector2(960, 80), 64, GOLD)
    _command.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _command.add_theme_constant_override("outline_size", 12)
    _command.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))

    _meters = Control.new()
    _meters.position = Vector2(1000, 90)
    _meters.size = Vector2(440, 300)
    _meters.draw.connect(_draw_meters)
    screen.add_child(_meters)

    _preview = SkiPreview.new()
    _preview.service = _service
    _preview.position = Vector2(1000, 410)
    _preview.size = Vector2(440, 400)
    screen.add_child(_preview)

    _graphs = StanceGraphs.new()
    _graphs.service = _service
    _graphs.position = Vector2(1460, 90)
    _graphs.size = Vector2(440, 970)
    screen.add_child(_graphs)

    _title = _label(screen, Vector2(20, 16), Vector2(1420, 60), 40, GOLD)
    _text = _label(screen, Vector2(20, 830), Vector2(1420, 160), 26, PAPER)
    _text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _status = _label(screen, Vector2(20, 1010), Vector2(1420, 60), 18, GREY)
    _status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

    _beep = AudioStreamPlayer.new()
    _beep.stream = _make_beep()
    root.add_child(_beep)

    _title.text = "Get ready"
    _text.text = (
        "Put the camera at the height of your hips, 2 to 2.5 m away, so that it sees you "
        + "from your head to your knees, with room above your head. Stand with your feet "
        + "wide, as wide as feels good. "
        + ("The plan starts when you stand ready." if _guided else "")
    )


func _label(parent: Node, at: Vector2, a_size: Vector2, font_size: int, color: Color) -> Label:
    var label := Label.new()
    label.position = at
    label.size = a_size
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", color)
    parent.add_child(label)
    return label


## A short beep, so that the player hears the call even when they look away.
func _make_beep() -> AudioStreamWAV:
    var rate := 22050
    var samples := PackedByteArray()
    var count := int(rate * 0.12)
    samples.resize(count * 2)
    for i in range(count):
        var fade := 1.0 - float(i) / count
        samples.encode_s16(i * 2, int(sin(TAU * 880.0 * i / rate) * 12000.0 * fade))
    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = rate
    stream.data = samples
    return stream


func _process(delta: float) -> bool:
    _time += delta
    if _pressed(KEY_ESCAPE):
        _finish()
        if _service != null:
            _service.Shutdown()
        return true
    if _service == null:
        return false

    var status: String = _service.GetStanceStatus(0) if _service.HasPlayer(0) else "Absent"
    _command.text = COMMANDS.get(status, status)
    _command.add_theme_color_override("font_color", GREEN if status == "Ready" else GOLD)
    _update_status()
    _observe_jumps(delta)
    _meters.queue_redraw()

    if _done:
        return false

    if not _recording:
        if not _service.IsRunning():
            return false
        _start_recording()
    if not _moving:
        if status == "Ready":
            _start_moves()
        return false

    if _pressed(KEY_SPACE):
        _marks += 1
        _mark("space")
    if _guided:
        _follow_plan()
    else:
        var elapsed := int(_time - _started_at)
        _title.text = "Free   %d:%02d   (%d marks)" % [elapsed / 60, elapsed % 60, _marks]
    return false


## Whether the [param key] went down since the last frame.
func _pressed(key: Key) -> bool:
    var down := Input.is_key_pressed(key)
    var was: bool = _keys_down.get(key, false)
    _keys_down[key] = down
    return down and not was


func _mark(name: String) -> void:
    if _recording:
        _service.MarkRecording(name)
    _graphs.mark(name)
    _beep.play()


## Record from the moment the camera runs, so that we also see what kept the
## player from READY.
func _start_recording() -> void:
    if _record:
        if not _service.StartRecording(_path, _frames, _note):
            _title.text = "Could not record into %s" % _path
            _done = true
            return
        print("Recording into %s" % _path)
        _service.SetRecordingLabel("setup")
    _recording = true


func _start_moves() -> void:
    _moving = true
    _started_at = _time
    _mark("ready")
    if _guided:
        _step = -1
        _step_until = _time
    else:
        _service.SetRecordingLabel("free")
        _text.text = ("Move as you like: lunge, tuck, jump. Space marks a moment, Escape quits.")
        _beep.play()


func _follow_plan() -> void:
    if _time >= _step_until:
        _step += 1
        if _step >= plan.size():
            _finish()
            return
        var step := plan[_step]
        _step_until = _time + step.seconds
        _service.SetRecordingLabel(step.label)
        _mark("step:%s" % step.label)
        _text.text = step.call
    var left := _step_until - _time
    _title.text = "Step %d of %d   %.0f s" % [_step + 1, plan.size(), ceilf(left)]


func _finish() -> void:
    if _done:
        return
    _done = true
    var lines: int = _service.StopRecording() if _recording and _record else 0
    _recording = false
    _title.text = "Thank you, all done!"
    if _record and lines > 0:
        _text.text = (
            "Recorded %d lines into:\n%s\n\nStudy it with:\n" % [lines, _path]
            + "venv/bin/python dev/stance/analyze.py %s" % _path
        )
        print("Recorded %d lines into %s" % [lines, _path])
    else:
        _text.text = "Nothing was recorded. Press Escape to quit."


func _observe_jumps(delta: float) -> void:
    _jump_glow = maxf(0.0, _jump_glow - delta)
    var jumps: int = _service.GetJumps(0)
    if jumps > _jumps_seen:
        _jump_glow = JUMP_GLOW
    _jumps_seen = jumps


func _update_status() -> void:
    var status: String = _service.GetStatus()
    var text := "%s %s" % [status, _service.GetStatusMessage()]
    if status == "Running":
        text = (
            "pose %.0f ms, %.0f poses a second, %d player(s)"
            % [_service.GetInferenceMs(), _service.GetPoseRate(), _service.GetPlayerCount()]
        )
    if _recording and _record:
        text += "   recording into %s" % _path
    _status.text = text


## Draw the steer and the tuck of player 0 as bars, the jump lamp, and the numbers.
func _draw_meters() -> void:
    var font := ThemeDB.fallback_font
    var width := _meters.size.x
    _meters.draw_rect(Rect2(Vector2.ZERO, _meters.size), Color(1, 1, 1, 0.05))
    var steer: float = _service.GetSteer(0)
    var tuck: float = _service.GetTuck(0)

    # The steer: -1 (left) .. +1 (right), from the middle.
    var bar := Rect2(20, 50, width - 40, 40)
    _meters.draw_rect(bar, Color(1, 1, 1, 0.1))
    var middle := bar.position.x + bar.size.x / 2.0
    var reach := steer * bar.size.x / 2.0
    _meters.draw_rect(
        Rect2(minf(middle, middle + reach), bar.position.y, absf(reach), bar.size.y), GOLD
    )
    _meters.draw_line(Vector2(middle, bar.position.y - 6), Vector2(middle, bar.end.y + 6), PAPER, 2)
    _text_at(font, Vector2(20, 40), "steer %+.2f" % steer)

    # The tuck: 0 .. 1.
    var tuck_bar := Rect2(20, 140, width - 40, 40)
    _meters.draw_rect(tuck_bar, Color(1, 1, 1, 0.1))
    var tuck_color := GREEN if _service.IsTucking(0) else Color(GREEN, 0.5)
    _meters.draw_rect(
        Rect2(tuck_bar.position, Vector2(tuck_bar.size.x * tuck, tuck_bar.size.y)), tuck_color
    )
    _text_at(font, Vector2(20, 130), "tuck %.2f" % tuck)

    # The jump lamp.
    var lamp := Vector2(width - 60, 240)
    var glow := _jump_glow / JUMP_GLOW
    _meters.draw_circle(lamp, 32, Color(RED, 0.2 + 0.8 * glow))
    _text_at(font, Vector2(20, 230), "jumps %d" % _service.GetJumps(0))
    _text_at(
        font, Vector2(20, 270), "hands up %s" % ("yes" if _service.GetHandsUp(0) else "no"), 18
    )


func _text_at(font: Font, at: Vector2, text: String, font_size: int = 24) -> void:
    _meters.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, PAPER)
