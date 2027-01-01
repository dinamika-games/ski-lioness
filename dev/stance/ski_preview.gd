extends Control

## Ski down an endless slope between trees with the stance of player 0, to
## feel how the steer, the tuck and the jumps would play.
##
## A rough stand-in for the game (DESIGN.md, section 6), with the numbers of
## the design: the heading turns up to 60 degrees from the fall line, the tuck
## makes up to 80 % faster, and a jump lifts the skier for half a second. A
## tree hit flashes red; nothing else happens.
##
## For the stance experiment (dev/stance/record_stance.gd) only.

## The speed when standing, in pixels a second.
const BASE_SPEED := 220.0

## The speed grows by this share at the full tuck (DESIGN.md, section 6.2).
const TUCK_BONUS := 0.8

## The greatest heading from the fall line, in degrees.
const MAX_HEADING := 60.0

## How fast the heading follows the steer, per second.
const TURN_RATE := 4.0

## How long a jump keeps the skier in the air, in seconds.
const AIR_SECONDS := 0.5

const SNOW := Color("eef3f7")
const TREE := Color("2f6b4f")
const TRUNK := Color("6b4a2f")
const SKIER := Color("e0533d")
const HIT := Color(1, 0, 0, 0.35)


## A tree on the slope, in the coordinates of the slope (y grows downhill).
class Pine:
    extends RefCounted
    var at: Vector2
    var radius: float

    func _init(an_at: Vector2, a_radius: float) -> void:
        at = an_at
        radius = a_radius


var service: Node

var _rng := RandomNumberGenerator.new()
var _trees: Array[Pine] = []

## How far the skier went down the slope, in pixels.
var _travelled := 0.0
var _x := 0.0
var _heading := 0.0
var _speed := BASE_SPEED
var _air := 0.0
var _jumps_seen := 0
var _hit := 0.0
var _hits := 0


func _ready() -> void:
    _rng.seed = 7
    clip_contents = true


## How many trees the skier hit so far.
func hits() -> int:
    return _hits


func _process(delta: float) -> void:
    if service == null or size.x <= 0.0:
        return
    var steer := 0.0
    var tuck := 0.0
    if service.HasPlayer(0) and service.GetStanceStatus(0) == "Ready":
        steer = service.GetSteer(0)
        tuck = service.GetTuck(0)
        var jumps: int = service.GetJumps(0)
        if jumps > _jumps_seen:
            _air = AIR_SECONDS
        _jumps_seen = jumps
    else:
        _jumps_seen = service.GetJumps(0)

    var target := deg_to_rad(MAX_HEADING) * steer
    _heading += (target - _heading) * (1.0 - exp(-delta * TURN_RATE * (1.0 - 0.33 * tuck)))
    var target_speed := BASE_SPEED * (1.0 + TUCK_BONUS * tuck) * (1.0 - 0.2 * absf(steer))
    _speed += (target_speed - _speed) * (1.0 - exp(-delta * 1.0))
    _travelled += cos(_heading) * _speed * delta
    _x = clampf(_x + sin(_heading) * _speed * delta, -size.x / 2.0 + 20, size.x / 2.0 - 20)
    _air = maxf(0.0, _air - delta)
    _hit = maxf(0.0, _hit - delta)

    _grow_forest()
    if _air <= 0.0 and _hit <= 0.0:
        var skier := Vector2(_x, _travelled)
        for tree in _trees:
            if skier.distance_to(tree.at) < tree.radius * 0.5 + 6.0:
                _hit = 0.6
                _hits += 1
                break
    queue_redraw()


## Keep the trees from just above the skier to a screen ahead of the slope.
func _grow_forest() -> void:
    var ahead := _travelled + size.y
    var last: float = _travelled if _trees.is_empty() else _trees[-1].at.y
    while last < ahead:
        last += _rng.randf_range(40.0, 90.0)
        var x := _rng.randf_range(-size.x / 2.0, size.x / 2.0)
        _trees.append(Pine.new(Vector2(x, last + size.y * 0.3), _rng.randf_range(14.0, 26.0)))
    while not _trees.is_empty() and _trees[0].at.y < _travelled - size.y * 0.5:
        _trees.pop_front()


func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO, size), SNOW)

    # NOTE (mristin):
    # The skier stays in the upper third (DESIGN.md, section 6.1); the slope
    # scrolls up beneath her.
    var origin := Vector2(size.x / 2.0, size.y / 3.0)
    var to_screen := func(at: Vector2) -> Vector2: return origin + Vector2(at.x, at.y - _travelled)
    for tree in _trees:
        var at: Vector2 = to_screen.call(tree.at)
        if at.y < -40 or at.y > size.y + 40:
            continue
        draw_circle(at + Vector2(4, 6), tree.radius, Color(0, 0, 0, 0.12))
        draw_rect(Rect2(at + Vector2(-3, 0), Vector2(6, 10)), TRUNK)
        draw_circle(at - Vector2(0, tree.radius * 0.4), tree.radius, TREE)

    var skier: Vector2 = to_screen.call(Vector2(_x, _travelled))
    var lift := sin(PI * (1.0 - _air / AIR_SECONDS)) * 18.0 if _air > 0.0 else 0.0
    draw_circle(skier + Vector2(4, 4), 9.0, Color(0, 0, 0, 0.2))
    var body := skier - Vector2(0, lift)
    var forward := Vector2(sin(_heading), cos(_heading))
    var side := Vector2(forward.y, -forward.x)
    draw_colored_polygon(
        PackedVector2Array(
            [body + forward * 16, body - forward * 10 + side * 8, body - forward * 10 - side * 8]
        ),
        SKIER
    )
    if _hit > 0.0:
        draw_rect(Rect2(Vector2.ZERO, size), HIT)

    var font := get_theme_default_font()
    draw_string(
        font,
        Vector2(10, size.y - 12),
        "speed %.0f   trees hit %d" % [_speed, _hits],
        HORIZONTAL_ALIGNMENT_LEFT,
        -1,
        16,
        Color(0.2, 0.2, 0.25)
    )
