extends RefCounted
## Fits original library models to the same road footprint as the starter fleet.
## No preloaded models: only the equipped craft and current display are mounted.
const DATA := preload("res://scripts/market/catalog.gd")
const ROAD_BASE := -.263 # Clear the garage cradle: .36 m collision at a .65 m ride origin.
const DISPLAY_BASE := .58

static func make(id: String, showroom: bool) -> Node3D:
    var entry: Dictionary=DATA.ITEMS[id]
    var pack := load(entry.model) as PackedScene
    if pack==null:
        return null
    var wrapper := Node3D.new()
    var model := pack.instantiate() as Node3D
    var bounds := _mesh_bounds(model)
    if bounds.size.z<=.001 or bounds.size.x<=.001 or bounds.size.y<=.001:
        model.free()
        wrapper.free()
        return null
    # Model authored nose +Z; driver rig travels -Z. Uniform scale retains silhouette.
    var fit := minf(entry.length/bounds.size.z,minf(2.10/bounds.size.x,1.32/bounds.size.y))
    var pivot := bounds.get_center()
    var base := DISPLAY_BASE if showroom else ROAD_BASE
    model.rotation.y=PI
    model.scale=Vector3.ONE*fit
    model.position=Vector3(pivot.x*fit,base-bounds.position.y*fit,pivot.z*fit)
    wrapper.add_child(model)
    if entry.get("showroom_glass",false):
        # Some craft share a single mesh between the windshield and painted
        # fairing. Let the showroom bake the opaque surfaces only.
        for leaf: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
            leaf.set_meta("keep_showroom_alpha",true)
    if entry.get("landing_rig","") == "bramble":
        # Godot imports the rest pose with the four soles deployed. Use the
        # actual fitted shoes instead of the legacy rectangular footprint.
        var pads: Array[Vector2] = [Vector2.ZERO]
        for shoe: MeshInstance3D in model.find_children("Shoes_*", "MeshInstance3D", true, false):
            var point := model.transform * (_mesh_transform(shoe, model) * shoe.get_aabb().get_center())
            pads.append(Vector2(point.x, point.z))
        if pads.size() == 5:
            wrapper.set_meta("landing_samples", pads)
        var glass := model.find_child("Transparent_Mesh", true, false)
        if glass:
            glass.set_meta("keep_showroom_material", true)
    var dims := bounds.size*fit
    wrapper.set_meta("hull",dims+Vector3(.025,.015,.035))
    wrapper.set_meta("hull_center",Vector3(0,base+dims.y*.5,0))
    # An authored eye is in the source GLB's Y-up, nose-+Z coordinates.
    # Move it with the fit transform so it stays behind the windshield.
    var hood_eye := Vector3(0,base+dims.y+.18,-dims.z*.29)
    wrapper.set_meta("camera",model.transform * entry.driver_eye if not showroom and entry.has("driver_eye") else hood_eye)
    return wrapper

static func _mesh_bounds(root: Node3D) -> AABB:
    var out := AABB()
    var found := false
    for leaf: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
        if leaf.mesh==null:
            continue
        var box: AABB=_mesh_transform(leaf, root)*leaf.get_aabb()
        out=out.merge(box) if found else box
        found=true
    return out

static func _mesh_transform(leaf: Node3D, root: Node3D) -> Transform3D:
    var xform := leaf.transform
    var parent := leaf.get_parent() as Node3D
    while parent != null and parent != root:
        xform = parent.transform * xform
        parent = parent.get_parent() as Node3D
    return xform
