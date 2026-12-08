extends RefCounted

const SOURCE := "res://assets/craft/forge07/FORGE-07-Native-R2.glb"
const TRIANGLES := 33644
# Keep the existing gameplay envelope and use one uniform mesh scale.
const MODEL_SCALE := .32
const HULL := Vector3(1.59,.84,2.82)
const HULL_CENTER := Vector3(0,.10,0)
const SOURCE_FLOOR := .012
const DRIVE_FLOOR := -.32
const DRIVER_MARKER := Vector3(0.,2.20,-.46)
const COCKPIT_CAMERA := Vector3(-DRIVER_MARKER.x,DRIVER_MARKER.y-SOURCE_FLOOR,-DRIVER_MARKER.z)*MODEL_SCALE+Vector3.UP*DRIVE_FLOOR

static func make(showroom: bool) -> Node3D:
    # The exact R2 glTF faces +Z; the drive rig travels -Z.
    var pack := load(SOURCE) as PackedScene
    var wrapper := Node3D.new()
    var model := pack.instantiate() as Node3D
    model.rotation.y=PI
    model.scale=Vector3.ONE*MODEL_SCALE
    model.position.y=(0.0 if showroom else DRIVE_FLOOR)-SOURCE_FLOOR*MODEL_SCALE
    wrapper.set_meta("forge_visual_revision","native_r2")
    wrapper.add_child(model)
    if showroom:
        # The opaque baked fixture shader can't preserve alpha. Keep this
        # dedicated pane clear while the rest of the model uses baked lighting.
        var glass := model.find_child("Glazing_Mesh",true,false) as MeshInstance3D
        if glass: glass.set_meta("keep_showroom_material",true)
    return wrapper
