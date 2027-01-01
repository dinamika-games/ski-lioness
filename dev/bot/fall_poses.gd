extends Node

## Render every kind of fall of the skier at ten moments into one picture,
## a row a kind, to check the poses (for tuning)::
##
##     godot --path . res://dev/bot/fall_poses.tscn -- --out=/tmp/falls.png

const STEPS := 10
const CELL := 192


func _ready() -> void:
    var out := "user://falls.png"
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--out="):
            out = arg.trim_prefix("--out=")
    var model := SkierModel.new()
    add_child(model)
    var kinds: Array[SkierModel.Fall] = [
        SkierModel.Fall.ROLL, SkierModel.Fall.BELLY, SkierModel.Fall.BACK, SkierModel.Fall.SIDE
    ]
    var sheet := Image.create(CELL * STEPS, CELL * kinds.size(), false, Image.FORMAT_RGBA8)
    sheet.fill(Color(0.85, 0.9, 0.95))
    for row in kinds.size():
        for k in STEPS:
            var fall := (k + 0.5) / STEPS
            model.pose(0.0, 0.0, 0.0, 0.0, fall, 1.0, 0.0, 0.0, kinds[row], 0.3)
            await RenderingServer.frame_post_draw
            await RenderingServer.frame_post_draw
            var picture := model.get_texture().get_image()
            picture.convert(Image.FORMAT_RGBA8)
            picture.resize(CELL, CELL)
            sheet.blend_rect(picture, Rect2i(0, 0, CELL, CELL), Vector2i(k * CELL, row * CELL))
    sheet.save_png(out)
    get_tree().quit()
