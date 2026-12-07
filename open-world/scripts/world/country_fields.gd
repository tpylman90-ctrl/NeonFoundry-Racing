extends RefCounted
## Original NFR crops. All rows in a tile share one mesh; bales share one
## detailed model. No per-stalk nodes, shadows, collision, or texture atlas.
const GEO := preload("res://scripts/world/biome_plan.gd")
const P := preload("res://scripts/world/metro_plan.gd")
const SHORE := preload("res://scripts/world/metro_shore.gd")
const ACCESS := preload("res://scripts/world/rural_access.gd")
static var crop_mat: StandardMaterial3D
static var bale_mesh: ArrayMesh
static var corn_mesh: ArrayMesh

static func _allowed(p: Vector2, metro: Node3D, lanes: Array, lots: Array, buffer: float) -> bool:
	if P.water(p) or SHORE.distance(p)<13.:
		return false
	if metro.clearance(p)<buffer+5. or metro.land_source.road_clearance(p)<buffer+5. or ACCESS.nearest(p,lanes)<buffer+3.:
		return false
	for lot: Rect2 in lots:
		if lot.grow(buffer+2.).has_point(p): return false
	return true

static func mount(host: Node3D, metro: Node3D, bounds: Rect2, lanes: Array, lots: Array, pacer: Node = null) -> void:
	var contiguous: Array[Dictionary] = []
	for lane: Dictionary in lanes:
		if lane.bounds.grow(14.).intersects(bounds): contiguous.append(lane)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var colors := PackedColorArray()
	var bales: Array[Transform3D] = []
	var corn: Array[Transform3D] = []
	var samples: Array[Vector2] = []
	var totals := Vector2i.ZERO
	for f in GEO.FIELDS.size():
		var field: Rect2 = GEO.FIELDS[f].grow(-6.)
		var area := field.intersection(bounds.grow(-.025))
		if not area.has_area(): continue
		var hay := f in GEO.HAY_FIELDS
		var axis := int(f%4==1 or f%4==2)
		var cross := 1-axis
		var gap := 7.8 if hay else 3.4
		var row_index := ceili((area.position[cross]-field.position[cross])/gap)
		var side := Vector2.RIGHT if cross==0 else Vector2.DOWN
		var rng := RandomNumberGenerator.new()
		rng.seed=77537+f*23251+roundi(bounds.position.x*7.+bounds.position.y*12.)
		while field.position[cross]+row_index*gap<area.end[cross]:
			if pacer!=null and pacer.due(): await pacer.next_slice
			var p := area.position
			p[cross]=field.position[cross]+row_index*gap
			var width := rng.randf_range(.64,.95) if hay else rng.randf_range(.85,1.14)
			var height := rng.randf_range(.19,.30) if hay else rng.randf_range(1.55,2.03)
			var previous := false
			var tail := -1
			var n:=maxi(1,ceili(area.size[axis]/(9. if hay else 7.5)))
			for j in n+1:
				p[axis]=lerpf(area.position[axis],area.end[axis],float(j)/float(n))
				if not _allowed(p,metro,contiguous,lots,width+3.8):
					previous=false
					continue
				var h: float = metro.visual_ground(p,bounds)
				var bump := height*rng.randf_range(.78,1.16)
				var tone := (Color("#98824d").lerp(Color("#cbac65"),rng.randf()) if hay
					else Color("#516134").lerp(Color("#839c46"),rng.randf()))
				var top := tone.lightened(.11 if hay else .045)
				# A ribbed, asymmetric crown catches light from the chase cam.
				var A:=p-side*width
				var C:=p+side*width
				var current:=vertices.size()
				vertices.append_array([Vector3(A.x,h+.018,A.y),Vector3(p.x,h+bump,p.y),Vector3(C.x,h+.018,C.y)])
				normals.append_array([Vector3(-side.x,.7,-side.y).normalized(),Vector3.UP,Vector3(side.x,.7,side.y).normalized()])
				colors.append_array([tone.darkened(.36),top,tone.darkened(.24)])
				if previous:
					for e in 2:
						var a:=tail+e
						var b:=current+e
						if axis==0: indices.append_array([a,b,a+1,a+1,b,b+1])
						else: indices.append_array([a,a+1,b,a+1,b+1,b])
					totals[int(hay)]+=1
					samples.append(p)
					if not hay and corn.size()<300 and rng.randf()<.54:
						# Blade silhouette above the cheaper continuous rows. Keep
						# this geometry for low flight and the roadside view only.
						var spread:=rng.randf_range(-.52,.52)
						var s:=rng.randf_range(.78,1.18)
						var origin:=p+side*spread
						var twist:=Basis(Vector3.UP,rng.randf_range(-.7,.7)+(PI*.5 if axis==0 else 0.))
						corn.append(Transform3D(twist.scaled_local(Vector3(s,s,s)),
							Vector3(origin.x,h+maxf(.05,bump*.42),origin.y)))
					if hay and row_index%3==0 and rng.randf()<.11 and bales.size()<24:
						var loc:=p+side*2.4
						if area.has_point(loc) and _allowed(loc,metro,contiguous,lots,2.):
							var floor: float=metro.visual_ground(loc,bounds)
							var s:=rng.randf_range(.8,1.05)
							var turn:=Basis(Vector3.UP,(PI*.5 if axis==0 else 0.)+rng.randf_range(-.23,.23))
							bales.append(Transform3D(turn.scaled_local(Vector3(s,s,s)),Vector3(loc.x,floor+s*.66,loc.y)))
				previous=true
				tail=current
			row_index+=1
	if not indices.is_empty():
		if crop_mat==null:
			crop_mat=StandardMaterial3D.new()
			crop_mat.vertex_color_use_as_albedo=true
			crop_mat.vertex_color_is_srgb=true
			crop_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
			crop_mat.roughness=.99
			crop_mat.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
		var arr:=[]; arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX]=vertices
		arr[Mesh.ARRAY_NORMAL]=normals
		arr[Mesh.ARRAY_COLOR]=colors
		arr[Mesh.ARRAY_INDEX]=indices
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
		mesh.surface_set_material(0,crop_mat)
		var rows:=MeshInstance3D.new()
		rows.name="Corn rows and cut hay windrows"
		rows.mesh=mesh
		rows.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rows.visibility_range_end=620.
		rows.visibility_range_end_margin=32.
		host.add_child(rows)
		host.set_meta("crop_counts",totals)
		host.set_meta("crop_samples",samples)
	if not corn.is_empty():
		_batch(host,"Corn leaves and tassels",_corn(),corn,190.)
	if not bales.is_empty():
		_batch(host,"Rolled hay bales",_bale(),bales,320.)
		host.set_meta("hay_rolls",bales.size())

