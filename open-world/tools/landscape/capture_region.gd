extends SceneTree
const WORLD := preload("res://scripts/world/practice_world.gd")
const P := preload("res://scripts/world/region_plan.gd")
const ASSETS := preload("res://scripts/world/landscape_assets.gd")
var terrain_material := StandardMaterial3D.new()
var matte := StandardMaterial3D.new()
var pavement := StandardMaterial3D.new()
var vertex_palette := {}

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var game := WORLD.new()
    root.add_child(game)
    terrain_material.resource_name="landscape_scan_preview"
    terrain_material.vertex_color_use_as_albedo=true
    terrain_material.roughness=.95
    pavement.resource_name="road_dark_preview"
    pavement.albedo_color=Color("#454955")
    pavement.roughness=.98
    matte.resource_name="world_vertex_preview"
    matte.vertex_color_use_as_albedo=true
    matte.roughness=.8
    var out: String=OS.get_cmdline_user_args()[0]
    write_snapshot(game.region,Vector2(-1074,1188),out+"/Juniper-geometry.glb")
    write_snapshot(game.region,Vector2(-1510,475),out+"/Redline-geometry.glb")
    quit()

func write_snapshot(region: Node3D,focus: Vector2,path: String) -> void:
    var group := Node3D.new()
    root.add_child(group)
    # Bring regular landmark blocks into the context of the road. Export actual game transforms.
    for i in 12:
        region.stream(focus,focus)
    for source: MeshInstance3D in region.find_children("*","MeshInstance3D",true,false):
        if source.mesh==null or source.mesh.get_aabb().size.length()<.1:
            continue
        var box: AABB=source.global_transform*source.mesh.get_aabb()
        var middle := box.get_center()
        if Vector2(middle.x,middle.z).distance_to(focus)>545.:
            continue
        var instance := MeshInstance3D.new()
        instance.name="Landscape" if box.size.x>140. and box.size.z>140. else "Road"
        instance.mesh=source.mesh.duplicate(false)
        instance.mesh.surface_set_material(0,terrain_material if instance.name=="Landscape" else pavement)
        group.add_child(instance)
        instance.transform=source.global_transform
    for node: MultiMeshInstance3D in region.find_children("*","MultiMeshInstance3D",true,false):
        if node.get_parent().name.begins_with("Foliage tile"):
            continue
        var data := node.multimesh
        if data==null or data.mesh==null:
            continue
        for i in data.instance_count:
            var at := node.global_transform*data.get_instance_transform(i)
            if Vector2(at.origin.x,at.origin.z).distance_to(focus)>245.:
                continue
            var tint := data.get_instance_color(i) if data.use_colors else Color("#929892")
            var key := tint.to_html(false)
            if not vertex_palette.has(key):
                var geom := BoxMesh.new()
                var material := StandardMaterial3D.new()
                material.albedo_color=tint
                material.roughness=.88
                geom.material=material
                vertex_palette[key]=geom
            var instance := MeshInstance3D.new()
            instance.mesh=vertex_palette[key]
            group.add_child(instance)
            instance.transform=at
    for k in region.scatter.tiles:
        var center := Vector2(k)*116.+Vector2.ONE*58.
        if focus.distance_to(center)>302.:
            continue
        for id: String in region.scatter.tiles[k]:
            var mesh := ASSETS.mesh_for(id)
            for row in region.scatter.tiles[k][id]:
                var x: Transform3D=row[0]
                var p := Vector2(x.origin.x,x.origin.z)
                if p.distance_to(focus)>285.:
                    continue
                var instance := MeshInstance3D.new()
                instance.name=id
                instance.mesh=mesh
                group.add_child(instance)
                instance.transform=x
    var doc := GLTFDocument.new()
    var state := GLTFState.new()
    var error := doc.append_from_scene(group,state)
    if error==OK:
        error=doc.write_to_filesystem(state,path)
    print("snapshot ",path,": ",error," (",group.get_child_count()," visible pieces)")
    group.free()
