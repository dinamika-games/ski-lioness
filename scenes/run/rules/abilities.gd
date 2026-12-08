class_name Abilities
extends RefCounted

## The abilities of a skier: speed, turns and jumps, each from 1 to
## [constant MAX_STEP], one step per training (DESIGN.md, section 9), and what
## each step does (tune). Every step only helps.

const KINDS: Array[String] = ["speed", "turns", "jumps"]
const MAX_STEP := 10

## From this step on, the ability shows in the looks of the skier.
const LOOKS_FROM := 4

var speed := 1
var turns := 1
var jumps := 1


func step_of(kind: String) -> int:
    match kind:
        "speed":
            return speed
        "turns":
            return turns
        "jumps":
            return jumps
    return 0


## Train one step of the ability [param kind] (never above [constant MAX_STEP]).
func train(kind: String) -> void:
    match kind:
        "speed":
            speed = mini(speed + 1, MAX_STEP)
        "turns":
            turns = mini(turns + 1, MAX_STEP)
        "jumps":
            jumps = mini(jumps + 1, MAX_STEP)


## The top speed and the tuck speed: +4 % a step.
func speed_factor() -> float:
    return 1.0 + 0.04 * (speed - 1)


## How quickly the tuck speeds up: +6 % a step.
func tuck_rate_factor() -> float:
    return 1.0 + 0.06 * (speed - 1)


## The glide when standing: +1 % a step.
func glide_factor() -> float:
    return 1.0 + 0.01 * (speed - 1)


## The turn rate: +5 % a step.
func turn_rate_factor() -> float:
    return 1.0 + 0.05 * (turns - 1)


## The speed a turn bleeds: -8 % a step, down to a third.
func turn_bleed_factor() -> float:
    return maxf(1.0 / 3.0, 1.0 - 0.08 * (turns - 1))


## The dead zone of the steer on top of the one of the meter, in steer units.
func dead_zone() -> float:
    return maxf(0.0, 0.04 - 0.005 * (turns - 1))


## The length and the height of a jump: +8 % a step.
func jump_factor() -> float:
    return 1.0 + 0.08 * (jumps - 1)


## The jump window widens by 0.05 s a step.
func jump_window_extra() -> float:
    return 0.05 * (jumps - 1)


## The share of the speed which a bad landing costs: from 40 % down to 10 %.
func bad_landing_loss() -> float:
    return maxf(0.1, 0.4 - 0.04 * (jumps - 1))


func duplicate_abilities() -> Abilities:
    var copy := Abilities.new()
    copy.speed = speed
    copy.turns = turns
    copy.jumps = jumps
    return copy
