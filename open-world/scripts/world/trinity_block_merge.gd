extends RefCounted
## Offline merge of existing building boxes. A single MeshInstance per tile,
## with the original materials kept as surfaces for a controlled street A/B.
const B := preload("res://scripts/world/city_batch.gd")
const NAMES := ["Metro shells","Metro opaque glazing"]
const NAME := "Trinity merged block"

static func replaces(page: Dictionary) -> bool:
	return page.get("kind","")=="batch" and String(page.get("name","")) in NAMES

static func record(pages: Array[Dictionary], origin: Vector3) -> Dictionary:
	var box := BoxMesh.new()
	var source: Array = box.get_mesh_arrays()
	var unit_vertices: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
	var unit_normals: PackedVector3Array = source[Mesh.ARRAY_NORMAL]
	var unit_uv: PackedVector2Array = source[Mesh.ARRAY_TEX_UV]
	var unit_indices: PackedInt32Array = source[Mesh.ARRAY_INDEX]
	var mesh := ArrayMesh.new()
	var materials: Array[String] = []
	var triangles := 0
	var boxes := 0
	for page: Dictionary in pages:
		if not replaces(page): continue
		var raw: PackedFloat32Array = page.buffer
		# These two stock families use the transform and color layout only.
		if page.custom or raw.is_empty() or raw.size()%16!=0: return {}
		var vertices := PackedVector3Array()
		var normals := PackedVector3Array()
		var uv := PackedVector2Array()
		var colors := PackedColorArray()
		var indices := PackedInt32Array()
		for i in range(0,raw.size(),16):
			var basis := Basis(Vector3(raw[i],raw[i+4],raw[i+8]),Vector3(raw[i+1],raw[i+5],raw[i+9]),Vector3(raw[i+2],raw[i+6],raw[i+10]))
			var t: Transform3D = page.transform*Transform3D(basis,Vector3(raw[i+3],raw[i+7],raw[i+11]))
			var normal_basis := t.basis.inverse().transposed()
			var color := Color(raw[i+12],raw[i+13],raw[i+14],raw[i+15])
			var base := vertices.size()
			for j in unit_vertices.size():
				vertices.append(t*unit_vertices[j]-origin)
				normals.append((normal_basis*unit_normals[j]).normalized())
				uv.append(unit_uv[j])
				colors.append(color)
			for index: int in unit_indices: indices.append(index+base)
			boxes += 1
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=vertices
		arrays[Mesh.ARRAY_NORMAL]=normals
		arrays[Mesh.ARRAY_TEX_UV]=uv
		arrays[Mesh.ARRAY_COLOR]=colors
		arrays[Mesh.ARRAY_INDEX]=indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		materials.append(page.material)
		triangles+=indices.size()/3
	if materials.size()<2: return {}
	return {"surfaces":mesh.get("_surfaces"),"materials":materials,"origin":origin,
		"triangles":triangles,"boxes":boxes,"original_visual_nodes":materials.size()}

static func mount(page: Dictionary) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	mesh.set("_surfaces",page.surfaces)
	if mesh.get_surface_count()!=page.materials.size(): return null
	for i in mesh.get_surface_count():
		mesh.surface_set_material(i,B.material_for(page.materials[i]))
	var node := MeshInstance3D.new()
	node.name=NAME
	node.position=page.origin
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.mesh=mesh
	node.set_meta("block_triangles",page.triangles)
	return node
