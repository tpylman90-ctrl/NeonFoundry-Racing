extends Node3D

@export var first_z := 39
@export var end_z := 160
@export var seed_value := 8
@export var palette := Color("#52666b")

func _ready() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_value
    var blocks: Array[Transform3D] = []
    var windows: Array[Transform3D] = []
    var body := StaticBody3D.new()
    add_child(body)
    for z in range(first_z,end_z,17):
        for x in [-15.0,19.0,37.0,55.0,87.0]:
            var h := rng.randf_range(4.5,25.0)
            var width := rng.randf_range(7,11)
            var length := rng.randf_range(8.0,13.8)
            var center := Vector3(x,h/2,float(z)+rng.randf_range(-1,1))
            var bounds := Vector3(width,h,length)
            blocks.append(Transform3D(Basis.from_scale(bounds),center))
            var box := BoxShape3D.new()
            box.size = bounds
            var collider := CollisionShape3D.new()
            collider.position = center
            collider.shape = box
            body.add_child(collider)
            for level in range(1,int(h/2.7)+1):
                for side in [-1.0,1.0]:
                    windows.append(Transform3D(Basis.from_scale(Vector3(.09,.56,length*.66)),
                        Vector3(x+side*(width/2+.04),float(level)*2.6,center.z)))
    _batch(blocks,palette)
    _batch(windows,Color("#8daca9"))

func _batch(transforms: Array[Transform3D], color: Color) -> void:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = .92
    var cube := BoxMesh.new()
    cube.material = mat
    var batch := MultiMesh.new()
    batch.transform_format = MultiMesh.TRANSFORM_3D
    batch.mesh = cube
    batch.instance_count = transforms.size()
    for i in range(transforms.size()):
        batch.set_instance_transform(i,transforms[i])
    var instance := MultiMeshInstance3D.new()
    instance.multimesh = batch
    instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(instance)
