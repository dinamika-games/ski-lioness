class_name SkierModel
extends SubViewport

## Leonie (or Leo) as a 3D model, rigged here and rendered live into a small
## transparent picture which [RoadView] draws where the skier stands
## (DESIGN.md, 6.1).
##
## The model (models/leonie_ski.glb) comes as loose rigid parts without a
## skeleton. We group its parts into the limbs of a simple rig (the feet with
## the skis, the shins, the thighs, the pelvis with the tail, the chest, the
## head, the upper arms and the forearms), merge each limb into one mesh (190
## parts drew too slowly on the small laptop), and pose the limbs in code
## from the steer, the tuck, the height and the tumble: the skis
## stay flat on the snow, the knees and the hips bend, the body leans into the
## turns; in a tumble she falls onto her side and gets up again.

## The model is this many metres tall per unit (the 2D skier was about 1.6 m).
const METRES_PER_UNIT := 0.7

## The camera looks down at the skier as the camera of the run does (it rides
## 7 m behind and 3.2 m above her).
const CAMERA_PITCH := 24.6

## The size of the picture, in pixels, and how many units of the model it
## shows from top to bottom.
const PICTURE := 384
const SHOWN_UNITS := 3.6

## The joints, in the units of the model (y up, the skier looks to -z, her
## right is +x), at rest.
const ANKLE := Vector3(0.2, 0.30, -0.03)
const KNEE := Vector3(0.19, 0.68, 0.0)
const HIP := Vector3(0.19, 1.0, 0.0)
const WAIST := Vector3(0.0, 1.1, 0.0)
const NECK := Vector3(0.0, 1.55, 0.0)
const SHOULDER := Vector3(0.33, 1.5, 0.0)
const ELBOW := Vector3(0.48, 1.2, -0.03)

const SHIN_LENGTH := 0.38
const THIGH_LENGTH := 0.32

## The colours of Leo, by the name of the material of the model.
const LEO_COLORS := {
    "pink": Color("2f7fd8"),
    "darkpink": Color("1f5aa8"),
    "light": Color("9cc8f2"),
    "helmet": Color("f28c28"),
    "mane": Color("8a4a1a"),
}

const TAIL_SUFFIX := "/tail"

const MODEL := preload("res://scenes/run/view/models/leonie_ski.glb")

## The limbs by name: the mesh, posed each frame.
var _limbs := {}
var _pivot := Node3D.new()
var _camera := Camera3D.new()


func _init(index := 0) -> void:
    size = Vector2i(PICTURE, PICTURE)
    transparent_bg = true
    own_world_3d = true
    msaa_3d = Viewport.MSAA_4X
    render_target_update_mode = SubViewport.UPDATE_ALWAYS
    _build(index)


func _build(index: int) -> void:
    var world := WorldEnvironment.new()
    world.environment = Environment.new()
    world.environment.background_mode = Environment.BG_CLEAR_COLOR
    world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    world.environment.ambient_light_color = Color(0.78, 0.84, 0.95)
    world.environment.ambient_light_energy = 0.75
    add_child(world)

    # The sun of the backdrop: ahead, to the right and high; and a soft fill
    # from behind the camera, so her back (which the players see) is not dark.
    var sun := DirectionalLight3D.new()
    sun.light_color = Color(1.0, 0.97, 0.9)
    sun.light_energy = 0.9
    sun.look_at_from_position(Vector3(2, 4, -3), Vector3.ZERO)
    add_child(sun)
    var fill := DirectionalLight3D.new()
    fill.light_color = Color(0.85, 0.9, 1.0)
    fill.light_energy = 0.55
    fill.look_at_from_position(Vector3(-1, 2, 4), Vector3.ZERO)
    add_child(fill)

    var pitch := deg_to_rad(CAMERA_PITCH)
    _camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    _camera.size = SHOWN_UNITS
    var eye := Vector3(0, 1.1 + 10.0 * sin(pitch), 10.0 * cos(pitch))
    _camera.transform = Transform3D(Basis.looking_at(Vector3(0, 1.1, 0) - eye), eye)
    add_child(_camera)
    add_child(_pivot)

    var model: Node3D = MODEL.instantiate()
    add_child(model)
    var outline := _outline_material()
    var parts := {}
    for node: Node in model.find_children("*", "MeshInstance3D", true, false):
        var part := node as MeshInstance3D
        var limb := _limb_of(part.name)
        if not parts.has(limb):
            parts[limb] = []
        parts[limb].append(part)
    for limb: String in parts:
        var mesh := _merge(parts[limb], _rest_pivot(limb), index, outline)
        var instance := MeshInstance3D.new()
        instance.mesh = mesh
        _pivot.add_child(instance)
        _limbs[limb] = instance
    model.queue_free()
    pose(0.0, 0.0, 0.0, 0.0)


