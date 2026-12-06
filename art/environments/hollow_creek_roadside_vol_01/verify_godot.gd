extends SceneTree
## Run with --headless --path game --script ../art/environments/hollow_creek_roadside_vol_01/verify_godot.gd
## after an editor import of the game project.

const DIRECTORY := "res://assets/environments/hollow_creek_roadside_vol_01/"
var failures := 0
var triangle_total := 0
var terminal_seam: Array[Vector2]
var repeated_start: Array[Vector2]
var repeated_end: Array[Vector2]


func _initialize() -> void:
	call_deferred("_verify")


func _check(condition: bool, description: String) -> void:
	if not condition:
		push_error(description)
		failures += 1


func _vector(values: Array) -> Vector3:
	return Vector3(float(values[0]), float(values[1]), float(values[2]))


func _verify() -> void:
	var source := FileAccess.get_file_as_string(DIRECTORY + "manifest.json")
	var data: Variant = JSON.parse_string(source)
	if not (data is Dictionary):
		push_error("Missing or invalid batch manifest")
		quit(1)
		return
	_check(data.assets.size() == 13, "Expected 13 GLBs")
	for item: Dictionary in data.assets:
		_verify_asset(item)
	_check(terminal_seam.size() == 26 and terminal_seam == repeated_start
		and repeated_start == repeated_end, "Guardrail cross-sections must match at both seams")
	if failures == 0:
		print("PASS | %d imported asset scenes, %d triangles, textured opaque PBR materials, separate box collision, matched guardrail seams" % [data.assets.size(), triangle_total])
	else:
		push_error("%d asset verification failures" % failures)
	quit(0 if failures == 0 else 1)


func _verify_asset(item: Dictionary) -> void:
	var filename: String = item.filename
	var packed := load(DIRECTORY + item.scene) as PackedScene
	_check(packed != null, filename + " placement scene and GLB must load")
	if packed == null:
		return
	var instance := packed.instantiate() as Node3D
	root.add_child(instance)
	_check(instance.transform == Transform3D.IDENTITY, filename + " origin or axes changed")
	var visual := instance.get_node_or_null("Visual") as Node3D
	var collision := instance.get_node_or_null("Collision") as StaticBody3D
	_check(visual != null and collision != null, filename + " needs separate visual and collision nodes")
	if visual == null or collision == null:
		instance.free()
		return

	var mesh_nodes: Array[MeshInstance3D] = []
	if visual is MeshInstance3D:
		mesh_nodes.append(visual)
	for mesh_node in visual.find_children("*", "MeshInstance3D", true, false):
		mesh_nodes.append(mesh_node as MeshInstance3D)
	_check(mesh_nodes.size() == item.meshes.size(), filename + " mesh node count mismatch")
	var bounds := AABB()
	var asset_triangles := 0
	for mesh_node in mesh_nodes:
		var transformed: AABB = mesh_node.global_transform * mesh_node.get_aabb()
		bounds = transformed if bounds == AABB() else bounds.merge(transformed)
		_check(mesh_node.global_basis.is_equal_approx(Basis.IDENTITY), filename + " mesh axes changed")
		_check(mesh_node.mesh.get_surface_count() == 1, filename + " material batching changed")
		var surface := mesh_node.mesh.surface_get_arrays(0)
		var indices: PackedInt32Array = surface[Mesh.ARRAY_INDEX]
		asset_triangles += int(indices.size() / 3.0)
		_check(surface[Mesh.ARRAY_TEX_UV] is PackedVector2Array, filename + " is missing UVs")
		_check(surface[Mesh.ARRAY_TANGENT] is PackedFloat32Array, filename + " is missing tangents")
		_verify_material(mesh_node.get_active_material(0) as StandardMaterial3D, filename)
		if filename.begins_with("guardrail_"):
			var vertices: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
			if filename == "guardrail_terminal.glb":
				terminal_seam = _seam(vertices, 0.0)
			else:
				repeated_start = _seam(vertices, 0.0)
				repeated_end = _seam(vertices, 3.81)

	_check(bounds.position.distance_to(_vector(item.bounds_min_m)) < 0.002, filename + " minimum bounds mismatch")
	_check(bounds.end.distance_to(_vector(item.bounds_max_m)) < 0.002, filename + " maximum bounds mismatch")
	_check(absf(bounds.position.y) < 0.0001, filename + " is off grade")
	_check(asset_triangles == int(item.triangles), filename + " triangle count mismatch")
	triangle_total += asset_triangles
	_check(collision.get_child_count() == int(item.collision_shapes), filename + " collision count mismatch")

	for child in collision.get_children():
		var shape_node := child as CollisionShape3D
		_check(shape_node != null and shape_node.shape is BoxShape3D and not shape_node.disabled,
			filename + " must have enabled, separate box collision")
	if filename == "forge_timing_gantry.glb":
		var left := collision.get_node_or_null("FootingL") as CollisionShape3D
		var right := collision.get_node_or_null("FootingR") as CollisionShape3D
		_check(left != null and right != null, "Timing gantry must have two footing proxies")
		if left != null and right != null:
			var clearance: float = right.position.x - left.position.x - (left.shape.size.x + right.shape.size.x) * 0.5
			_check(is_equal_approx(clearance, 9.0), "Timing gantry footing clearance changed")
		for lane: String in ["TimingPodL", "TimingPodR"]:
			var pod := collision.get_node_or_null(lane) as CollisionShape3D
			_check(pod != null and pod.position.y - pod.shape.size.y * 0.5 >= 5.25, "Timing pod clearance changed")
	for socket: String in item.placement_points_m:
		var marker := instance.get_node_or_null("PlacementPoints/" + socket) as Marker3D
		_check(marker != null and marker.position.distance_to(_vector(item.placement_points_m[socket])) < 0.001,
			filename + " placement marker " + socket + " mismatch")
	print("%-36s %5d triangles | %2d proxies | %s" % [filename, asset_triangles, collision.get_child_count(), bounds.size])
	instance.free()


func _seam(vertices: PackedVector3Array, x: float) -> Array[Vector2]:
	var section: Array[Vector2] = []
	for p in vertices:
		if absf(p.x - x) > 0.0001:
			continue
		var yz := Vector2(p.y, p.z).snapped(Vector2(0.0001, 0.0001))
		if not section.has(yz):
			section.append(yz)
	section.sort()
	return section


func _verify_material(material: StandardMaterial3D, filename: String) -> void:
	_check(material != null, filename + " missing StandardMaterial3D")
	if material == null:
		return
	_check(material.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED, filename + " unexpectedly uses transparency")
	_check(material.normal_enabled and material.ao_enabled, filename + " PBR maps are disabled")
	_check(material.ao_texture_channel == BaseMaterial3D.TEXTURE_CHANNEL_RED
		and material.roughness_texture_channel == BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		and material.metallic_texture_channel == BaseMaterial3D.TEXTURE_CHANNEL_BLUE, filename + " ORM channel mismatch")
	var textures: Array[Texture2D] = [material.albedo_texture, material.normal_texture,
		material.ao_texture, material.roughness_texture, material.metallic_texture]
	for texture in textures:
		_check(texture != null and texture.get_width() >= 128 and texture.get_height() >= 128,
			filename + " missing or invalid imported texture")
