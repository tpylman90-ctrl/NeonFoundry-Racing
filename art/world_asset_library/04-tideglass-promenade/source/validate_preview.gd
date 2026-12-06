extends SceneTree
func _initialize()->void: check.call_deferred()
func check()->void:
    var scene:=load("res://art/world_asset_library/04-tideglass-promenade/TideglassPromenadePreview.tscn") as PackedScene
    if scene==null:
        printerr("FAIL opening art preview")
        quit(1)
        return
    var n:=scene.instantiate()
    root.add_child(n)
    var positions:=0
    var realtime_lights:=0
    for c in n.get_children():
        if str(c.name).begins_with("deco_"): positions+=1
        if c is Light3D: realtime_lights+=1
    if positions!=28 or realtime_lights!=1 or not n.has_node("AerialCamera"):
        printerr("FAIL preview assembly ",positions," art placements ",realtime_lights," lights")
        quit(1)
        return
    var meshes:=n.find_children("*","MeshInstance3D",true,false)
    var glow_surfaces:=0
    for u in meshes:
        var node:=u as MeshInstance3D
        if not node or not node.mesh:continue
        for i in node.mesh.get_surface_count():
            var mat:=node.mesh.surface_get_material(i) as BaseMaterial3D
            if mat and mat.emission_enabled and mat.emission_texture:
                glow_surfaces+=1
    if glow_surfaces<5:
        printerr("FAIL missing baked emissive accents ",glow_surfaces)
        quit(1)
        return
    print("GODOT_STREET_PREVIEW_PASS ",positions," art placements / one directional sun / ",glow_surfaces," emissive surfaces")
    n.queue_free()
    await process_frame
    quit()
