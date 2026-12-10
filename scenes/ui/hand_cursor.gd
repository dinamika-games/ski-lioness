class_name HandCursor
extends Control

## The cursors of the screens, moved by the players' hands (as the hand
## detector finds them, see VisionService.GetHands), or by the mouse when no
## hand is found. Every hand has its own cursor (a small ski
## glove), so that a child sees at once which is hers, and two players can
## point together. The [DwellButton]s ask where the cursors are with [method
## points]: a hand clicks by holding its cursor still over a button.
##
## The cursor of a hand is calm and sticky, since the hands of children are
## hard to hold still: on a button, it is drawn towards the middle and leaves
## only when the hand moves clearly beyond the edge, and it glides instead of
## jumping. Behind the screen, the players see themselves dimly, mirrored, so
## that the hand in the picture lies right under the cursor.

## The cursor: a painted mitten, open, and pressing a card (cut by
## dev/pickups/make_pickups.py).
const MITTEN: Texture2D = preload("res://scenes/ui/hand_mitten.png")
const MITTEN_PRESS: Texture2D = preload("res://scenes/ui/hand_mitten_press.png")

## The mitten is this wide on the screen, in pixels.
const MITTEN_WIDTH := 64.0

## The part of the mirrored camera picture, normalized, which maps onto the
## whole screen, so that the players reach every corner without stretching.
## Its bottom follows the shoulders (see [method _follow_shoulders]).
const _REACH := Rect2(0.15, 0.1, 0.7, 0.6)

## The bottom of the screen lies this far below the shoulders.
const _BELOW_SHOULDERS := 0.04

## How fast the reach follows the shoulders.
const _REACH_FOLLOW := 2.0

## A cursor on a button leaves it only when the hand is this far beyond its edge.
const STICKY_MARGIN := 40.0

## On a button, the cursor moves only this share of the way of the hand from
## the middle of the button.
const STICKY_SHARE := 0.35

## The time constant of the cursor gliding between the detections (the hand
## detector finds the hands about 15 times a second, the screen shows 60).
const _GLIDE_SECONDS := 0.06

## How bright the mirror of the players is behind the screen.
const MIRROR_ALPHA := 0.55

## A hand is followed this long after the detector lost it, in seconds: in a
## dim room, the detector misses a hand now and then, and the glove
## should stay meanwhile.
const _GRACE_SECONDS := 0.8

## A hand moving further than this in one frame, normalized, is another hand.
const _SAME_HAND := 0.25

const _LEFT_SHOULDER := 5
const _RIGHT_SHOULDER := 6

## Where all the cursors are, in the pixels of the screen.
static var cursors: Array[Vector2] = []

## Whether hands move the cursors now (else the mouse).
static var by_hand := false

## The part of the camera picture which maps onto the screen now.
static var reach := _REACH

## Whether to show the mirror of the players behind the screen.
var mirror := true

var _service: Node = null
var _hands: Array[Hand] = []

## The seconds of the game since the cursor appeared: the hands are followed
## and smoothed in the time of the game, as the cards count it (see
## DwellButton), also when the game runs faster (e.g., in the tests).
var _clock := 0.0

## The time of the last detection of the hands which we followed, on the
## clock of the vision service: each detection is filtered once.
var _detected_at := -1.0

## Whether the cursor showed on the last frame.
var _shown := false


## Where the hands point.
static func points() -> Array[Vector2]:
    return cursors if by_hand else ([] as Array[Vector2])


func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    set_anchors_preset(Control.PRESET_FULL_RECT)
    z_index = 100
    _service = Game.vision()


func _process(delta: float) -> void:
    _clock += delta
    if not is_visible_in_tree():
        # NOTE (mristin):
        # The cursors are shared: a hidden cursor clears them once, when it
        # hides, and leaves them to the cursors which show (e.g., of How to
        # play over the hidden screen of the start).
        if _shown:
            _shown = false
            cursors.clear()
            by_hand = false
        return
    _shown = true
    _follow_hands()
    var screen := get_viewport_rect().size
    cursors.clear()
    for hand in _hands:
        if not hand.sure():
            continue
        var target := hand.smoothed.clamp(Vector2.ZERO, screen)
        hand.cursor = target if hand.fresh else _glide(hand, target, delta)
        hand.fresh = false
        cursors.append(hand.cursor)
    by_hand = not cursors.is_empty()
    queue_redraw()


