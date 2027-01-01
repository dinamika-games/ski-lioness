class_name TreeLooks
extends RefCounted

## How the painted trees and rocks stand on the snow (`data/trees.json`,
## measured by `dev/trees/measure_trees.py`): how tall a tree is drawn, how
## wide a rock, and for every picture the middle and the half width of its
## lowest metre and a half, where the skis and the boots meet it. The rules
## hit the skier against that part (2026-12-08: the hit was 0.45 m to each
## side of the trunk for every tree, and she skied through the wide low
## branches of the spruces, the firs and the junipers); the view draws that
## part centred on the spot of the tree.

const PATH := "res://data/trees.json"

## A tree hits within this share of its painted foot: the tips of the
## branches are soft (tune). A rock hits as wide as it is painted.
const HIT_SHARE := 0.8

## The hit half width of a tree without a picture, in metres.
const TRUNK_RADIUS := 0.45

## A tree is drawn this tall without a height of its kind, in metres.
const DEFAULT_HEIGHT := 6.0

static var _data := {}


static func _loaded() -> Dictionary:
    if _data.is_empty():
        var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
        assert(parsed is Dictionary, "%s is no JSON object" % PATH)
        _data = parsed
    return _data


## How tall a tree of the [param kind] is drawn, at the usual size, in metres.
static func height(kind: String) -> float:
    return float((_loaded()["heights"] as Dictionary).get(kind, DEFAULT_HEIGHT))


## How wide a rock is drawn, at the usual size, in metres.
static func rock_width() -> float:
    return float(_loaded()["rock_width"])


## How many pictures there are of the [param kind] (a tree or "rock").
static func count(kind: String) -> int:
    return (_loaded()["footprints"] as Dictionary).get(kind, []).size()


## The middle of the foot of the picture [param variant] of the [param kind],
## across, from the middle of the picture, at the usual size, in metres (as
## drawn: every second round of the pictures is mirrored); 0 without one.
static func foot_middle(kind: String, variant: int) -> float:
    var feet: Array = (_loaded()["footprints"] as Dictionary).get(kind, [])
    if feet.is_empty():
        return 0.0
    var middle := float(feet[variant % feet.size()][0])
    if (variant / feet.size()) % 2 == 1:
        middle = -middle
    return middle


## The half width of the foot of the picture [param variant] of the
## [param kind], at the usual size, in metres; [param otherwise] without one.
static func foot_half_width(kind: String, variant: int, otherwise: float) -> float:
    var feet: Array = (_loaded()["footprints"] as Dictionary).get(kind, [])
    if feet.is_empty():
        return otherwise
    return float(feet[variant % feet.size()][1])
