extends RefCounted
const GEO := preload("res://scripts/world/biome_plan.gd")
const NATURE := preload("res://scripts/world/library_landscape.gd")
const ACCESS := preload("res://scripts/world/rural_access.gd")
const OLD_SHORE := preload("res://scripts/world/metro_shore.gd")
const METRO := preload("res://scripts/world/metro_plan.gd")
const KITS := [["post-oak","live-oak","ponderosa-pine"],["honey-mesquite","desert-yucca","stratified-sandstone"],["shore-sedge","river-birch"]]
const MAX_PROPS := 32

static func water_color(p: Vector2,d: float)->Color:
	var ocean := smoothstep(1300.,1960.,p.x) if p.y>GEO.coast_z(p.x)-24. else 0.
	var deep := Color("#315e54").lerp(Color("#185477"),ocean)
	if GEO.MARSH.has_point(p): return Color("#34473a").lerp(Color("#66725a"),smoothstep(-25.,6.,d))
	var shoal := Color("#65816c").lerp(Color("#65acac"),ocean)
	var tint := deep.lerp(shoal,smoothstep(-56.,8.,d))
	if ocean>.2:
		var breakers := pow(.5+.5*cos(d*.47+sin(p.x*.05)*.7),10.)*(1.-smoothstep(2.,26.,absf(d+8.)))
		tint=tint.lerp(Color("#e5e2bd"),breakers*.58*ocean)
	return tint

static func water_area(rect: Rect2, offshore := false)->Array:
	var v:=PackedVector3Array()
	var n:=PackedVector3Array()
	var col:=PackedColorArray()
	var idx:=PackedInt32Array()
	if not offshore and not GEO.UPPER.intersects(rect) and not GEO.COAST.intersects(rect) and not GEO.MARSH.intersects(rect): return [v,n,idx,col]
	var cells:Vector2i=Vector2i((rect.size/(11. if not offshore else 74.)).ceil())
	var dd:=PackedFloat32Array()
	for z in cells.y+1:
		for x in cells.x+1:
			var p:=rect.position+rect.size*Vector2(float(x)/cells.x,float(z)/cells.y)
			var d:=GEO.water_gap(p) if not offshore else -190.0
			dd.append(d)
			v.append(Vector3(p.x,GEO.SEA+.009,p.y))
			n.append(Vector3.UP)
			col.append(water_color(p,d))
	for z in cells.y:
		for x in cells.x:
			var a:=z*(cells.x+1)+x
			var b:=a+cells.x+1
			if minf(minf(dd[a],dd[a+1]),minf(dd[b],dd[b+1]))>15.: continue
			idx.append_array([a,a+1,b,a+1,b+1,b])
	return [v,n,idx,col]

