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
	if not offshore and not GEO.UPPER.intersects(rect) and not GEO.COAST.intersects(rect): return [v,n,idx,col]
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
	var fringe:=GEO.UPPER.intersects(bounds) or GEO.COAST.intersects(bounds)
	var desert:=GEO.desert(p0)
	var woods:=GEO.forest(p0)
	if not fringe and woods<.045 and desert<.08: return
	var rng:=RandomNumberGenerator.new()
	rng.seed=812688+10147*k.x+37871*k.y
	var group:Dictionary={}
	var taken:Array[Vector2]=[]
	var species:Array=KITS[1] if desert>.22 else (KITS[2] if fringe else KITS[0])
	for j in 240:
		if taken.size()>=MAX_PROPS: break
		var p:=bounds.position+Vector2(rng.randf_range(6.,bounds.size.x-6.),rng.randf_range(6.,bounds.size.y-6.))
		var woodland:=GEO.forest(p)
		var dunes:=GEO.desert(p)
		var bank:=GEO.water_gap(p)
		var habitat:=woodland if species==KITS[0] else (dunes if species==KITS[1] else (1.0-smoothstep(21.,115.,bank)))
		if habitat<.17 or rng.randf()>habitat*.75: continue
		var patchwork:=sin(p.x*.081+p.y*.028)+cos(p.y*.080-p.x*.041)
		if species==KITS[0] and patchwork<-.54: continue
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
		if species==KITS[0]: size*=rng.randf_range(1.08,1.56)
		var h:float=metro.visual_ground(p,bounds)
		NATURE.place(group,asset,Vector3(p.x,h-.10,p.y),rng.randf_range(0.,TAU),Vector3(size,size*rng.randf_range(.89,1.14),size))
		taken.append(p)
	if not taken.is_empty():
		var folder:=Node3D.new()
		folder.name="New biome habitat"
		host.add_child(folder)
		NATURE.mount(folder,group)
		host.set_meta("biome_sites",taken)
