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

## The kinds of falls (as [enum SkiRun.Fall]).
enum Fall { SIDE, ROLL, BELLY, BACK }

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

## The index of the ghost of the best run: Leonie in a mint-green suit, so
## that she reads as a friendly skier, not as a pale stranger (2026-12-10).
const GHOST := 2

## The colours of the ghost, by the name of the material of the model.
const GHOST_COLORS := {
    "pink": Color("3fbf9a"),
    "darkpink": Color("23866a"),
    "light": Color("a8ecd6"),
}

const TAIL_SUFFIX := "/tail"

const MODEL := preload("res://scenes/run/view/models/leonie_ski.glb")

## The falls other than to the side, as keys along the tumble (0 to 1): the
## time, the pitch of the whole body forward (-) or back (+) around a point
## this high above the soles (degrees, units), the twist to the side she
## falls to (degrees), the bend of the legs (0..1), the arms raised forward
## and spread (degrees), how far she sinks into the snow (units), how much
## she kicks her skis and shakes her head, and how far her knees fold her
## lower legs and skis up behind her (degrees). Between two keys the pose
## eases in and out.
##
## NOTE (mristin):
## Thrown forward by something low at her feet, she rolls as a judoka does a
## forward breakfall (mae mawari ukemi), in one flow: the leading arm
## reaches forward and down in a curve, the other tucks in; she rolls
## diagonally from that shoulder across her back to the other hip and comes
## up in a crouch on her feet; she curls into it before she touches down
## (2026-12-09: she fell down first and then rolled, and sat in the snow).
## Or she flies with her arms ahead, her skis level, and lands on her tummy;
## the tips dig in, her knees fold and her skis whip up behind her back
## (2026-12-09: the skis stayed on the snow and the ankles bent); she pushes
## herself up and gets her feet under her. Hit by something tall, she sits
## back onto her bottom with the skis up, leans forward over the skis and
## rises out of the crouch.
const T := 0
const PITCH := 1
const AROUND := 2
const TWIST := 3
const BEND := 4
const ARMS_UP := 5
const ARMS_OUT := 6
const SINK := 7
const KICK := 8
const SHAKE := 9
const FOLD := 10

const ROLL_KEYS := [
    [0.00, 0, 0.6, 0, 0.3, 15, 10, 0.0, 0, 0, 0],
    [0.08, -30, 0.6, 0, 0.5, 100, 15, 0.0, 0, 0, 0],
    [0.20, -90, 0.6, 0, 0.8, 130, 15, 0.0, 0, 0, 0],
    [0.28, -160, 0.6, 0, 1.0, 125, 15, 0.1, 0, 0, 0],
    [0.38, -260, 0.6, 0, 1.0, 70, 25, 0.15, 0, 0, 0],
    [0.46, -330, 0.6, 0, 1.0, 45, 30, 0.12, 0, 0, 0],
    [0.52, -360, 0.6, 0, 1.0, 40, 30, 0.1, 0, 0, 0],
    [0.64, -360, 0.6, 0, 1.0, 30, 30, 0.05, 0, 1, 0],
    [0.80, -360, 0.6, 0, 0.5, 20, 15, 0.0, 0, 0, 0],
    [1.00, -360, 0.6, 0, 0.3, 15, 10, 0.0, 0, 0, 0],
]

const BELLY_KEYS := [
    [0.00, 0, 0.68, 0, 0.3, 15, 10, 0.0, 0, 0, 0],
    [0.12, -40, 0.68, 10, 0.0, 140, 25, 0.05, 0, 0, 0],
    [0.34, -75, 0.68, 20, 0.0, 170, 30, 0.25, 0, 0, 0],
    [0.42, -92, 0.68, 20, 0.0, 170, 45, 0.5, 0, 0, 70],
    [0.48, -87, 0.68, 15, 0.0, 165, 45, 0.44, 0, 0, 140],
    [0.62, -90, 0.68, 10, 0.0, 160, 50, 0.47, 1, 0, 115],
    [0.70, -88, 0.68, 5, 0.0, 150, 40, 0.47, 0, 1, 95],
    [0.77, -86, 0.68, 0, 0.0, 120, 30, 0.47, 0, 0, 0],
    [0.84, -50, 0.5, 0, 0.0, 60, 15, 0.2, 0, 0, 0],
    [0.91, -25, 0.3, 0, 0.9, 50, 15, 0.05, 0, 0, 0],
    [0.96, -8, 0.3, 0, 0.5, 30, 10, 0.0, 0, 0, 0],
    [1.00, 0, 0.3, 0, 0.3, 15, 10, 0.0, 0, 0, 0],
]