## Which limb a part of the model belongs to, by its name.
static func _limb_of(part: String) -> String:
    var side := "l" if "_-1" in part else "r"
    for prefix: String in ["ski", "boot"]:
        if part.begins_with(prefix):
            return "foot_" + side
    if part.begins_with("shin"):
        return "shin_" + side
    if part.begins_with("thigh"):
        return "thigh_" + side
    if part.begins_with("upper_arm"):
        return "upper_arm_" + side
    for prefix: String in ["forearm", "cuff", "mitten", "thumb"]:
        if part.begins_with(prefix):
            return "forearm_" + side
    if part.begins_with("hips") or part.begins_with("tail"):
        return "pelvis"
    for prefix: String in ["jacket", "waist", "hood"]:
        if part.begins_with(prefix):
            return "chest"
    return "head"


## Where a limb turns, at rest.
static func _rest_pivot(limb: String) -> Vector3:
    var side := -1.0 if limb.ends_with("_l") else 1.0
    var mirror := Vector3(side, 1.0, 1.0)
    match limb.trim_suffix("_l").trim_suffix("_r"):
        "foot":
            return ANKLE * mirror
        "shin":
            return ANKLE * mirror
        "thigh":
            return KNEE * mirror
        "upper_arm":
            return SHOULDER * mirror
        "forearm":
            return ELBOW * mirror
        "pelvis":
            return Vector3(0.0, HIP.y, HIP.z)
        "chest":
            return WAIST
    return NECK


## Merge the parts of a limb into one mesh, one surface per colour, around
## its pivot.
func _merge(parts: Array, pivot: Vector3, index: int, outline: Material) -> ArrayMesh:
    var by_material := {}
    for part: MeshInstance3D in parts:
        var xform := Transform3D(Basis.IDENTITY, -pivot) * _model_transform(part)
        for surface: int in part.mesh.get_surface_count():
            var material := part.get_active_material(surface)
            var key := material.resource_name if material != null else ""
            # NOTE (mristin):
            # The tail is a chain of 47 little parts: outlined one by one, it
            # looked like a ringed worm, so it goes without an outline.
            if part.name.begins_with("tail"):
                key += TAIL_SUFFIX
            if not by_material.has(key):
                var tool := SurfaceTool.new()
                tool.begin(Mesh.PRIMITIVE_TRIANGLES)
                by_material[key] = [tool, material]
            var entry: Array = by_material[key]
            var tool: SurfaceTool = entry[0]
            tool.append_from(part.mesh, surface, xform)
    var mesh := ArrayMesh.new()
    for key: String in by_material:
        var entry: Array = by_material[key]
        var tool: SurfaceTool = entry[0]
        var outlined := outline if not key.ends_with(TAIL_SUFFIX) else null
        tool.set_material(_dress(entry[1], key.trim_suffix(TAIL_SUFFIX), index, outlined))
        tool.commit(mesh)
    return mesh


## The transform of a part within the model (the model turns its z-up
## coordinates upright).
static func _model_transform(part: Node3D) -> Transform3D:
    var xform := part.transform
    var parent := part.get_parent()
    while parent is Node3D:
        xform = (parent as Node3D).transform * xform
        parent = parent.get_parent()
    return xform


## A cartoon material in the colours of the skier, with a dark outline.
static func _dress(original: Material, key: String, index: int, outline: Material) -> Material:
    var material := StandardMaterial3D.new()
    var color := Color.WHITE
    if original is BaseMaterial3D:
        color = (original as BaseMaterial3D).albedo_color
    if index == 1 and LEO_COLORS.has(key):
        color = LEO_COLORS[key]
    material.albedo_color = color
    material.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
    material.specular_mode = BaseMaterial3D.SPECULAR_TOON
    material.roughness = 0.8
    material.rim_enabled = true
    material.rim = 0.25
    material.next_pass = outline
    return material


