extends SceneTree

## Render the icon of the game, Leonie on her skis in three-quarter view on a
## transparent background, to the path given after "--". It is res://icon.png,
## the icon of the window and of the desktop launcher:
##
##   $GODOT --path . -s dev/icon/render_icon.gd -- icon.png
##
## It needs a display (not --headless), since it renders.

const MODEL := preload("res://scenes/run/view/models/leonie_ski.glb")

const SIZE := 512


func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    var output: String = args[0] if args.size() > 0 else "icon.png"

    # The root enters the tree only after _initialize.
    await process_frame

    var viewport := SubViewport.new()
    viewport.size = Vector2i(SIZE * 2, SIZE * 2)
    viewport.transparent_bg = true
    viewport.msaa_3d = Viewport.MSAA_8X
    viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    root.add_child(viewport)

    var world := Node3D.new()
    viewport.add_child(world)

    var model: Node3D = MODEL.instantiate()
    world.add_child(model)

    var environment := Environment.new()
    environment.background_mode = Environment.BG_CLEAR_COLOR
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.85, 0.9, 1.0)
    environment.ambient_light_energy = 0.25
    var world_environment := WorldEnvironment.new()
    world_environment.environment = environment
    world.add_child(world_environment)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-40, -30, 0)
    sun.light_energy = 0.8
    world.add_child(sun)

    var fill := DirectionalLight3D.new()
    fill.rotation_degrees = Vector3(-20, 150, 0)
    fill.light_energy = 0.2
    world.add_child(fill)

    # Frame the model: she looks to -z, so the camera stands in front of her,
    # a little to her right and above.
    var box := _bounds(model)
    var center := box.get_center()
    var radius := box.size.length() * 0.5
    var camera := Camera3D.new()
    camera.fov = 30.0
    var direction := Vector3(0.55, 0.35, -1.0).normalized()
    var distance := radius / tan(deg_to_rad(camera.fov * 0.5)) * 0.92
    world.add_child(camera)
    camera.look_at_from_position(center + direction * distance, center, Vector3.UP)

    for i in 5:
        await process_frame
    await RenderingServer.frame_post_draw

    var image := _square(viewport.get_texture().get_image())
    var error := image.save_png(output)
    if error != OK:
        push_error("Could not save the icon to %s: %s" % [output, error_string(error)])
    else:
        print("Saved the icon to %s" % output)
    quit(error)


func _bounds(node: Node) -> AABB:
    var result := AABB()
    var first := true
    for child in node.find_children("*", "VisualInstance3D", true, false):
        var visual := child as VisualInstance3D
        var box := visual.global_transform * visual.get_aabb()
        if first:
            result = box
            first = false
        else:
            result = result.merge(box)
    return result


## Crop the picture to the figure, with a margin, square, at SIZE.
func _square(image: Image) -> Image:
    var used := image.get_used_rect()
    var side := int(max(used.size.x, used.size.y) * 1.08)
    var result := Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
    result.blit_rect(
        image, used, Vector2i((side - used.size.x) / 2, (side - used.size.y) / 2)
    )
    result.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
    return result
