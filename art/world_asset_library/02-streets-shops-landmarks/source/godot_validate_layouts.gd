extends SceneTree
func _initialize()->void: run.call_deferred()
func run()->void:
    var catalog:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://catalog.json"))
    var placements:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://placement_sets.json"))
    var by_id:={}
    for a:Dictionary in catalog.assets: by_id[a.id]=a.file
    var total:=0
    for kit:Dictionary in placements.layouts:
        var group:=Node3D.new()
        root.add_child(group)
        for site:Dictionary in kit.props:
            if not by_id.has(site.id):
                print("FAIL missing ",site.id)
                quit(1)
                return
            var p:=load("res://"+str(by_id[site.id])) as PackedScene
            if p==null:
                print("FAIL layout import ",site.id)
                quit(1)
                return
            var n:=p.instantiate() as Node3D
            n.position=Vector3(site.position_m[0],site.position_m[1],site.position_m[2])
            n.rotation.y=site.yaw_rad
            group.add_child(n)
            total+=1
        print("LAYOUT_PASS ",kit.name," ",group.get_child_count()," models")
        group.free()
    print("LAYOUT_CHECK ",placements.layouts.size()," layouts ",total," placements")
    quit()