static func _outline_material() -> ShaderMaterial:
    var shader := Shader.new()
    shader.code = """
shader_type spatial;
render_mode unshaded, cull_front;

void vertex() {
	VERTEX += NORMAL * 0.018;
}

void fragment() {
	ALBEDO = vec3(0.10, 0.12, 0.16);
}
"""
    var material := ShaderMaterial.new()
    material.shader = shader
    return material


## Pose the skier: [param steer] -1..1 (her right is +1), [param tuck] 0..1,
## [param heading] the direction of the skis in radians (to her right is
## positive), [param in_air] whether she flies, [param fall] how far she is
## through a tumble (0 none, up to 1 when she stands again), falling to
## [param fall_side] (-1 left, 1 right), [param pitch] how far the ski tips
## point up (1) or down (-1) along the arc of a jump, and [param absorb] how
## deep a landing bends the knees (0..1).
##
## A tumble: the crash jolts her back, she topples onto her side in the snow,
## kicks her skis and flails her arms, shakes her head, and pushes herself up
## through a deep crouch.
func pose(
    steer: float,
    tuck: float,
    heading: float,
    in_air: float,
    fall := 0.0,
    fall_side := 1.0,
    pitch := 0.0,
    absorb := 0.0
) -> void:
    var jolt := 0.0
    var down := 0.0
    var lying := 0.0
    var up := 0.0
    if fall > 0.0:
        jolt = smoothstep(0.0, 0.08, fall) * (1.0 - smoothstep(0.08, 0.3, fall))
        down = smoothstep(0.06, 0.3, fall)
        lying = smoothstep(0.28, 0.36, fall) * (1.0 - smoothstep(0.62, 0.7, fall))
        up = smoothstep(0.62, 0.86, fall)
        # She lets go of the steer and the tuck while she falls.
        var off := down * (1.0 - smoothstep(0.86, 1.0, fall))
        steer *= 1.0 - off
        tuck *= 1.0 - off
    # The kicking and flailing in the snow.
    var wiggle := sin(fall * 40.0) * lying

    var bend := maxf(tuck, 0.6 * absf(steer))
    # NOTE (mristin):
    # In the air she pulls the knees up gradually as she rises, not at once
    # (2026-12-08: the jumps felt binary), and a landing sinks into the knees.
    bend = maxf(bend, 0.55 * in_air)
    bend = maxf(bend, 0.8 * absorb)
    # Curled up as she falls, deep in a crouch as she gets up, and standing
    # by the end.
    var crouch := maxf(down * 0.7, up) * (1.0 - smoothstep(0.88, 1.0, fall))
    bend = maxf(bend, crouch)

    # The legs bend in their plane: the shins forward from the ankles, the
    # thighs back from the knees, so the hips drop and move back over the
    # boots, as a skier sits into a tuck.
    var hips := Vector3.ZERO
    for side: float in [-1.0, 1.0]:
        var key := "_l" if side < 0.0 else "_r"
        # In the snow, she kicks her legs in turn.
        var kick := wiggle * side * 0.35
        var shin_angle := deg_to_rad(32.0) * bend + kick
        var thigh_angle := deg_to_rad(70.0) * bend - kick * 0.5
        var ankle := ANKLE * Vector3(side, 1.0, 1.0)
        # In a turn the inside knee goes further into it.
        var inside := 1.0 if side * steer > 0.0 else 0.5
        var knee_out := steer * 0.1 * inside
        var knee := ankle + Vector3(knee_out, cos(shin_angle), -sin(shin_angle)) * SHIN_LENGTH
        var hip := knee + Vector3(0.0, cos(thigh_angle), sin(thigh_angle)) * THIGH_LENGTH
        hip.x = HIP.x * side + steer * 0.05
        hips += hip * 0.5
        # The skis splay apart as she lands in the snow.
        var splay := Basis(Vector3.UP, side * deg_to_rad(25.0) * (down - up) * (1.0 - up))
        splay = splay * Basis(Vector3.RIGHT, deg_to_rad(14.0) * pitch)
        _place("foot" + key, splay, ankle)
        _place("shin" + key, _bone(ankle, knee), ankle)
        _place("thigh" + key, _bone(knee, hip), knee)

    # The body leans forward over the skis, more in a tuck; the head looks
    # ahead. A jolt throws it back.
    var back := deg_to_rad(30.0) * jolt
    var pelvis := Basis(Vector3.RIGHT, -deg_to_rad(20.0) * bend + back)
    _place("pelvis", pelvis, hips)
    var waist := hips + pelvis * (WAIST - Vector3(0.0, HIP.y, HIP.z))
    # Angulation: the upper body stays a little more upright than the legs.
    var chest := pelvis * Basis(Vector3.RIGHT, -deg_to_rad(35.0) * tuck)
    chest = chest * Basis(Vector3.BACK, steer * 0.12)
    _place("chest", chest, waist)
    var neck := waist + chest * (NECK - WAIST)
    var head := chest * Basis(Vector3.RIGHT, deg_to_rad(45.0) * tuck)
    # She shakes the snow off her head in the snow.
    head = head * Basis(Vector3.UP, sin(fall * 26.0) * 0.5 * lying)
    _place("head", head, neck)

    # The arms: forward in a tuck, out to the sides in the air, up in the
    # jolt, flailing in the snow, pushing her up.
    for side: float in [-1.0, 1.0]:
        var key := "_l" if side < 0.0 else "_r"
        var shoulder := waist + chest * (SHOULDER * Vector3(side, 1.0, 1.0) - WAIST)
        var lift := deg_to_rad(45.0) * tuck + deg_to_rad(15.0)
        lift += (
            deg_to_rad(110.0) * jolt + deg_to_rad(60.0) * up * (1.0 - smoothstep(0.8, 1.0, fall))
        )
        var raise := Basis(Vector3.RIGHT, lift)
        var out := 10.0 + 50.0 * in_air + 70.0 * jolt
        out += 50.0 * lying + 35.0 * wiggle * side
        var spread := Basis(Vector3.BACK, side * deg_to_rad(out))
        var upper := chest * spread * raise
        _place("upper_arm" + key, upper, shoulder)
        var elbow := shoulder + upper * ((ELBOW - SHOULDER) * Vector3(side, 1.0, 1.0))
        var lower := upper * Basis(Vector3.RIGHT, deg_to_rad(35.0 + 25.0 * tuck))
        _place("forearm" + key, lower, elbow)

    # The whole skier: on edge into the turn, the skis turned with the
    # heading. In a tumble she topples onto her side around the outside of
    # her feet, bounces once on the snow and rolls back up.
    var roll := Basis(Vector3.BACK, -steer * 0.38)
    var yaw := Basis(Vector3.UP, -heading * 0.8)
    var topple := deg_to_rad(78.0) * (down - up)
    var bounce := 0.12 * sin(PI * clampf((fall - 0.28) / 0.12, 0.0, 1.0))
    var edge := Vector3(fall_side * 0.3, 0.0, 0.0)
    # Lying, she slides back over her feet, so that she stays in the picture.
    var slide := Vector3(-fall_side * 0.75 * (down - up), bounce, 0.0)
    _pivot.transform = (
        Transform3D(Basis.IDENTITY, edge + slide)
        * Transform3D(Basis(Vector3.BACK, -fall_side * topple), Vector3.ZERO)
        * Transform3D(Basis.IDENTITY, -edge)
        * Transform3D(yaw * roll, Vector3.ZERO)
    )


