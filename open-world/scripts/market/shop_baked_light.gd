extends RefCounted
const BAKE_MAT := preload("res://assets/interiors/lighting/baked_fixture.gdshader")
const ATLAS := {
    "craft":preload("res://assets/interiors/lighting/craft.png"),
    "upgrade":preload("res://assets/interiors/lighting/upgrade.png"),
    "paint":preload("res://assets/interiors/lighting/paint.png"),
    "decor":preload("res://assets/interiors/lighting/decor.png")
}

static func _translate(source: Material, atlas: Texture2D) -> Material:
    if source is ShaderMaterial:
        var surface := source.duplicate() as ShaderMaterial
        surface.set_shader_parameter("shop_irradiance",atlas)
        return surface
    var stock := source as StandardMaterial3D
    if not stock or stock.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED:
        return source
    var fixture := ShaderMaterial.new()
    fixture.shader=BAKE_MAT
    fixture.set_shader_parameter("shop_irradiance",atlas)
    fixture.set_shader_parameter("dye",stock.albedo_color)
    fixture.set_shader_parameter("instance_dye",stock.vertex_color_use_as_albedo)
    fixture.set_shader_parameter("metal_fraction",stock.metallic)
    fixture.set_shader_parameter("rough_value",stock.roughness)
    fixture.set_shader_parameter("has_diffuse",stock.albedo_texture!=null)
    if stock.albedo_texture:
        fixture.set_shader_parameter("diffuse_map",stock.albedo_texture)
    if stock.emission_enabled:
        fixture.set_shader_parameter("lamp_tint",stock.emission)
        fixture.set_shader_parameter("lamp_strength",stock.emission_energy_multiplier)
    return fixture

static func apply(room: Node3D, id: String) -> void:
    var atlas: Texture2D=ATLAS[id]
    var cache := {}
    for node in room.find_children("*","GeometryInstance3D",true,false):
        if node.get_meta("keep_showroom_material",false): continue
        if node is MultiMeshInstance3D and node.multimesh and node.multimesh.mesh:
            var source: Material=node.material_override
            if source==null:
                source=node.multimesh.mesh.surface_get_material(0)
            if source!=null:
                if not cache.has(source):
                    cache[source]=_translate(source,atlas)
                node.material_override=cache[source]
        elif node is MeshInstance3D and node.mesh:
            for i in node.mesh.get_surface_count():
                var source: Material=node.get_active_material(i)
                if source==null:
                    continue
                if node.get_meta("keep_showroom_alpha",false) and source is BaseMaterial3D \
                    and source.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED:
                    continue
                if not cache.has(source):
                    cache[source]=_translate(source,atlas)
                node.set_surface_override_material(i,cache[source])