static func populate(host:Node3D,metro:Node3D,k:Vector2i,bounds:Rect2,lanes:Array,footprints:Array,older:Dictionary)->void:
	var p0:=bounds.get_center()
	var marsh:=GEO.MARSH.intersects(bounds)
	var fringe:=GEO.UPPER.intersects(bounds) or GEO.COAST.intersects(bounds) or marsh
	var forest_edge:=GEO.forest_intersects(bounds)
	var desert:=GEO.desert(p0)
	if not fringe and not forest_edge and desert<.08: return
	var rng:=RandomNumberGenerator.new()
	rng.seed=812688+10147*k.x+37871*k.y
	var group:Dictionary={}
	var taken:Array[Vector2]=[]
	var species:Array=KITS[1] if desert>.22 else (KITS[2] if fringe else KITS[0])
	var grove := species==KITS[0]
	var cap := 112 if grove else MAX_PROPS
	for j in (324 if grove else 240):
		if taken.size()>=cap: break
		var p:=bounds.position+Vector2(rng.randf_range(6.,bounds.size.x-6.),rng.randf_range(6.,bounds.size.y-6.))
		if grove:
			# Jittered lattice, not uniform random. Groups interlock at the canopy
			# while trunk spacing remains readable when viewed from underneath.
			var step:=bounds.size/18.
			var cell:=posmod(j*137,324)
			p=bounds.position+step*(Vector2(cell%18,int(cell/18))+
				Vector2(rng.randf_range(.28,.72),rng.randf_range(.28,.72)))
		var woodland:=GEO.forest(p)
		var dunes:=GEO.desert(p)
		var bank:=GEO.water_gap(p)
		var habitat:=woodland if species==KITS[0] else (dunes if species==KITS[1] else (1.0-smoothstep(21.,115.,bank)))
		if marsh and GEO.MARSH.has_point(p):
			habitat=1.0-smoothstep(18.,56.,GEO.marsh_gap(p))
		if habitat<.14 or rng.randf()>habitat*(1. if grove else .75): continue
		var patchwork:=sin(p.x*.081+p.y*.028)+cos(p.y*.080-p.x*.041)
		if grove and patchwork<lerpf(-.27,-1.65,habitat): continue
		if not METRO.in_metro(p) or p.x < METRO.WEST or p.x > METRO.EAST or p.y > METRO.NORTH or p.y<155.: continue
		if OLD_SHORE.distance(p)<13. or bank<8. or GEO.HOMES_RESERVE.has_point(p) or GEO.field_at(p,5.)>=0: continue
		if metro.clearance(p)<18. or metro.land_source.road_clearance(p)<17. or ACCESS.nearest(p,lanes)<8.: continue
		var collision:=false
		for f:Rect2 in footprints:
			if f.grow(7.).has_point(p): collision=true;break
		if collision: continue
		for site in metro.landmark_cells.get(k,[]):
			if site.rect.grow(6.).has_point(p): collision=true;break
		if collision: continue
		for park in METRO.TRAILER_PARKS:
			if park.bounds.grow(16.).has_point(p): collision=true;break
		if collision: continue
		for id:String in older:
			for tr:Transform3D in older[id]:
				if p.distance_squared_to(Vector2(tr.origin.x,tr.origin.z))<42.: collision=true;break
			if collision: break
		if collision: continue
		for q:Vector2 in taken:
			if p.distance_squared_to(q)<(50. if species==KITS[0] else 22.): collision=true;break
		if collision: continue
		var size:=rng.randf_range(.75,1.48)
		var model_index:=int(rng.randi()%species.size())
		var asset:String=species[model_index]
		if species==KITS[0] and model_index==2 and posmod(k.x+k.y,4)==0:
			asset="blue-spruce"
		elif species==KITS[1] and model_index==0 and posmod(k.y,2)==0:
			asset="joshua-tree"
		elif species==KITS[1] and model_index==1 and posmod(k.y,3)==0:
			asset="prickly-pear"
		elif species==KITS[2] and model_index==1 and p0.x<1500.:
			asset="weeping-willow"
		if marsh and GEO.MARSH.has_point(p):
			asset=["shore-sedge","cattail-stand","river-birch","soft-rush","weeping-willow"][int(rng.randi()%5)]
			size*=.77 if asset in ["shore-sedge","cattail-stand","soft-rush"] else 1.18
		elif forest_edge and species==KITS[0] and rng.randf()<.08:
			asset=["bracken-fern","alpine-granite","ponderosa-pine"][int(rng.randi()%3)]
		if grove: size*=rng.randf_range(.81,1.25)
		var h:float=metro.visual_ground(p,bounds)
		NATURE.place(group,asset,Vector3(p.x,h-.10,p.y),rng.randf_range(0.,TAU),Vector3(size,size*rng.randf_range(.89,1.14),size))
		taken.append(p)
	if not taken.is_empty():
		var folder:=Node3D.new()
		folder.name="New biome habitat"
		host.add_child(folder)
		NATURE.mount(folder,group)
		if grove:
			for batch: Node in folder.get_children():
				if batch is MultiMeshInstance3D: batch.visibility_range_end=402.
		host.set_meta("biome_sites",taken)

static var canopy_mesh: SphereMesh
static func distant_canopy(host:Node3D, metro:Node3D, bounds:Rect2)->void:
	if not GEO.forest_intersects(bounds) and not GEO.MARSH.intersects(bounds): return
	var center := bounds.get_center()
	var k := Vector2i((center/256.).floor())
	var rng := RandomNumberGenerator.new()
	rng.seed=871819+k.x*2789+k.y*9137
	var crowns: Array[Transform3D]=[]
	var colors: Array[Color]=[]
	for j in 130:
		var p := bounds.position+Vector2(rng.randf_range(5.,bounds.size.x-5.),rng.randf_range(5.,bounds.size.y-5.))
		var woods:=GEO.forest(p)
		var swamp:=GEO.marsh_gap(p)
		if woods<.40 and (swamp<8. or swamp>46.): continue
		if rng.randf()>maxf(woods,.38) or METRO.water(p) or metro.clearance(p)<23.: continue
		if metro.land_source.road_clearance(p)<17. or GEO.field_at(p,5.)>=0: continue
		var sp := rng.randf_range(2.7,6.7)
		var up := rng.randf_range(4.4,8.1) if woods>.4 else rng.randf_range(2.7,4.1)
		var h: float=metro.land_source.ground_y(p)+up*.69
		crowns.append(Transform3D(Basis(Vector3.UP,rng.randf_range(0.,TAU)).scaled_local(Vector3(sp,up,sp*.87)),Vector3(p.x-center.x,h,p.y-center.y)))
		colors.append(Color("#394e34").lerp(Color("#68784b"),rng.randf()))
		if crowns.size()>=72: break
	if crowns.is_empty(): return
	if canopy_mesh==null:
		canopy_mesh=SphereMesh.new()
		canopy_mesh.radial_segments=7
		canopy_mesh.rings=3
		canopy_mesh.radius=.9
		canopy_mesh.height=1.9
		var mat:=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.roughness=.96
		canopy_mesh.material=mat
	var multi:=MultiMesh.new()
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.use_colors=true
	multi.mesh=canopy_mesh
	multi.instance_count=crowns.size()
	for j in crowns.size():
		multi.set_instance_transform(j,crowns[j])
		multi.set_instance_color(j,colors[j])
	var view:=MultiMeshInstance3D.new()
	view.name="Distant woodland canopy"
	view.position=Vector3(center.x,0.,center.y)
	view.multimesh=multi
	view.visibility_range_begin=382.
	view.visibility_range_begin_margin=26.
	view.visibility_range_end=1430.
	view.visibility_range_end_margin=45.
	view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(view)

