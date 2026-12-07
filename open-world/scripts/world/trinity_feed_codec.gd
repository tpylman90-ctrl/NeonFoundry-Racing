extends RefCounted
## Worker threads only read plain data. All rendering/physics resources are
## created below on the main thread when a page is admitted to a build slice.
const B := preload("res://scripts/world/city_batch.gd")
const VERGE := preload("res://scripts/world/metro_verges.gd")
const V45 := preload("res://scripts/world/v45_art.gd")
const YARDS := preload("res://scripts/world/metro_yards.gd")
const ACCESS := preload("res://scripts/world/rural_access.gd")

static func encode(node: Node3D) -> Dictionary:
	var p := {"name":"" if String(node.name).begins_with("@") else String(node.name),"transform":node.transform}
	if node is StaticBody3D:
		p["kind"] = "body"
		p["layer"] = node.collision_layer
		p["mask"] = node.collision_mask
		var boxes: Array = []
		for child: Node in node.get_children():
			if child is not CollisionShape3D or child.shape is not BoxShape3D: return {}
			boxes.append([child.transform,child.shape.size,child.disabled])
		p["boxes"] = boxes
		return p
	if node is not GeometryInstance3D or node.get_child_count() != 0: return {}
	p["range"] = Vector4(node.visibility_range_begin,node.visibility_range_end,node.visibility_range_begin_margin,node.visibility_range_end_margin)
	p["cull"] = node.cast_shadow
	p["layers"] = node.layers
	if node is MultiMeshInstance3D:
		if not node.has_meta(B.FEED_BUFFER) or node.multimesh == null: return {}
		p["kind"] = "batch"
		p["buffer"] = node.get_meta(B.FEED_BUFFER)
		p["material"] = node.get_meta(B.FEED_MATERIAL)
		p["glow"] = node.get_meta(B.FEED_GLOW)
		p["custom"] = node.get_meta(B.FEED_CUSTOM)
		return p
	if node is not MeshInstance3D: return {}
	var mesh: Mesh = node.mesh
	if mesh is ArrayMesh:
		if node.name not in ["Metro highway ribbons","Aged asphalt from Surface Library",
			"Metro sidewalks and shoulders","Neighborhood lawns","Rural access lanes"]: return {}
		p["kind"] = "mesh"
		# Use Godot's own stored packed surface representation, rather than
		# unpacking/repacking normals and tangents (which would quantize twice).
		var surfaces: Array = mesh.get("_surfaces")
		for surface: Dictionary in surfaces:
			surface.erase("material")
		p["surfaces"] = surfaces
		return p
	if mesh is SphereMesh and mesh.material is StandardMaterial3D:
		p["kind"] = "sphere"
		p["shape"] = [mesh.radius,mesh.height,mesh.radial_segments,mesh.rings]
		p["styl"] = [mesh.material.albedo_color,mesh.material.metallic,mesh.material.roughness]
		return p
	return {}

static func mount(p: Dictionary) -> Node3D:
	var node: Node3D
	match p.kind:
		"body":
			var body := StaticBody3D.new()
			body.collision_layer = p.layer
			body.collision_mask = p.mask
			for box: Array in p.boxes:
				var collider := CollisionShape3D.new()
				var shape := BoxShape3D.new()
				shape.size = box[1]
				collider.shape = shape
				collider.transform = box[0]
				collider.disabled = box[2]
				body.add_child(collider)
			node = body
		"batch":
			var batch := MultiMeshInstance3D.new()
			batch.set_meta(B.FEED_BUFFER,p.buffer)
			batch.set_meta(B.FEED_MATERIAL,p.material)
			batch.set_meta(B.FEED_GLOW,p.glow)
			batch.set_meta(B.FEED_CUSTOM,p.custom)
			if not B.bind_feed_batch(batch):
				batch.free()
				return null
			node = batch
		"mesh":
			var assembled := ArrayMesh.new()
			var material := _material(p.name)
			assembled.set("_surfaces",p.surfaces)
			for i in assembled.get_surface_count():
				assembled.surface_set_material(i,material)
			var view := MeshInstance3D.new()
			view.mesh = assembled
			node = view
		"sphere":
			var sphere := SphereMesh.new()
			sphere.radius=p.shape[0]
			sphere.height=p.shape[1]
			sphere.radial_segments=p.shape[2]
			sphere.rings=p.shape[3]
			var material := StandardMaterial3D.new()
			material.albedo_color=p.styl[0]
			material.metallic=p.styl[1]
			material.roughness=p.styl[2]
			sphere.material=material
			var view := MeshInstance3D.new()
			view.mesh = sphere
			node = view
		_: return null
	# Automatically generated names are not legal for assignment. add_child()
	# generates a new one, as for the procedural equivalent.
	if not String(p.name).is_empty(): node.name = p.name
	node.transform = p.transform
	if node is GeometryInstance3D:
		node.visibility_range_begin=p.range.x
		node.visibility_range_end=p.range.y
		node.visibility_range_begin_margin=p.range.z
		node.visibility_range_end_margin=p.range.w
		node.cast_shadow=p.cull
		node.layers=p.layers
	return node

static func _material(mesh_name: String) -> Material:
	match mesh_name:
		"Metro highway ribbons": return B.material_for("asphalt")
		"Aged asphalt from Surface Library": return V45.road_material()
		"Metro sidewalks and shoulders": return VERGE.surface()
		"Neighborhood lawns": return YARDS.material()
		"Rural access lanes": return ACCESS.surface_material()
	return null