static func _batch(host: Node3D, label: String, mesh: Mesh, items: Array[Transform3D], distance: float) -> void:
	var batch := MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=mesh
	batch.instance_count=items.size()
	for i in items.size(): batch.set_instance_transform(i,items[i])
	var view := MultiMeshInstance3D.new()
	view.name=label
	view.multimesh=batch
	view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.visibility_range_end=distance
	host.add_child(view)

static func _corn() -> Mesh:
	if corn_mesh!=null: return corn_mesh
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(crop_mat)
	for i in 4:
		var h:=float(i)*.235+.29
		var side:=-1. if i%2==0 else 1.
		var crease:=Vector3(side*.41,h+.25,.08*side)
		var tip:=Vector3(side*(.89-float(i)*.11),h-.038,side*.045)
		var pale:=Color("#94ad52").darkened(.07*float(i%2))
		for a:Vector3 in [Vector3(0.,h,0.), crease+Vector3(0,-.075,.19),tip,tip,crease-Vector3(0,.095,.17),Vector3(0.,h,0.)]:
			surface.set_color(pale if a.z>0. else pale.darkened(.24))
			surface.set_normal(Vector3(.18*side,.82,.38).normalized())
			surface.add_vertex(a)
	for j in 3:
		var dir:=Vector3(cos(TAU*j/3.),0.,sin(TAU*j/3.))
		for a: Vector3 in [Vector3(0,.34,0)+dir*.027,Vector3(0,1.415,0)+dir*.085,Vector3(0,1.29,0)-dir*.068]:
			surface.set_color(Color("#c8aa63") if a.y>1.28 else Color("#61723b"))
			surface.set_normal(Vector3.UP)
			surface.add_vertex(a)
	corn_mesh=surface.commit()
	return corn_mesh

static func _bale() -> Mesh:
	if bale_mesh!=null: return bale_mesh
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(crop_mat)
	var rings := [Vector2(-.64,.04),Vector2(-.64,.22),Vector2(-.64,.41),Vector2(-.64,.59),Vector2(-.52,.69),Vector2(.52,.69),Vector2(.64,.59),Vector2(.64,.41),Vector2(.64,.22),Vector2(.64,.04)]
	for j in rings.size()-1:
		for k in 16:
			for corner: Vector2i in [Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),Vector2i(0,1),Vector2i(1,0),Vector2i(1,1)]:
				var r: Vector2=rings[j+corner.x]
				var idx:=k+corner.y
				var phi:=TAU*idx/16.
				var n:=Vector3(0.,cos(phi),sin(phi))
				surface.set_color(Color("#987748").lerp(Color("#dcb972"),.27+.66*absf(sin(float(j+corner.x)*1.97+float(idx%16)*.45))))
				surface.set_normal((n+Vector3(signf(r.x)*(.8-r.y)*2.2,0.,0.)).normalized())
				surface.add_vertex(n*r.y+Vector3(r.x,0.,0.))
	bale_mesh=surface.commit()
	return bale_mesh