static var deadwood_mesh: CylinderMesh
static func understory(host:Node3D, metro:Node3D, k:Vector2i, bounds:Rect2, lanes:Array, footprints:Array)->void:
	var west:=GEO.forest_intersects(bounds)
	var wet:=GEO.MARSH.intersects(bounds)
	if not west and not wet: return
	var rng:=RandomNumberGenerator.new()
	rng.seed=495711+k.x*10229+k.y*7069
	var instances:Dictionary={}
	var fallen:Array[Transform3D]=[]
	var points:Array[Vector2]=[]
	var sites:Array=metro.scenic_arrivals.get(k,[])
	for j in 175:
		if points.size()>=44: break
		var p:=bounds.position+Vector2(rng.randf_range(5.,bounds.size.x-5.),rng.randf_range(5.,bounds.size.y-5.))
		var marsh:=GEO.marsh_gap(p)
		var woods:=GEO.forest(p)
		if woods<.52 and (marsh<2. or marsh>31.): continue
		if METRO.water(p) or metro.clearance(p)<8. or metro.land_source.road_clearance(p)<8. or ACCESS.nearest(p,lanes)<7.: continue
		if GEO.field_at(p,6.)>=0: continue
		var occupied:=false
		for lot:Rect2 in footprints:
			if lot.grow(3.).has_point(p): occupied=true; break
		for site:Dictionary in sites:
			if p.distance_to(site.site)<23.: occupied=true; break
		if occupied: continue
		for q:Vector2 in points:
			if p.distance_squared_to(q)<12.: occupied=true; break
		if occupied: continue
		var h:float=metro.visual_ground(p,bounds)
		var yaw:=rng.randf_range(0.,TAU)
		var size:=rng.randf_range(.43,.96)
		if j%9==0 and woods>.72 and fallen.size()<5:
			var b:=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,PI*.5)
			fallen.append(Transform3D(b.scaled_local(Vector3(size*.69,rng.randf_range(2.7,6.5),size*.72)),Vector3(p.x,h+.22,p.y)))
		else:
			var asset:String=["cattail-stand","soft-rush","limestone-creek-shelves"][j%3] if marsh<31. else ["bracken-fern","bracken-fern","prairie-limestone-boulder","little-bluestem"][j%4]
			NATURE.place(instances,asset,Vector3(p.x,h-.03,p.y),yaw,Vector3.ONE*size)
		points.append(p)
	if points.is_empty(): return
	var group:=Node3D.new()
	group.name="Close forest floor and marsh banks"
	host.add_child(group)
	NATURE.mount(group,instances)
	for view:Node in group.get_children():
		if view is MultiMeshInstance3D:
			view.visibility_range_end=170.
			view.visibility_range_end_margin=20.
	if not fallen.is_empty():
		if deadwood_mesh==null:
			deadwood_mesh=CylinderMesh.new()
			deadwood_mesh.radial_segments=7
			deadwood_mesh.rings=0
			deadwood_mesh.top_radius=.25
			deadwood_mesh.bottom_radius=.36
			deadwood_mesh.height=1.
			var mat:=StandardMaterial3D.new()
			mat.albedo_texture=preload("res://assets/city/landscape/bark.jpg")
			mat.albedo_color=Color("#80705c")
			mat.roughness=.97
			deadwood_mesh.material=mat
		var multi:=MultiMesh.new()
		multi.transform_format=MultiMesh.TRANSFORM_3D
		multi.mesh=deadwood_mesh
		multi.instance_count=fallen.size()
		for j in fallen.size(): multi.set_instance_transform(j,fallen[j])
		var logs:=MultiMeshInstance3D.new()
		logs.name="Fallen timber"
		logs.multimesh=multi
		logs.visibility_range_end=170.
		logs.visibility_range_end_margin=20.
		logs.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.add_child(logs)
	host.set_meta("understory_sites",points)