const BACK_KEYS := [
    [0.00, 0, 0.3, 0, 0.3, 15, 10, 0.0, 0, 0, 0],
    [0.06, 20, 0.3, 0, 0.4, 120, 60, 0.0, 0, 0, 0],
    [0.22, 55, 0.3, 0, 1.0, 60, 70, 0.3, 0, 0, 0],
    [0.30, 75, 0.3, 6, 1.0, 40, 80, 0.3, 0.8, 0, 0],
    [0.40, 50, 0.3, 0, 1.0, 20, 70, 0.3, 0, 0, 0],
    [0.62, 50, 0.3, 0, 1.0, 20, 70, 0.3, 0, 1, 0],
    [0.76, -25, 0.3, 0, 1.0, 70, 20, 0.08, 0, 0, 0],
    [0.90, -8, 0.3, 0, 0.5, 30, 10, 0.0, 0, 0, 0],
    [1.00, 0, 0.3, 0, 0.3, 15, 10, 0.0, 0, 0, 0],
]

## How much the skis stay flat on the snow against the pitch of the body, by
## the kind of fall: rolling over, they go over with her; folded up behind
## her (see [constant FOLD]), they go with the lower legs.
const SKIS_FLAT: Array[float] = [0.0, 0.0, 1.0, 0.6]

## When her body meets the snow in a fall, along the tumble (as its keys),
## and how far ahead of her feet (metres): the snow puffs up there (see
## [SnowTrail]). Tossed up, she also meets it where she lands.
const IMPACTS := [[[0.3, 0.0]], [[0.38, 0.5]], [], [[0.22, -0.3]]]

## The forward roll turns around an axis this far from across her body, so
## that she rolls from the leading shoulder to the other hip.
const ROLL_DIAGONAL := 40.0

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
    elif index == GHOST and GHOST_COLORS.has(key):
        color = GHOST_COLORS[key]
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
## point up (1) or down (-1) along the arc of a jump, [param absorb] how
## deep a landing bends the knees (0..1), [param fall_kind] the kind of the
## tumble ([enum Fall]) and [param variety] (-1..1) how this one differs a
## little from the others of its kind.
##
## A fall to the side: the crash jolts her back, she topples onto her side in
## the snow, kicks her skis and flails her arms, shakes her head, and pushes
## herself up through a deep crouch. The others follow their keys (see
## [constant ROLL_KEYS]).
func pose(
    steer: float,
    tuck: float,
    heading: float,
    in_air: float,
    fall := 0.0,
    fall_side := 1.0,
    pitch := 0.0,
    absorb := 0.0,
    fall_kind := Fall.SIDE,
    variety := 0.0
) -> void:
    if fall > 0.0 and fall_kind != Fall.SIDE:
        _pose_fall(steer, tuck, heading, fall, fall_side, fall_kind, variety)
        return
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


