extends RefCounted
## Spatial callers use one instance group per block/material, not per facade piece.
const SURFACE := preload("res://assets/city/foundry_surface_pack.png")
const CIRCUIT := preload("res://assets/city/afterdark/circuit_light.png")
const DUSK_FIELD := preload("res://assets/city/dusk/dusk_road_field.png")
const ASPHALT := preload("res://assets/city/road_grit.gdshader")
const GLASS := preload("res://assets/city/architectural_glass.gdshader")
const CITY_SURFACE := preload("res://assets/city/city_surface.gdshader")
const ASPHALT_SCAN := preload("res://assets/city/materials/asphalt.png")
const CONCRETE_SCAN := preload("res://assets/city/materials/concrete.png")
const PAVER_SCAN := preload("res://assets/city/materials/pavers.png")
const METAL_SCAN := preload("res://assets/city/materials/metal.png")
const MASONRY_SCAN := preload("res://assets/city/materials/masonry.png")
const GRAVEL_SCAN := preload("res://assets/city/materials/gravel.png")
const DIRT_ROAD := preload("res://assets/city/district_materials/road_repair.png")
const PALETTES := ["foundry","garden","exchange","quay","skyline"]
const WALK_SCANS := {
    "garden":preload("res://assets/city/district_materials/garden_path.png"),
    "exchange":preload("res://assets/city/district_materials/plaza_tiles.png"),
    "quay":preload("res://assets/city/district_materials/quay_paving.png"),
    "skyline":preload("res://assets/city/district_materials/plaza_tiles.png")
}
const GRASS_SCAN := preload("res://assets/city/materials/grass.png")
const SCANS := {
    "foundry":preload("res://assets/city/district_materials/foundry_brick.png"),
    "garden":preload("res://assets/city/district_materials/garden_stone.png"),
    "exchange":preload("res://assets/city/district_materials/exchange_tiles.png"),
    "quay":preload("res://assets/city/district_materials/quay_steel.png"),
    "skyline":preload("res://assets/city/district_materials/skyline_cast.png"),
    "stone":CONCRETE_SCAN,"cast":CONCRETE_SCAN,"metal":METAL_SCAN,"masonry":MASONRY_SCAN,
    "grass":GRASS_SCAN,"ground":GRAVEL_SCAN,"shop_cast":CONCRETE_SCAN,"shop_metal":METAL_SCAN,
    "shop_smooth":CONCRETE_SCAN,"shop_block":MASONRY_SCAN
}
static var meshes := {}
const STRIP := preload("res://assets/city/realism/boulevard_strip.png")
static var realism := false
static var dusk_enabled := false

static func set_realism(active: bool) -> void:
    realism=active
    for key in meshes:
        if key in ["asphalt","architectural_glass"] or SCANS.has(key):
            var mat := (meshes[key] as BoxMesh).material as ShaderMaterial
            mat.set_shader_parameter("realism",active)

static func _mesh(material: String, glow: bool) -> BoxMesh:
    var key := material if not glow else "glow"
    if meshes.has(key):
        return meshes[key]
    var mesh := BoxMesh.new()
    mesh.size = Vector3.ONE
    if material=="architectural_glass" and not glow:
        var glass := ShaderMaterial.new()
        glass.shader=GLASS
        glass.set_shader_parameter("realism",realism)
        glass.set_shader_parameter("dusk_mix",float(dusk_enabled))
        glass.set_shader_parameter("afterdark_field",CIRCUIT)
        mesh.material=glass
    elif (material=="asphalt" or SCANS.has(material)) and not glow:
        var mat := ShaderMaterial.new()
        mat.shader = ASPHALT if material=="asphalt" else CITY_SURFACE
        mat.set_shader_parameter("realism",realism)
        mat.set_shader_parameter("surface_pack",SURFACE)
        mat.set_shader_parameter("dusk_road_field",DUSK_FIELD)
        mat.set_shader_parameter("afterdark_field",CIRCUIT)
        mat.set_shader_parameter("dusk_mix",float(dusk_enabled))
        if material=="asphalt":
            mat.set_shader_parameter("boulevard_strip",STRIP)
            mat.set_shader_parameter("scan_asphalt",ASPHALT_SCAN)
            mat.set_shader_parameter("scan_repairs",DIRT_ROAD)
        else:
            mat.set_shader_parameter("scan_wall",SCANS[material])
            mat.set_shader_parameter("scan_pavers",WALK_SCANS.get(material,PAVER_SCAN))
            mat.set_shader_parameter("scan_gravel",GRASS_SCAN if material=="grass" else GRAVEL_SCAN)
            mat.set_shader_parameter("bare_ground",material in ["ground","grass"])
            mat.set_shader_parameter("interior",material.begins_with("shop_"))
            mat.set_shader_parameter("wall_period",{
                "foundry":3.2,"garden":3.8,"exchange":6.6,"quay":4.1,"skyline":7.8,
                "cast":8.1,"masonry":4.25,"metal":6.7,"shop_metal":3.7,"shop_smooth":3.2,
                "shop_cast":4.4,"shop_block":3.8
            }.get(material,5.6))
            mat.set_shader_parameter("wall_strength",.43 if material=="shop_smooth" else .64)
            mat.set_shader_parameter("material_metal",.37 if material.ends_with("metal") or material=="quay" else 0.)
        mesh.material = mat
    else:
        var mat := StandardMaterial3D.new()
        mat.vertex_color_use_as_albedo = true
        mat.roughness = .86
        if glow:
            mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        mesh.material = mat
    meshes[key] = mesh
    return mesh

