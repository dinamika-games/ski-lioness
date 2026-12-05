extends Control

## The entry point of the game.
##
## NOTE (mristin):
## For now, it only shows the title: the repository skeleton comes first, the
## stance experiment next (see DESIGN.md, "Order of work").


func _ready() -> void:
    var title := Label.new()
    # TRANSLATORS: the title of the game on the start screen, at most 30 characters
    title.text = tr("Ski Lioness")
    title.add_theme_font_size_override("font_size", 96)
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(title)


func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_cancel"):
        get_tree().quit()
