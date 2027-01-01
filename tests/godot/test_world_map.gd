extends SceneTree

## Check the coastlines of the world map: every ring of the land can be
## triangulated, since the map draws only the rings which can (a ring which
## crosses itself after the simplification went missing, as the Americas did),
## and every continent is there.
##
## Prints "RESULT: OK" when all is well.

const MAP_FILE := "res://scenes/world_map/world_map.json"

var _failures: Array[String] = []


func _initialize() -> void:
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MAP_FILE))
    _expect(parsed is Dictionary, "the world map does not parse")
    if parsed is Dictionary:
        var data: Dictionary = parsed
        var rings: Array = data.get("land", [])
        _expect(rings.size() > 50, "too few rings of land: %d" % rings.size())
        var widest := 0.0
        var americas := false
        for k in rings.size():
            var ring: Array = rings[k]
            var points := PackedVector2Array()
            var west := INF
            var east := -INF
            for i in range(0, ring.size() - 1, 2):
                var longitude := float(ring[i])
                points.append(Vector2(longitude, -float(ring[i + 1])))
                west = minf(west, longitude)
                east = maxf(east, longitude)
            _expect(
                not Geometry2D.triangulate_polygon(points).is_empty(),
                "the ring %d (longitudes %.0f to %.0f) cannot be triangulated" % [k, west, east]
            )
            widest = maxf(widest, east - west)
            if west < -120.0 and east > -60.0 and points.size() > 100:
                americas = true
        _expect(americas, "the Americas are missing")
        _expect(widest > 150.0, "Eurasia is missing")
    if _failures.is_empty():
        print("RESULT: OK")
    else:
        for failure in _failures:
            print("FAIL: " + failure)
        print("RESULT: FAILED (%d)" % _failures.size())
    quit(0 if _failures.is_empty() else 1)


func _expect(condition: bool, message: String) -> void:
    if not condition:
        _failures.append(message)