## The pose along the keys of a [param kind] of fall, [param fall] of the
## way through it (see [constant ROLL_KEYS]).
func _pose_fall(
    steer: float,
    tuck: float,
    heading: float,
    fall: float,
    fall_side: float,
    kind: Fall,
    variety: float
) -> void:
    var keys := ROLL_KEYS
    if kind == Fall.BELLY:
        keys = BELLY_KEYS
    elif kind == Fall.BACK:
        keys = BACK_KEYS
    var key := _key_at(keys, fall)
    # She lets go of the steer and the tuck as she falls, and takes them up
    # again as she stands.
    var off := smoothstep(0.0, 0.1, fall) * (1.0 - smoothstep(0.9, 1.0, fall))
    steer *= 1.0 - off
    tuck *= 1.0 - off
    var bend := lerpf(maxf(tuck, 0.6 * absf(steer)), key[BEND], off)
    var kick := sin(fall * 40.0) * key[KICK]
    var shake := sin(fall * 26.0) * 0.5 * key[SHAKE]
    # The arm she rolls over leads; the other one tucks in.
    var lead := fall_side

    var hips := Vector3.ZERO
    for side: float in [-1.0, 1.0]:
        var limb := "_l" if side < 0.0 else "_r"
        # Standing on the skis: the legs bend up from the ankles.
        var shin_angle := deg_to_rad(32.0) * bend + kick * side * 0.35
        var thigh_angle := deg_to_rad(70.0) * bend - kick * side * 0.18
        var ankle := ANKLE * Vector3(side, 1.0, 1.0)
        var knee := ankle + Vector3(0.0, cos(shin_angle), -sin(shin_angle)) * SHIN_LENGTH
        var hip := knee + Vector3(0.0, cos(thigh_angle), sin(thigh_angle)) * THIGH_LENGTH
        hip.x = HIP.x * side
        var keep: float = SKIS_FLAT[kind]
        if kind == Fall.ROLL:
            # Diving, her skis trail behind her; they go over as she rolls.
            keep = 0.7 * (1.0 - smoothstep(0.2, 0.3, fall))
        var foot := Basis(Vector3.RIGHT, -deg_to_rad(key[PITCH]) * keep)
        # Folded: the thighs hang straight from the hips, the knees fold the
        # lower legs back, and the skis go with them, up behind her.
        var fold := deg_to_rad(key[FOLD]) + kick * side * 0.4
        var folded := clampf(key[FOLD] / 25.0, 0.0, 1.0)
        if folded > 0.0:
            var fold_hip := Vector3(HIP.x * side, HIP.y, 0.0)
            var fold_knee := fold_hip - Vector3(0.0, THIGH_LENGTH, 0.0)
            var fold_ankle := fold_knee + Vector3(0.0, -cos(fold), sin(fold)) * SHIN_LENGTH
            fold_ankle.x = ANKLE.x * side
            ankle = ankle.lerp(fold_ankle, folded)
            knee = knee.lerp(fold_knee, folded)
            hip = hip.lerp(fold_hip, folded)
            foot = foot.slerp(Basis(Vector3.RIGHT, -fold), folded)
        hips += hip * 0.5
        var splay := Basis(Vector3.UP, side * deg_to_rad(12.0) * key[KICK])
        _place("foot" + limb, foot * splay, ankle)
        _place("shin" + limb, _bone(ankle, knee), ankle)
        _place("thigh" + limb, _bone(knee, hip), knee)

    var pelvis := Basis(Vector3.RIGHT, -deg_to_rad(20.0) * bend)
    _place("pelvis", pelvis, hips)
    var waist := hips + pelvis * (WAIST - Vector3(0.0, HIP.y, HIP.z))
    var chest := pelvis * Basis(Vector3.RIGHT, -deg_to_rad(35.0) * tuck)
    # Rolling, she tucks her chin to her chest.
    var chin := 0.0
    if kind == Fall.ROLL:
        chin = (
            -deg_to_rad(35.0) * smoothstep(0.05, 0.2, fall) * (1.0 - smoothstep(0.44, 0.52, fall))
        )
    _place("chest", chest, waist)
    var neck := waist + chest * (NECK - WAIST)
    # Lying on her tummy she lifts her head to look ahead.
    var look := deg_to_rad(40.0) * smoothstep(-40.0, -85.0, key[PITCH])
    if kind == Fall.ROLL:
        look = chin
    var head := chest * Basis(Vector3.RIGHT, deg_to_rad(45.0) * tuck + look)
    head = head * Basis(Vector3.UP, shake)
    _place("head", head, neck)

    var arms_up := lerpf(deg_to_rad(45.0) * tuck + deg_to_rad(15.0), deg_to_rad(key[ARMS_UP]), off)
    var arms_out := lerpf(10.0, key[ARMS_OUT] + 10.0 * variety, off)
    for side: float in [-1.0, 1.0]:
        var limb := "_l" if side < 0.0 else "_r"
        var shoulder := waist + chest * (SHOULDER * Vector3(side, 1.0, 1.0) - WAIST)
        var flail := 25.0 * kick * side
        var up := arms_up
        var out := arms_out + flail
        var elbow_bend := deg_to_rad(20.0)
        if kind == Fall.ROLL and side != lead:
            # The other arm tucks in across her chest.
            up = lerpf(up, deg_to_rad(70.0), off)
            out = lerpf(out, -25.0, off)
            elbow_bend = lerpf(elbow_bend, deg_to_rad(100.0), off)
        elif kind == Fall.ROLL:
            # The leading arm reaches forward and in, in a curve.
            out = lerpf(out, -10.0, off)
            elbow_bend = lerpf(elbow_bend, deg_to_rad(35.0), off)
        var spread := Basis(Vector3.BACK, side * deg_to_rad(out))
        var upper := chest * spread * Basis(Vector3.RIGHT, up)
        _place("upper_arm" + limb, upper, shoulder)
        var elbow := shoulder + upper * ((ELBOW - SHOULDER) * Vector3(side, 1.0, 1.0))
        var lower := upper * Basis(Vector3.RIGHT, elbow_bend)
        _place("forearm" + limb, lower, elbow)

    # The whole body pitches around a point above the soles (rolling, around
    # an axis from the leading shoulder to the other hip), twists to the side
    # she falls to, and sinks into the snow.
    var around := Vector3(0.0, key[AROUND], 0.0)
    var twist := deg_to_rad(key[TWIST]) * (1.0 + variety) * fall_side
    var yaw := Basis(Vector3.UP, -heading * 0.8 * (1.0 - off))
    var axis := Vector3.RIGHT
    if kind == Fall.ROLL:
        var diagonal := deg_to_rad(ROLL_DIAGONAL + 10.0 * variety) * lead
        axis = Basis(Vector3.UP, diagonal) * Vector3.RIGHT
    _pivot.transform = (
        Transform3D(Basis.IDENTITY, Vector3(0.0, -key[SINK], 0.0) + around)
        * Transform3D(Basis(axis.normalized(), deg_to_rad(key[PITCH])), Vector3.ZERO)
        * Transform3D(Basis(Vector3.BACK, -twist), Vector3.ZERO)
        * Transform3D(Basis.IDENTITY, -around)
        * Transform3D(yaw, Vector3.ZERO)
    )


## The keys of a fall at [param t], eased between the two around it.
static func _key_at(keys: Array, t: float) -> PackedFloat32Array:
    for k in range(1, keys.size()):
        if t <= float(keys[k][T]):
            var a: Array = keys[k - 1]
            var b: Array = keys[k]
            var w := smoothstep(float(a[T]), float(b[T]), t)
            var mixed := PackedFloat32Array()
            mixed.resize(a.size())
            for i in a.size():
                mixed[i] = lerpf(float(a[i]), float(b[i]), w)
            return mixed
    return PackedFloat32Array(keys[keys.size() - 1])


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
