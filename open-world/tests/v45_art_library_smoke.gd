extends SceneTree
const ART := preload("res://scripts/world/v45_art.gd")
func floor_at(p: Vector2) -> float: return 4.0 + p.x * .02
func _initialize() -> void: call_deferred("test")
func fail(message: String) -> void:
    push_error(message)
    quit(1)
func test() -> void:
    var host := Node3D.new()
    root.add_child(host)
    host.position = Vector3(17, 3, -24)
    var collection: Dictionary = {"metro_roadside":3,"country_roadside":1,"front_bay":1,"front_prism":1}
    for id: String in collection:
        var group := ART.mount(host, id, floor_at, Vector2(20, 12), PI / 2)
        if group == null or group.get_child_count() != collection[id]:
            fail("bad set " + id)
            return
        if ART.mount(host,id,floor_at,Vector2.ZERO) != group:
            fail("set is not idempotent " + id)
            return
        for prop in group.get_children():
            var m := prop as MeshInstance3D
            if m == null or m.mesh == null or m.mesh.get_surface_count() != 1:
                fail("bad render asset " + str(prop))
                return
            var p := m.global_position
            if absf(p.y - floor_at(Vector2(p.x, p.z))) > .23:
                fail("failed world height callback " + str(m))
                return
            var material := m.mesh.surface_get_material(0) as BaseMaterial3D
            if material == null or material.albedo_texture == null or material.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
                fail("asset missing an opaque texture " + str(m))
                return
        print("ART_SET PASS ", id, " ", group.get_child_count(), " meshes")
    for kind: String in ["road", "sidewalk"]:
        var view := ART.mount_surface_sample(host,kind,floor_at, Vector2(22,12), Vector2(4,9), PI/4)
        if view == null:
            fail("missing " + kind)
            return
        var arrays := view.mesh.surface_get_arrays(0)
        var material := view.mesh.surface_get_material(0) as BaseMaterial3D
        var size := material.albedo_texture.get_size()
        if material.normal_texture == null or size != Vector2(512,512) or arrays[Mesh.ARRAY_NORMAL][0].y < 0.99:
            fail("invalid surface material dimensions or normal " + kind)
            return
        print("ART_SURFACE PASS ", kind, " ", size, " normal ", arrays[Mesh.ARRAY_NORMAL][0])
    print("V45_ART_PASS")
    quit(0)
