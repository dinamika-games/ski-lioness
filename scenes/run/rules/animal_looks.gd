class_name AnimalLooks
extends RefCounted

## How the animals of the mountains look, until they are painted: the colour
## of the body, of the belly or the head, the length and the height of the body
## in metres, and whether they fly. The rules use the size for the hit area.

## The birds which ski along as buddies instead of flying.
const SKIING_BIRDS := ["pheasant"]

## The looks by the id of the animal: [body, detail, length, height, flies].
const _LOOKS := {
    "chamois": ["6b4a2e", "f2e8d0", 1.2, 0.8, false],
    "hare": ["e8e4dc", "8a7a64", 0.5, 0.4, false],
    "grouse": ["2a2a30", "c8302a", 0.5, 0.4, true],
    "ibex": ["8a7458", "4a3a28", 1.4, 0.9, false],
    "red_deer": ["8a4f2a", "e8d4b0", 1.8, 1.2, false],
    "roe_deer": ["9a6a40", "f4f0e8", 1.2, 0.8, false],
    "squirrel": ["a0522d", "f2e0c8", 0.4, 0.3, false],
    "horse": ["5a3a22", "2a1a10", 2.0, 1.4, false],
    "fox": ["d2691e", "f8f4ec", 0.9, 0.5, false],
    "raven": ["1a1a22", "3a3a4a", 0.6, 0.4, true],
    "goat": ["e0d8c8", "4a3a2a", 1.1, 0.8, false],
    "barbary_sheep": ["b08050", "e8d8c0", 1.4, 0.9, false],
    "donkey": ["8a8a8a", "f0f0f0", 1.5, 1.1, false],
    "pony": ["7a4a2a", "e8dcc8", 1.6, 1.1, false],
    "vulture": ["c87830", "3a2a20", 1.0, 0.7, true],
    "penguin": ["1a1a22", "f8f8f8", 0.5, 0.7, false],
    "snow_leopard": ["e8e4dc", "5a5a5a", 1.3, 0.6, false],
    "eagle": ["5a3a1a", "e8d8a0", 0.9, 0.6, true],
    "siberian_ibex": ["9a8060", "4a3a28", 1.4, 0.9, false],
    "pheasant": ["a0502a", "2a6a4a", 0.7, 0.4, true],
    "sika_deer": ["8a5a3a", "f4f0e8", 1.3, 0.9, false],
    "flying_squirrel": ["c8c0b0", "f8f8f0", 0.3, 0.2, true],
    "wombat": ["6a5a4a", "4a3a2a", 1.0, 0.5, false],
    "kangaroo": ["b07a4a", "e8d0b0", 1.3, 1.3, false],
    "rosella": ["c8202a", "2a5ac8", 0.4, 0.3, true],
    "kea": ["5a7a3a", "e8602a", 0.6, 0.4, true],
    "sheep": ["f0ece0", "2a2a2a", 1.2, 0.8, false],
    "condor": ["1a1a1a", "f8f8f8", 1.4, 0.8, true],
    "viscacha": ["b0a898", "6a5a4a", 0.6, 0.4, false],
    "guanaco": ["c08a50", "f0e4d0", 1.8, 1.3, false],
    "parakeet": ["3a9a4a", "c8302a", 0.4, 0.3, true],
    "huemul": ["7a6040", "e8dcc8", 1.5, 1.0, false],
    "moose": ["4a3020", "8a6a4a", 2.6, 1.9, false],
    "elk": ["9a6a3a", "4a3020", 2.2, 1.5, false],
    "bison": ["4a3020", "2a1a10", 2.8, 1.8, false],
    "mountain_goat": ["f4f4ee", "2a2a2a", 1.4, 1.0, false],
    "snowshoe_hare": ["f8f8f8", "2a2a2a", 0.5, 0.4, false],
    "marmot": ["9a7a50", "4a3a28", 0.6, 0.4, false],
    "st_bernard": ["a0522d", "f8f4ec", 1.0, 0.8, false],
    "blacknose_sheep": ["f0ece0", "1a1a1a", 1.1, 0.8, false],
}


static func has(id: String) -> bool:
    return _LOOKS.has(id)


static func body(id: String) -> Color:
    return Color(str(_look(id)[0]))


static func detail(id: String) -> Color:
    return Color(str(_look(id)[1]))


## The length of the body, in metres.
static func length(id: String) -> float:
    return float(_look(id)[2])


## The height of the body above the snow, in metres.
static func height(id: String) -> float:
    return float(_look(id)[3])


static func flies(id: String) -> bool:
    return bool(_look(id)[4])


## Whether the animal flies along as a buddy; the birds which would rather
## walk (the pheasant) ski like the others.
static func flies_along(id: String) -> bool:
    return flies(id) and id not in SKIING_BIRDS


static func _look(id: String) -> Array:
    var look: Array = _LOOKS.get(id, ["8a8a8a", "f0f0f0", 1.0, 0.7, false])
    return look