## The turn which brings a limb pointing up (at rest) along the line from
## [param from] to [param to].
static func _bone(from: Vector3, to: Vector3) -> Basis:
    var direction := (to - from).normalized()
    var axis := Vector3.UP.cross(direction)
    if axis.length() < 0.0001:
        return Basis.IDENTITY
    return Basis(axis.normalized(), Vector3.UP.angle_to(direction))


func _place(limb: String, basis: Basis, at: Vector3) -> void:
    if not _limbs.has(limb):
        return
    var instance: MeshInstance3D = _limbs[limb]
    instance.transform = Transform3D(basis, at)


## Draw the picture of the skier on [param canvas], her feet at
## [param base], [param scale] pixels a metre, lifted by [param air] metres.
func draw_on(canvas: CanvasItem, base: Vector2, scale: float, air: float, alpha := 1.0) -> void:
    var feet := _camera.unproject_position(Vector3.ZERO)
    var units_per_pixel := SHOWN_UNITS / float(PICTURE)
    var k := scale * METRES_PER_UNIT * units_per_pixel
    var at := base + Vector2(0.0, -air * scale) - feet * k
    canvas.draw_texture_rect(
        get_texture(), Rect2(at, Vector2(PICTURE, PICTURE) * k), false, Color(1, 1, 1, alpha)
    )
