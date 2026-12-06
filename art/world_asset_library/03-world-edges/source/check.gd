extends SceneTree
func _initialize()->void: run.call_deferred()
func run()->void:
    var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://catalog.json"))
    var boxes:={}
    var checked:=0
    for row:Dictionary in data.assets:
        var p:=load("res://"+str(row.file)) as PackedScene
        if p==null: push_error("Could not import "+row.id);quit(1);return
        var node:=p.instantiate()
        var ms:=node.find_children("*","MeshInstance3D",true,false)
        if node is MeshInstance3D: ms.push_front(node)
        if ms.size()!=1:push_error("Unexpected mesh count "+row.id);quit(1);return
        var mi:MeshInstance3D=ms[0]
        var aabb:=mi.mesh.get_aabb()
        var d:=Vector3(float(row.dimensions_m[0]),float(row.dimensions_m[1]),float(row.dimensions_m[2]))
        if (aabb.size-d).length()>.0002 or abs(aabb.position.y)>.0001 or mi.mesh.get_surface_count()!=1:
            push_error("Unexpected geometry "+row.id+" "+str(aabb));quit(1);return
        var mat:=mi.mesh.surface_get_material(0) as BaseMaterial3D
        if mat==null or mat.albedo_texture==null:
            push_error("Missing bundled palette texture for "+row.id);quit(1);return
        boxes[row.id]=aabb
        print("PASS ",row.id," | m ",aabb.size," | ",row.triangles," triangles")
        checked+=1
        node.free()
    var line:AABB=boxes["edge_curb_straight"]
    var driveway:AABB=boxes["edge_driveway_curb_cut"]
    var round_out:AABB=boxes["edge_curb_convex90"]
    var round_in:AABB=boxes["edge_curb_concave90"]
    if not line.size.is_equal_approx(driveway.size) or not round_in.size.is_equal_approx(round_out.size) or abs(line.size.x-4.)>.0001 or abs(round_in.size.y-line.size.y)>.0001:
        push_error("Curb modules do not share nominal seam dimensions.");quit(1);return
    print("CURB_PORTS PASS straight/cut ",line.size," inner/outer ",round_in.size," common curb top ",line.size.y)
    print("GODOT_IMPORT_CHECK ",checked,"/",data.asset_count)
    quit()
