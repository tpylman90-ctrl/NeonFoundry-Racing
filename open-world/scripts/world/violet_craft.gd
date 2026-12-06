extends RefCounted

const DRIVE := "res://assets/craft/violet/Violet_R9_Drive.glb"
const SHOW := "res://assets/craft/violet/Violet_R9_Show.glb"
const LENGTH_SCALE := 2.68
const HULL := Vector3(1.88, .93, 2.65)

static func make(showroom: bool) -> Node3D:
    # The uploaded mesh's nose points toward +Z; the controller drives along -Z.
    # Both variants share the original origin. Keep the transformed root at 1:1.
    var shell := Node3D.new()
    var scene := load(SHOW if showroom else DRIVE) as PackedScene
    var model := scene.instantiate() as Node3D
    model.rotation.y = PI
    model.scale = Vector3.ONE * LENGTH_SCALE
    if not showroom:
        model.position.y = .10
    shell.add_child(model)
    return shell