## The cursor glides towards its hand, and sticks to the button under it.
func _glide(hand: Hand, target: Vector2, delta: float) -> Vector2:
    var glide := 1.0 - exp(-delta / _GLIDE_SECONDS)
    var button: DwellButton = null
    if (
        is_instance_valid(hand.stuck)
        and hand.stuck.is_visible_in_tree()
        and hand.stuck.get_global_rect().grow(STICKY_MARGIN).has_point(target)
    ):
        button = hand.stuck
    if button == null:
        button = _button_at(target)
    hand.stuck = button
    if button == null:
        return hand.cursor.lerp(target, glide)
    var middle := button.get_global_rect().get_center()
    var wanted := middle + (target - middle) * STICKY_SHARE
    if not button.get_global_rect().has_point(wanted):
        wanted = middle
    return hand.cursor.lerp(wanted, glide)


## The smallest visible button under the point, or null.
func _button_at(point: Vector2) -> DwellButton:
    var best: DwellButton = null
    for node in get_tree().root.find_children("*", "DwellButton", true, false):
        var button := node as DwellButton
        if not button.is_visible_in_tree() or not button.get_global_rect().has_point(point):
            continue
        if best == null or button.size.x * button.size.y < best.size.x * best.size.y:
            best = button
    return best


## Let the bottom of the reach follow the shoulders, so that the hand reaches
## the bottom of the screen while it is still raised.
func _follow_shoulders() -> void:
    var points: PackedVector2Array = _service.call("GetKeypoints", 0)
    var scores: PackedFloat32Array = _service.call("GetKeypointScores", 0)
    if points.size() <= _RIGHT_SHOULDER or scores.size() <= _RIGHT_SHOULDER:
        return
    var shoulders := 0.0
    var count := 0
    for i: int in [_LEFT_SHOULDER, _RIGHT_SHOULDER]:
        if scores[i] >= 0.5:
            shoulders += points[i].y
            count += 1
    if count == 0:
        return
    var bottom := clampf(shoulders / count + _BELOW_SHOULDERS, _REACH.position.y + 0.25, 0.95)
    var step := minf(1.0, get_process_delta_time() * _REACH_FOLLOW)
    reach.size.y = lerpf(reach.size.y, bottom - _REACH.position.y, step)


## Follow the hands: each found hand continues the nearest hand
## followed before, if close; the others start new cursors.
func _follow_hands() -> void:
    if _service == null or not bool(_service.call("IsRunning")):
        _hands.clear()
        return
    _follow_shoulders()
    var now := _clock
    var found: Array[Vector2] = []
    var hands: PackedVector2Array = _service.call("GetHands")
    var detected_at := float(_service.call("GetHandsTime"))
    var fresh_detection := detected_at != _detected_at
    _detected_at = detected_at
    if not fresh_detection:
        _forget_lost(now)
        return
    var screen := get_viewport_rect().size
    # NOTE (mristin):
    # Every hand the detector finds moves a cursor, wherever it is; a hand
    # below the reach moves the cursor along the bottom of the screen.
    for hand in hands:
        found.append(hand)
    var pairs: Array[NearPair] = []
    for h in _hands.size():
        for f in found.size():
            var distance := _hands[h].raw.distance_to(found[f])
            if distance <= _SAME_HAND:
                pairs.append(NearPair.new(distance, h, f))
    var taken_found := {}
    for pair in NearPair.nearest_first(pairs):
        taken_found[pair.other] = true
        _hands[pair.one].see(
            found[pair.other], _on_screen(found[pair.other], screen), now, detected_at
        )
    for f in found.size():
        if not taken_found.has(f):
            var born := Hand.new()
            born.see(found[f], _on_screen(found[f], screen), now, detected_at)
            _hands.append(born)
    _forget_lost(now)


## Where a hand at the normalized [param point] of the mirrored picture
## points on the screen, in pixels.
func _on_screen(point: Vector2, screen: Vector2) -> Vector2:
    return (point - reach.position) / reach.size * screen


## Forget the hands which the detector has not found for a while.
func _forget_lost(now: float) -> void:
    var kept: Array[Hand] = []
    for hand in _hands:
        if now - hand.seen_at <= _GRACE_SECONDS:
            kept.append(hand)
    _hands = kept


## Draw the mirror of the players (dim, behind the buttons) on the [param canvas],
## stretched so that the part of the picture which the hands reach covers it.
func draw_mirror(canvas: CanvasItem, area: Vector2) -> void:
    if not mirror or _service == null or not bool(_service.call("IsRunning")):
        return
    var texture: Texture2D = _service.call("GetCameraTexture")
    if texture == null:
        return
    var whole := area / reach.size
    var origin := -reach.position * whole
    # NOTE (mristin):
    # The hands are in the mirrored picture, so the texture is flipped.
    canvas.draw_set_transform(Vector2(area.x, 0), 0, Vector2(-1, 1))
    var flipped := Rect2(Vector2(area.x - origin.x - whole.x, origin.y), whole)
    canvas.draw_texture_rect(texture, flipped, false, Color(1, 1, 1, MIRROR_ALPHA))
    canvas.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


func _exit_tree() -> void:
    cursors.clear()
    by_hand = false


