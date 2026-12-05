class_name SkierControls
extends RefCounted

## What one player does: the steer, the tuck and the jumps, from the stance
## the camera reads (see VisionService), or from the keyboard, which always
## works too (DESIGN.md, 5.7): left and right (or A and D) steer, down (or S)
## tucks, up or space (or W) jumps. With two players, the first plays with the
## arrows and the second with A, S, D and W.

## The keys steer fully after this long.
const KEY_RAMP_SECONDS := 0.2

## The steer and the tuck of the camera follow the body with this time
## constant, so that the skier glides instead of twitching with every pose
## (the poses come in steps, about 20 a second, and jitter a little; tune).
const CAMERA_SMOOTH_SECONDS := 0.2

var player := 0
var players := 1

var steer := 0.0
var tuck := 0.0

## Whether the player jumped since the last [method read].
var jumped := false

## The stance status of the player as the camera reads it ("Absent", "Ready", ...).
var status := "Absent"

## Whether both hands are up (the pause; DESIGN.md, 5.5).
var hands_up := false

var _service: Node = null
var _jumps := -1
var _key_steer := 0.0
var _jump_key_was := false
var _camera_steer := 0.0
var _camera_tuck := 0.0


func _init(index: int, count: int, service: Node) -> void:
    player = index
    players = count
    _service = service


## Whether the camera sees the player.
func camera_sees() -> bool:
    return _service != null and bool(_service.call("HasPlayer", player))


func camera_running() -> bool:
    return _service != null and bool(_service.call("IsRunning"))


## Read the player for this frame.
func read(delta: float) -> void:
    jumped = false
    var left := false
    var right := false
    var down := false
    var up := false
    if player == 0:
        left = Input.is_physical_key_pressed(KEY_LEFT)
        right = Input.is_physical_key_pressed(KEY_RIGHT)
        down = Input.is_physical_key_pressed(KEY_DOWN)
        up = Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_SPACE)
    if player == 1 or players == 1:
        left = left or Input.is_physical_key_pressed(KEY_A)
        right = right or Input.is_physical_key_pressed(KEY_D)
        down = down or Input.is_physical_key_pressed(KEY_S)
        up = up or Input.is_physical_key_pressed(KEY_W)
    var wanted := (1.0 if right else 0.0) - (1.0 if left else 0.0)
    _key_steer = move_toward(_key_steer, wanted, delta / KEY_RAMP_SECONDS)
    if wanted == 0.0 and absf(_key_steer) < 0.05:
        _key_steer = 0.0
    if up and not _jump_key_was:
        jumped = true
    _jump_key_was = up

    steer = _key_steer
    tuck = 1.0 if down else 0.0
    status = "Ready" if not camera_running() else "Absent"
    hands_up = false
    if camera_running():
        status = str(_service.call("GetStanceStatus", player))
        hands_up = bool(_service.call("GetHandsUp", player))
        var jumps := int(_service.call("GetJumps", player))
        if _jumps >= 0 and jumps > _jumps:
            jumped = true
        _jumps = jumps
        var sees := camera_sees()
        var follow := 1.0 - exp(-delta / CAMERA_SMOOTH_SECONDS)
        var body_steer := float(_service.call("GetSteer", player)) if sees else 0.0
        var body_tuck := float(_service.call("GetTuck", player)) if sees else 0.0
        _camera_steer = lerpf(_camera_steer, body_steer, follow)
        _camera_tuck = lerpf(_camera_tuck, body_tuck, follow)
        if wanted == 0.0 and sees:
            steer = _camera_steer
        if not down and sees:
            tuck = _camera_tuck
