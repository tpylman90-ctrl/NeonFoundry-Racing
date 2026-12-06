extends SceneTree
func _initialize()->void: run.call_deferred()
func run()->void:
    var catalog:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://catalog.json"))
    var bad:=0
    for entry:Dictionary in catalog.assets:
        var packed:=load("res://"+str(entry.file)) as PackedScene
        if packed==null:
            print("FAIL import ",entry.id)
            bad+=1
            continue
        var n:=packed.instantiate()
        var meshes:=n.find_children("*","MeshInstance3D",true,false)
        if n is MeshInstance3D: meshes.push_front(n)
        if meshes.size()!=1:
            print("FAIL mesh count ",entry.id," ",meshes.size())
            bad+=1
            n.free()
            continue
        var m:MeshInstance3D=meshes[0]
        var size:=m.mesh.get_aabb().size
        var want:=Vector3(entry.dimensions_m[0],entry.dimensions_m[1],entry.dimensions_m[2])
        var texture_ok:=false
        if m.mesh.get_surface_count()==1:
            var material:=m.mesh.surface_get_material(0) as BaseMaterial3D
            texture_ok=material!=null and material.albedo_texture!=null and material.roughness_texture!=null and material.normal_texture!=null
        if not texture_ok or (size-want).length()>.003:
            print("FAIL metrics ",entry.id," ",size," vs ",want," texture ",texture_ok)
            bad+=1
        else:
            print("PASS ",entry.id," ",size," resolved shared material")
        n.free()
    print("GODOT_IMPORT_CHECK ",catalog.asset_count-bad,"/",catalog.asset_count)
    quit(int(bad!=0))