## A cursor: the painted red mitten with a snowflake, its palm on the point;
## its fingers close a little while it holds still on a card. (The dwell shows
## on the card itself, as frost and snow: see DwellButton.)
func _draw() -> void:
    for point in cursors:
        var picture := MITTEN_PRESS if pressing(point) else MITTEN
        var tall := MITTEN_WIDTH * picture.get_height() / picture.get_width()
        var rect := Rect2(
            point - Vector2(MITTEN_WIDTH * 0.5, tall * 0.45), Vector2(MITTEN_WIDTH, tall)
        )
        draw_texture_rect(
            picture, Rect2(rect.position + Vector2(4, 6), rect.size), false, Color(0, 0, 0, 0.3)
        )
        draw_texture_rect(picture, rect, false)


## Whether a hand at [param point] holds still on a card, pressing it.
func pressing(point: Vector2) -> bool:
    for node in get_tree().get_nodes_in_group(DwellButton.GROUP):
        var button := node as DwellButton
        if button.progress > 0.0 and button.get_global_rect().has_point(point):
            return true
    return false


## A hand which we follow, and its cursor.
class Hand:
    extends RefCounted
    ## A hand counts after this many detections.
    const SURE_AFTER := 2
    ## Where the detector saw it last, normalized.
    var raw := Vector2.ZERO
    ## Where it points, smoothed, in the pixels of the screen.
    var smoothed := Vector2.ZERO
    var seen_at := 0.0
    ## Where its cursor is, in the pixels of the screen.
    var cursor := Vector2.ZERO
    ## Whether the cursor just appeared (it jumps to the hand, not glides).
    var fresh := true
    var stuck: DwellButton = null
    ## How many detections found it: a glimpse in one detection gets no glove.
    var seen := 0
    var _filter := OneEuro.new()

    ## The detector found the hand at [param point] (normalized), pointing at
    ## [param on_screen] (pixels), at the time [param now].
    ## [param detected_at] is the time of the camera frame, by which the
    ## filter measures the speed.
    func see(point: Vector2, on_screen: Vector2, now: float, detected_at: float) -> void:
        raw = point
        seen_at = now
        seen += 1
        smoothed = _filter.filter(on_screen, detected_at)

    ## Whether the hand was seen often enough to be a hand, not a glimpse.
    func sure() -> bool:
        return seen >= SURE_AFTER


## Smooth a point on the screen with little lag (Casiez, Roussel and Vogel,
## "1€ Filter", CHI 2012): a hand held still keeps its cursor still, a hand
## moving fast moves it at once. The speed of the point (both axes together)
## sets the cutoff, in pixels per second; tune [member min_cutoff] for less
## jitter at rest and [member beta] for less lag in motion.
class OneEuro:
    extends RefCounted
    ## The cutoff at rest, in Hz: lower is calmer.
    var min_cutoff := 0.6
    ## How much the cutoff grows with the speed, in Hz per pixel per second.
    var beta := 0.004
    ## The cutoff of the speed, in Hz.
    var derivative_cutoff := 1.0
    var _value := Vector2.ZERO
    var _velocity := Vector2.ZERO
    var _last := -1.0

    func filter(point: Vector2, time: float) -> Vector2:
        if _last < 0.0:
            _value = point
            _last = time
            return point
        var dt := time - _last
        if dt <= 0.000001:
            return _value
        _last = time
        var velocity := (point - _value) / dt
        _velocity += _alpha(derivative_cutoff, dt) * (velocity - _velocity)
        var cutoff := min_cutoff + beta * _velocity.length()
        _value += _alpha(cutoff, dt) * (point - _value)
        return _value

    static func _alpha(cutoff: float, dt: float) -> float:
        var tau := 1.0 / (TAU * cutoff)
        return 1.0 / (1.0 + tau / dt)


## Something [member one] near to something [member other] (e.g., a hand
## followed before and a hand found now), by their indices, and how far apart
## they are. Match them, nearest first, with [method nearest_first].
class NearPair:
    extends RefCounted
    var distance: float
    var one: int
    var other: int

    func _init(apart: float, one_index: int, other_index: int) -> void:
        distance = apart
        one = one_index
        other = other_index

    ## Pick of the [param pairs] the nearest first, so that each one and each
    ## other is in one pair at most.
    static func nearest_first(pairs: Array[NearPair]) -> Array[NearPair]:
        pairs.sort_custom(func(a: NearPair, b: NearPair) -> bool: return a.distance < b.distance)
        var picked: Array[NearPair] = []
        var taken_ones := {}
        var taken_others := {}
        for pair in pairs:
            if taken_ones.has(pair.one) or taken_others.has(pair.other):
                continue
            taken_ones[pair.one] = true
            taken_others[pair.other] = true
            picked.append(pair)
        return picked
