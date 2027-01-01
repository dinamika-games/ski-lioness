extends Control

## Graph the signals of the stance over the last seconds, one row per signal,
## with the calls of the plan as red lines, so that you see at once what
## moves with a lunge, a tuck or a jump.
##
## For the stance experiment (dev/stance/record_stance.gd) only.

## How many seconds the graphs show.
const HISTORY_SECONDS := 10.0

const PAPER := Color("f1f0ea")
const GREY := Color("9aa0ad")
const RED := Color("ff5a4f")
const PLAYER_COLORS := [Color("f2c14e"), Color("5ec8f2")]


## A graph of a signal: its [member name], the [member least] range of the
## graph, so that noise does not look like a movement, and the [member label]
## telling what it shows.
class Graph:
    extends RefCounted
    var name: String
    var least: float
    var label: String

    func _init(a_name: String, a_least: float, a_label: String) -> void:
        name = a_name
        least = a_least
        label = a_label


## The signals of a player at the time [member at], in seconds.
class Sample:
    extends RefCounted
    var at: float
    var values: PackedFloat32Array

    func _init(an_at: float, some_values: PackedFloat32Array) -> void:
        at = an_at
        values = some_values


## A call of the plan (or a mark) at the time [member at], in seconds.
class Call:
    extends RefCounted
    var at: float
    var name: String

    func _init(an_at: float, a_name: String) -> void:
        at = an_at
        name = a_name


var service: Node

## The signals to graph.
var graphs: Array[Graph] = [
    Graph.new("offset", 1.0, "hips beside neutral, units (+ right)"),
    Graph.new("steer", 2.0, "steer"),
    Graph.new("drop", 0.6, "hips below standing, units"),
    Graph.new("tuck", 1.0, "tuck"),
    Graph.new("hip_rise", 0.5, "hips above lowest of 0.5 s, units"),
    Graph.new("shoulder_rise", 0.5, "shoulders above lowest, units"),
    Graph.new("unit", 20.0, "shoulder width, px"),
]

var _names: PackedStringArray = []

## [player] -> Array of [Sample].
var _history: Array = [[], []]
var _calls: Array[Call] = []
var _time := 0.0


## Mark the moment with a red line and its [param name].
func mark(name: String) -> void:
    _calls.append(Call.new(_time, name))


func _process(delta: float) -> void:
    _time += delta
    if service == null:
        return
    if _names.is_empty():
        _names = service.GetSignalNames()
    for player in range(2):
        var samples: Array = _history[player]
        if player < service.GetPlayerCount() and service.HasPlayer(player):
            samples.append(Sample.new(_time, service.GetSignals(player)))
        while not samples.is_empty() and _time - (samples[0] as Sample).at > HISTORY_SECONDS:
            samples.pop_front()
    while not _calls.is_empty() and _time - _calls[0].at > HISTORY_SECONDS:
        _calls.pop_front()
    queue_redraw()


func _draw() -> void:
    if _names.is_empty():
        return
    var row := size.y / graphs.size()
    for g in range(graphs.size()):
        _draw_graph(graphs[g], Rect2(Vector2(0, g * row + 2), Vector2(size.x, row - 4)))


func _draw_graph(graph: Graph, box: Rect2) -> void:
    var font := get_theme_default_font()
    var index := _names.find(graph.name)
    if index < 0:
        return
    draw_rect(box, Color(1, 1, 1, 0.05))

    # NOTE (mristin):
    # Each graph scales to the values of all the players, but never to less
    # than its least range, and always shows the zero.
    var low := 0.0
    var high := 0.0
    for samples: Array in _history:
        for sample: Sample in samples:
            var value := sample.values[index]
            if not is_nan(value):
                low = minf(low, value)
                high = maxf(high, value)
    if high - low < graph.least:
        var middle := (high + low) / 2.0
        low = middle - graph.least / 2.0
        high = middle + graph.least / 2.0

    var y_of := func(value: float) -> float:
        return box.end.y - (value - low) / (high - low) * box.size.y
    draw_line(
        Vector2(box.position.x, y_of.call(0.0)),
        Vector2(box.end.x, y_of.call(0.0)),
        Color(1, 1, 1, 0.15),
        1.0
    )
    for call in _calls:
        var x := (1.0 - (_time - call.at) / HISTORY_SECONDS) * size.x
        draw_line(Vector2(x, box.position.y), Vector2(x, box.end.y), Color(RED, 0.6), 2.0)

    var latest := ""
    for player in range(2):
        var samples: Array = _history[player]
        var color: Color = PLAYER_COLORS[player]
        var previous := Vector2.INF
        for sample: Sample in samples:
            var value := sample.values[index]
            if is_nan(value):
                previous = Vector2.INF
                continue
            var point := Vector2(
                (1.0 - (_time - sample.at) / HISTORY_SECONDS) * size.x, y_of.call(value)
            )
            if previous != Vector2.INF:
                draw_line(previous, point, color, 2.5)
            previous = point
        if not samples.is_empty():
            var value: float = (samples[-1] as Sample).values[index]
            latest += ("  %+.2f" % value) if not is_nan(value) else "  ?"

    draw_string(
        font,
        box.position + Vector2(6, 20),
        "%s%s" % [graph.label, latest],
        HORIZONTAL_ALIGNMENT_LEFT,
        -1,
        17,
        PAPER
    )
    draw_string(
        font,
        Vector2(box.end.x - 60, box.position.y + 16),
        "%.2f" % high,
        HORIZONTAL_ALIGNMENT_LEFT,
        -1,
        13,
        GREY
    )
    draw_string(
        font,
        Vector2(box.end.x - 60, box.end.y - 6),
        "%.2f" % low,
        HORIZONTAL_ALIGNMENT_LEFT,
        -1,
        13,
        GREY
    )