static func material_for(material: String) -> Material:
    return _mesh(material,false).material

static func set_dusk(active: bool) -> void:
    dusk_enabled = active
    for key in meshes:
        if key in ["asphalt","architectural_glass"] or SCANS.has(key):
            var mat := (meshes[key] as BoxMesh).material as ShaderMaterial
            mat.set_shader_parameter("dusk_mix",float(active))

static func add(items: Array, center: Vector3, dimensions: Vector3, color: Color, basis: Basis = Basis.IDENTITY) -> void:
    items.append([Transform3D(basis.scaled_local(dimensions),center),color])

# The dummy renderer cannot read back a MultiMesh buffer. Persist Godot's
# documented float layout from the source placement list during offline bake.
const FEED_BUFFER := &"feed_buffer"
const FEED_MATERIAL := &"feed_material"
const FEED_GLOW := &"feed_glow"
const FEED_CUSTOM := &"feed_custom"
static var capture_feed_buffers := false

static func _feed_buffer(items: Array, custom_data: bool) -> PackedFloat32Array:
    var floats := PackedFloat32Array()
    var stride := 20 if custom_data else 16
    floats.resize(items.size()*stride)
    for i in items.size():
        var item: Array = items[i]
        var t: Transform3D = item[0]
        var c: Color = item[1]
        var values := [t.basis.x.x,t.basis.y.x,t.basis.z.x,t.origin.x,
            t.basis.x.y,t.basis.y.y,t.basis.z.y,t.origin.y,
            t.basis.x.z,t.basis.y.z,t.basis.z.z,t.origin.z,c.r,c.g,c.b,c.a]
        if custom_data:
            var d: Color = item[2]
            values.append_array([d.r,d.g,d.b,d.a])
        for j in stride: floats[i*stride+j] = values[j]
    return floats

static func bind_feed_batch(view: MultiMeshInstance3D) -> bool:
    if not view.has_meta(FEED_BUFFER): return view.multimesh != null
    var data: PackedFloat32Array = view.get_meta(FEED_BUFFER)
    var custom_data: bool = view.get_meta(FEED_CUSTOM)
    var stride := 20 if custom_data else 16
    if data.is_empty() or data.size() % stride != 0: return false
    var multi := MultiMesh.new()
    multi.transform_format = MultiMesh.TRANSFORM_3D
    multi.use_colors = true
    multi.use_custom_data = custom_data
    multi.mesh = _mesh(view.get_meta(FEED_MATERIAL),view.get_meta(FEED_GLOW))
    @warning_ignore("integer_division")
    multi.instance_count = data.size()/stride
    multi.buffer = data
    view.multimesh = multi
    for marker in [FEED_BUFFER,FEED_MATERIAL,FEED_GLOW,FEED_CUSTOM]:
        view.remove_meta(marker)
    return true

static func build(parent: Node3D, items: Array, title: String, glow: bool = false, material: String = "flat") -> MultiMeshInstance3D:
    if items.is_empty():
        return null
    var mesh := _mesh(material,glow)
    var multi := MultiMesh.new()
    multi.transform_format = MultiMesh.TRANSFORM_3D
    multi.use_colors = true
    multi.use_custom_data = material=="asphalt" and items[0].size()>=3
    multi.mesh = mesh
    multi.instance_count = items.size()
    for i in items.size():
        multi.set_instance_transform(i,items[i][0])
        multi.set_instance_color(i,items[i][1])
        if multi.use_custom_data:
            multi.set_instance_custom_data(i,items[i][2])
    var view := MultiMeshInstance3D.new()
    view.name = title
    view.multimesh = multi
    if capture_feed_buffers:
        view.set_meta(FEED_BUFFER,_feed_buffer(items,multi.use_custom_data))
        view.set_meta(FEED_MATERIAL,material)
        view.set_meta(FEED_GLOW,glow)
        view.set_meta(FEED_CUSTOM,multi.use_custom_data)
    view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(view)
    return view

static func solid(parent: Node3D, center: Vector3, dimensions: Vector3, basis: Basis = Basis.IDENTITY) -> void:
    var collider := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = dimensions
    collider.shape = shape
    collider.transform = Transform3D(basis,center)
    parent.add_child(collider)
