extends RefCounted

const SOURCE := "res://assets/craft/forge07/FORGE-07-Android.glb"
# Keep the low roof and length close to the roster, but give the
# twin sponsons a wider stance. These are instance transforms only.
const MODEL_SCALE := Vector3(.41,.32,.335)
const HULL := Vector3(1.59,.84,2.82)
const HULL_CENTER := Vector3(0,.10,0)
const HOOD_CAMERA := Vector3(0,.67,-.65)

static func make(showroom: bool) -> Node3D:
    # Keep the delivered model byte-for-byte. Coordinate alignment and fit
    # are scene transforms, not changes to its mesh, livery or embedded maps.
    var pack := load(SOURCE) as PackedScene
    var wrapper := Node3D.new()
    var model := pack.instantiate() as Node3D
    model.rotation.y=PI
    model.scale=MODEL_SCALE
    if not showroom:
        model.position.y=-.32
    wrapper.add_child(model)
    return wrapper
