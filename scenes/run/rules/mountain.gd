class_name Mountain
extends RefCounted

## A mountain of the world tour (DESIGN.md, section 7.1), read from its data
## file in data/mountains/.

const DIRECTORY := "res://data/mountains"

## The continents of the passport, in the order of the passport.
const CONTINENTS: Array[String] = [
    "europe", "asia", "africa", "oceania", "south_america", "north_america"
]

## The kinds of trees which the view knows how to draw.
const TREES: Array[String] = [
    "spruce", "larch", "pine", "fir", "cedar", "juniper", "birch", "snow_gum", "lenga", "none"
]

## The backdrops which the view knows how to draw.
const BACKDROPS: Array[String] = [
    "twin_peaks",
    "lake",
    "horn",
    "round_peak",
    "valley_town",
    "sea_ridge",
    "table",
    "indoor",
    "wall",
    "volcano",
    "jagged",
]

const ABILITIES: Array[String] = ["speed", "turns", "jumps"]

## The things of the stories, which the view knows how to draw.
const ITEMS: Array[String] = [
    "mitten",
    "bell",
    "flower",
    "cone",
    "fruit",
    "feather",
    "hat",
    "lantern",
    "fish",
    "star",
    "wood",
    "chocolate",
    "stone",
    "tie",
]

## The regions of the tour, in the order of the tour (DESIGN.md, 7.1); the
## world map shows them, and each region its mountains.
const REGIONS: Array[String] = [
    "switzerland",
    "balkans",
    "arabia_africa",
    "silk_road",
    "far_east",
    "down_under",
    "andes",
    "north_america",
]

static var _all: Array[Mountain] = []

var id := ""
var number := 0
var name := ""
var country := ""
var continent := ""
var region := ""
var latitude := 0.0
var longitude := 0.0
## How hard the mountain is, from 1 to 3.
var snowflakes := 1
## The ability which pays most here (see DESIGN.md, section 9).
var likes := ""
var trees := ""
var snow := ""
var backdrop := ""
var landmark := ""
var animals: Array[String] = []
var friend := ""
var lift := ""
var sky := Color("8fc4ec")
var hidden := ""
var souvenir := ""
var fact := ""

## The story of the mountain (DESIGN.md, 6.5): the thing the friend lost
## (see [constant ITEMS]), its name in the plural, its colour, the ask at the
## start, and the thanks at the end.
var item := "star"
var item_name := ""
var item_color := Color.WHITE
var story_intro := ""
var story_end := ""


## All the mountains, in the order of their numbers; read once.
static func all() -> Array[Mountain]:
    if _all.is_empty():
        _all = _read_all()
    return _all


## The mountains of the [param wanted_region].
static func of_region(wanted_region: String) -> Array[Mountain]:
    var found: Array[Mountain] = []
    for mountain in all():
        if mountain.region == wanted_region:
            found.append(mountain)
    return found


## The mountain with the [param wanted_id], or null.
static func by_id(wanted_id: String) -> Mountain:
    for mountain in all():
        if mountain.id == wanted_id:
            return mountain
    return null


static func _read_all() -> Array[Mountain]:
    var found: Array[Mountain] = []
    var names := DirAccess.get_files_at(DIRECTORY)
    names.sort()
    for file_name in names:
        if not file_name.ends_with(".json"):
            continue
        var path := DIRECTORY + "/" + file_name
        var mountain := Mountain.parse(FileAccess.get_file_as_string(path), path)
        if mountain != null:
            found.append(mountain)
    found.sort_custom(func(a: Mountain, b: Mountain) -> bool: return a.number < b.number)
    return found


## Parse and validate the data of one mountain; report the errors and
## return null if it is wrong.
static func parse(text: String, path: String) -> Mountain:
    var parsed: Variant = JSON.parse_string(text)
    if not parsed is Dictionary:
        push_error("%s: expected a JSON object" % path)
        return null
    var data: Dictionary = parsed
    var known := [
        "_comment",
        "id",
        "number",
        "name",
        "country",
        "continent",
        "region",
        "latitude",
        "longitude",
        "snowflakes",
        "likes",
        "trees",
        "snow",
        "backdrop",
        "landmark",
        "animals",
        "friend",
        "lift",
        "sky",
        "hidden",
        "souvenir",
        "fact",
        "fact_source",
        "story",
    ]
    for key: String in data.keys():
        if not key in known:
            push_error("%s: unknown field %s" % [path, key])
            return null
    var mountain := Mountain.new()
    mountain.id = str(data.get("id", ""))
    mountain.number = int(data.get("number", 0))
    mountain.name = str(data.get("name", ""))
    mountain.country = str(data.get("country", ""))
    mountain.continent = str(data.get("continent", ""))
    mountain.region = str(data.get("region", ""))
    mountain.latitude = float(data.get("latitude", 0.0))
    mountain.longitude = float(data.get("longitude", 0.0))
    mountain.snowflakes = clampi(int(data.get("snowflakes", 1)), 1, 3)
    mountain.likes = str(data.get("likes", "speed"))
    mountain.trees = str(data.get("trees", "spruce"))
    mountain.snow = str(data.get("snow", "soft"))
    mountain.backdrop = str(data.get("backdrop", "round_peak"))
    mountain.landmark = str(data.get("landmark", ""))
    var animal_list: Array = data.get("animals", [])
    for animal: Variant in animal_list:
        mountain.animals.append(str(animal))
    mountain.friend = str(data.get("friend", ""))
    mountain.lift = str(data.get("lift", "chairlift"))
    mountain.sky = Color(str(data.get("sky", "8fc4ec")))
    mountain.hidden = str(data.get("hidden", ""))
    mountain.souvenir = str(data.get("souvenir", ""))
    mountain.fact = str(data.get("fact", ""))
    var story: Dictionary = data.get("story", {})
    mountain.item = str(story.get("item", "star"))
    mountain.item_name = str(story.get("name", ""))
    mountain.item_color = Color(str(story.get("color", "ffffff")))
    mountain.story_intro = str(story.get("intro", ""))
    mountain.story_end = str(story.get("end", ""))
    var problems: Array[String] = []
    if mountain.id.is_empty() or mountain.name.is_empty():
        problems.append("the id and the name are required")
    if not mountain.continent in CONTINENTS:
        problems.append("unknown continent %s" % mountain.continent)
    if not mountain.region in REGIONS:
        problems.append("unknown region %s" % mountain.region)
    if not mountain.item in ITEMS:
        problems.append("unknown thing of the story %s" % mountain.item)
    if mountain.story_intro.is_empty() or mountain.item_name.is_empty():
        problems.append("the story needs its intro and the name of its things")
    if not mountain.trees in TREES:
        problems.append("unknown trees %s" % mountain.trees)
    if not mountain.backdrop in BACKDROPS:
        problems.append("unknown backdrop %s" % mountain.backdrop)
    if not mountain.likes in ABILITIES:
        problems.append("unknown ability %s" % mountain.likes)
    for animal in mountain.animals:
        if not AnimalLooks.has(animal):
            problems.append("unknown animal %s" % animal)
    if not problems.is_empty():
        push_error("%s: %s" % [path, "; ".join(problems)])
        return null
    return mountain
