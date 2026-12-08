class_name RunThing
extends RefCounted

## A thing on the run, in the coordinates of the run: [member z] down the run
## and [member x] across it, in metres (0 in the middle of the run, positive
## to the skier's right).

enum Kind {
    TREE,
    ROCK,
    LOG,
    KICKER,
    STREAM,
    ITEM,
    BOOSTER,
    HEART,
    HIDDEN,
    ANIMAL,
    FLAGS,
    FINISH,
}

## The states of a crossing animal.
enum AnimalState { WAITING, LOOKING, WALKING, FROZEN, LEAPING, GONE }

## The boosters (DESIGN.md, section 6.6).
const BOOSTERS: Array[String] = ["wax", "edges", "springs", "mitten", "magnet"]

var kind := Kind.TREE
var z := 0.0
var x := 0.0

## The hit area: its half width across the run, in metres.
var radius := 0.5

## How high it stands: a skier higher in the air passes over it. For a
## thing of the story: how high it floats (a skier must jump to reach it
## high up).
var height := 1.0

## Whether a skier who runs into it tumbles.
var solid := false

## What it is: the kind of the tree, of the booster, of the thing of the
## story or of the animal, or the name of the hidden thing.
var what := ""

## For a tree: its size, as a factor of the usual one.
var size := 1.0

## For a tree, a rock or a log: which of the pictures of its kind
## it shows (for a tree or a rock, the hit follows the picture; see
## [TreeLooks]).
var variant := 0

## Whether a skier picked it up (a thing of the story, a booster, a heart,
## the hidden thing).
var taken := false

## Whether the run left it out to make the way easier (after many crashes).
var removed := false

## For an animal: where it walks from and to, across the run, and its state.
var from_x := 0.0
var to_x := 0.0
var animal_state := AnimalState.WAITING


func _init(new_kind := Kind.TREE, at_z := 0.0, at_x := 0.0) -> void:
    kind = new_kind
    z = at_z
    x = at_x


## Whether the skier jumps over it with a jump (a kicker or a log).
func jumpable() -> bool:
    return kind == Kind.KICKER or kind == Kind.LOG


## Whether the skier picks it up by skiing through it.
func pickable() -> bool:
    return kind == Kind.ITEM or kind == Kind.BOOSTER or kind == Kind.HEART or kind == Kind.HIDDEN
