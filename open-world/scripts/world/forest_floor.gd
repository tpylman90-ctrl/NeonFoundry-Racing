extends RefCounted
## Pocket ecology for the woodland tiles. Mounts at most nine shared mesh
## batches per tile. Tall stems are real geometry, with no alpha overdraw.
const GEO := preload("res://scripts/world/biome_plan.gd")
const METRO := preload("res://scripts/world/metro_plan.gd")
const ACCESS := preload("res://scripts/world/rural_access.gd")
const SHORE := preload("res://scripts/world/metro_shore.gd")
const FAMILY := ["Bramble","Dogwood scrub","Tall fescue","Little bluestem","Mossy outcrops","Moss cushions","Weathered snags","Split fallen timber","Rotting stumps"]
const LIMIT := 162
const VIEW := [192.,192.,158.,158.,211.,122.,262.,211.,184.]
static var mats: Dictionary={}
static var meshes: Dictionary={}

static func ground_tint(p: Vector2, original: Color, road: float) -> Color:
	if road<9. or GEO.field_at(p,3.)>=0: return original
	var woodland := GEO.forest(p)
	if woodland<.38: return original
	var pocket := sin(p.x*.115+p.y*.061)*.56+cos(p.x*.058-p.y*.159)*.44
	var loam := Color("#544735")
	var moss := Color("#657342")
	var tone := loam.lerp(moss,smoothstep(-.46,.64,pocket))
	return original.lerp(tone,.64*smoothstep(.38,.83,woodland)*smoothstep(9.,23.,road))

static func _safe(p:Vector2, metro:Node3D, paths:Array, reserves:Array, radius:float) -> bool:
	if METRO.water(p) or SHORE.distance(p)<7. or GEO.field_at(p,radius+2.)>=0:
		return false
	if metro.clearance(p)<radius+5. or metro.land_source.road_clearance(p)<radius+5.:
		return false
	if ACCESS.nearest(p,paths)<radius+4.: return false
	for rect: Rect2 in reserves:
		if rect.grow(radius+1.6).has_point(p): return false
	return true

static func mount(host:Node3D, metro:Node3D, key:Vector2i, bounds:Rect2, lanes:Array, footprints:Array, pacer:Node=null) -> void:
	if not GEO.forest_intersects(bounds): return
	var plots:Array[Rect2]=[]
	for rect:Rect2 in footprints:
		if rect.grow(8.).intersects(bounds): plots.append(rect)
	for site:Dictionary in metro.landmark_cells.get(key,[]):
		plots.append(site.rect)
	for park:Dictionary in METRO.TRAILER_PARKS:
		if park.bounds.grow(10.).intersects(bounds): plots.append(park.bounds)
	var paths:Array[Dictionary]=[]
	for path:Dictionary in lanes:
		if path.bounds.grow(10.).intersects(bounds): paths.append(path)
	var inner:=bounds.grow(-7.)
	var rng:=RandomNumberGenerator.new()
	rng.seed=112462+key.x*64391+key.y*38749
	var canopy:Array=host.get_meta("biome_sites",[])
	var coverage:Array[Vector2]=[]
	var batches:Dictionary={}
	var sample_grid:Dictionary={}
	# Sample the same triangulation as the landscape, memoizing only grid
	# corners reached by the pockets. No additional terrain generation.
	var sample:=func(p:Vector2)->float:
		if not sample_grid.has(p): sample_grid[p]=metro.land_source.ground_y(p)
		return sample_grid[p]
	var floor_at:=func(p:Vector2)->float:
		for domain:Rect2 in METRO.DOMAINS:
			var clip:=bounds.intersection(domain)
			if clip.has_point(p):
				return ACCESS.visual_floor(p,clip,Vector2.ONE*metro._terrain_grid(clip,16),sample)
		return metro.land_source.ground_y(p)-.105
	var lodged:=0
	var placed:=0
	# Alternate openings, the margins of tree stands, and a few decaying
	# trunks. Jitter a spatial grid rather than carpeting the whole floor.
	for i in 81:
		if placed>=LIMIT: break
		if pacer!=null and pacer.due(): await pacer.next_slice
		var idx:=posmod(i*35,81)
		var p0:=inner.position+inner.size*(Vector2(idx%9,int(idx/9))+Vector2(rng.randf_range(.09,.91),rng.randf_range(.09,.91)))/9.
		var wood:=GEO.forest(p0)
		if wood<.31 or rng.randf()>wood*.82: continue
		if not _safe(p0,metro,paths,plots,2.3): continue
		var macro:=sin(p0.x*.059+p0.y*.042)+cos(p0.y*.054-p0.x*.04)
		var mode:=0 if macro<-.28 else (1 if macro<.66 else 2)
		var yaw:=rng.randf_range(0.,TAU)
		# In shaded hollows, shrubs cluster alongside covered rock. Open
		# patches get swaths of taller grass; storm gaps collect deadwood.
		var pattern:Array=[[4,5,5,0,1,2,5],[2,3,2,3,0,2,4],[0,1,3,4,2,5,3]][mode]
		var put_snag:=mode==2 and lodged<6 and i%3!=0
		if put_snag:
			pattern=([6,7,8,5,1,3] if i%2==0 else [7,4,2,5,0,3])
			lodged+=1
		var stretch:=rng.randf_range(1.05,1.42)
		for j in pattern.size():
			if placed>=LIMIT: break
			var kind:int=pattern[j]
			var a:=yaw+j*2.39996
			var t:=sqrt(float(j))*(3.25 if mode==1 else 2.4)
			var p:=p0+Vector2(cos(a)*t*stretch,sin(a)*t/stretch)
			var size:=rng.randf_range(.73,1.55)
			if kind in [2,3,5]: size*=rng.randf_range(1.2,1.85)
			if kind in [0,1]: size*=1.28
			var avoid:=size*1.8 if kind in [4,7] else size*.83
			if not inner.has_point(p) or not _safe(p,metro,paths,plots,avoid): continue
			var overlaps:=false
			for q:Vector2 in coverage:
				if q.distance_squared_to(p)<1.3*size: overlaps=true;break
			for q:Vector2 in canopy:
				if q.distance_squared_to(p)<(12. if kind==6 else 1.8): overlaps=true;break
			if overlaps: continue
			coverage.append(p)
			var y:float=floor_at.call(p)
			var turn:=rng.randf_range(-PI,PI)
			var basis:=Basis(Vector3.UP,turn)
			if kind==7:
				var end:=Vector2(basis.x.x,basis.x.z)*size*2.
				var dy:float=(floor_at.call(p+end)-floor_at.call(p-end))/(4.*size)
				basis=basis*Basis(Vector3.BACK,clampf(atan(dy),-.35,.35))
			basis=basis.scaled_local(Vector3(size,size*rng.randf_range(.84,1.16),size*rng.randf_range(.84,1.18)))
			if not batches.has(kind): batches[kind]=[]
			var shade:=Color("#a8aa98").lerp(Color("#fff8d8"),rng.randf_range(.19,1.))
			batches[kind].append([Transform3D(basis,Vector3(p.x,y-.04,p.y)),shade])
			placed+=1
	if placed==0: return
	var folder:=Node3D.new()
	folder.name="Woodland floor pockets"
	host.add_child(folder)
	var counts:=PackedInt32Array();counts.resize(FAMILY.size())
	for id:int in batches:
		var rows:Array=batches[id]
		counts[id]=rows.size()
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.use_colors=true
		batch.mesh=_mesh(id)
		batch.instance_count=rows.size()
		for j in rows.size():
			batch.set_instance_transform(j,rows[j][0])
			batch.set_instance_color(j,rows[j][1])
		var view:=MultiMeshInstance3D.new()
		view.name=FAMILY[id]
		view.multimesh=batch
		view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		view.visibility_range_end=VIEW[id]
		view.visibility_range_end_margin=17.
		folder.add_child(view)
	host.set_meta("forest_floor_counts",counts)
	host.set_meta("forest_floor_sites",coverage)

static func _material(id:int)->StandardMaterial3D:
	var key:=1 if id>=6 else 0
	if not mats.has(key):
		var mat:=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.vertex_color_is_srgb=true
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mat.roughness=.97
		mat.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
		if key==1: mat.albedo_texture=preload("res://assets/city/landscape/bark.jpg")
		mats[key]=mat
	return mats[key]

static func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,ca:Color,cb:Color,cc:Color)->void:
	var n:=(c-a).cross(b-a).normalized()
	if n.length_squared()<.01: return
	for row:Array in [[a,ca],[b,cb],[c,cc]]:
		var p:Vector3=row[0]
		st.set_uv(Vector2(p.x*.82+p.z*.79,p.y*.53+p.x*.22))
		st.set_normal(n)
		st.set_color(row[1])
		st.add_vertex(p)

static func _wood(st:SurfaceTool,a:Vector3,b:Vector3,w:float,tip:float,tone:Color,cut:=false)->void:
	var axis:=(b-a).normalized()
	var tangent:=(Vector3.RIGHT if absf(axis.dot(Vector3.RIGHT))<.91 else Vector3.FORWARD).cross(axis).normalized()
	var side:=axis.cross(tangent)
	for i in 7:
		var phi:=TAU*i/7.
		var theta:=TAU*(i+1)/7.
		var v:=tangent*cos(phi)+side*sin(phi)
		var u:=tangent*cos(theta)+side*sin(theta)
		var aa:=a+v*w
		var ab:=a+u*w
		var jag:=(.13*sin(i*2.4) if cut else .0)*axis
		var bb:=b+v*tip+jag
		var ba:=b+u*tip+jag
		var dark:=tone.darkened(.20+.13*sin(i*2.))
		_tri(st,aa,ab,bb,dark,tone,dark)
		_tri(st,ab,ba,bb,tone,tone,dark)
		if cut:
			_tri(st,bb,ba,b+axis*.064,Color("#b59061"),Color("#a78a5e"),Color("#e1c898"))

static func _blade(st:SurfaceTool,base:Vector3,dir:Vector3,width:float,height:float,reach:float,tone:Color)->void:
	var flat:=Vector3(-dir.z,0.,dir.x)*width
	var mid:=base+dir*reach*.46+Vector3.UP*height*.63
	var top:=base+dir*reach+Vector3.UP*height
	_tri(st,base-flat*.45,mid-flat,mid+flat,tone.darkened(.46),tone,tone.lightened(.09))
	_tri(st,base-flat*.45,mid+flat,base+flat*.45,tone.darkened(.46),tone.lightened(.09),tone.darkened(.35))
	_tri(st,mid-flat,top,mid+flat,tone,tone.lightened(.24),tone.lightened(.09))

static func _mound(st:SurfaceTool,rng:RandomNumberGenerator,origin:Vector3,r:float,rise:float,moss_only:bool)->void:
	var low:Array[Vector3]=[];var waist:Array[Vector3]=[];var top:Array[Vector3]=[]
	var peat:=Color("#57553c") if moss_only else Color("#59594b")
	var lichen:=Color("#7e883e") if moss_only else Color("#7b8847")
	var center:=origin+Vector3(-r*.18,rise,-r*.12)
	for i in 9:
		var ang:=TAU*i/9.
		var spawn:=Vector3(cos(ang),.0,sin(ang))*r*rng.randf_range(.73,1.10)
		low.append(origin+spawn+Vector3.DOWN*.09)
		waist.append(origin+spawn*.95+Vector3.UP*rise*rng.randf_range(.28,.67))
		top.append(origin+spawn*.66+Vector3.UP*rise*rng.randf_range(.76,1.03))
	for i in 9:
		var j:=(i+1)%9
		var rim:=lichen.lerp(peat,rng.randf_range(.06,.44))
		var shoulder:=rim.lerp(peat,.54 if moss_only else .82)
		_tri(st,low[i],low[j],waist[i],peat.darkened(.42),peat.darkened(.35),shoulder)
		_tri(st,low[j],waist[j],waist[i],peat,shoulder,shoulder)
		_tri(st,waist[i],waist[j],top[i],shoulder,shoulder,rim)
		_tri(st,waist[j],top[j],top[i],shoulder,rim,rim)
		_tri(st,top[i],top[j],center,rim,rim,lichen.lightened(.08))

static func _mesh(id:int)->ArrayMesh:
	if meshes.has(id): return meshes[id]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(_material(id))
	var rng:=RandomNumberGenerator.new()
	rng.seed=572446+id*6317
	var bark:=Color("#ac9376")
	match id:
		0,1:
			var green:=Color("#466440") if id==0 else Color("#647640")
			for i in 8:
				var az:=TAU*i/8.+rng.randf_range(-.3,.3)
				var d:=Vector3(cos(az),0.,sin(az))
				var start:=d*rng.randf_range(.03,.18)
				var top:=d*rng.randf_range(.45,1.0)+Vector3.UP*rng.randf_range(.6,1.24)
				_wood(st,start,top,.022,.005,Color("#604d37"))
				for j in 7:
					var tip:=start.lerp(top,rng.randf_range(.40,1.))
					var yaw:=az+j*2.39
					var dir:=Vector3(cos(yaw),.0,sin(yaw))
					_blade(st,tip,dir,rng.randf_range(.085,.18),rng.randf_range(.16,.49),rng.randf_range(.23,.58),green.lightened(rng.randf_range(.02,.21)))
		2,3:
			var grass:=Color("#547047") if id==2 else Color("#8f884d")
			for i in 34:
				var yaw:=rng.randf_range(0.,TAU)
				var dir:=Vector3(cos(yaw),0.,sin(yaw))
				var base:=dir*rng.randf_range(.05,.88)
				var h:=rng.randf_range(.39,1.09)
				_blade(st,base,dir,rng.randf_range(.021,.057),h,rng.randf_range(.22,.54),grass.lightened(rng.randf_range(0.,.25)))
				if id==3 and i%5==0:
					_blade(st,base+Vector3.UP*.24,dir,.028,h+.06,.3,Color("#b8a36a"))
		4,5:
			var cushion:=id==5
			for i in (4 if cushion else 3):
				var scale:=1. if i==0 else rng.randf_range(.36,.73)
				var loc:=Vector3.ZERO if i==0 else Vector3(rng.randf_range(-1.3,1.3),-.03,rng.randf_range(-1.3,1.3))
				_mound(st,rng,loc,scale*(.96 if cushion else 1.14),scale*(.16 if cushion else .91),cushion)
		6:
			var knee:=Vector3(.26,2.24,.18)
			var top:=Vector3(.07,5.7,-.29)
			_wood(st,Vector3.ZERO,knee,.29,.21,bark)
			_wood(st,knee,top,.21,.084,bark,true)
			_wood(st,knee,knee+Vector3(-1.64,1.33,.64),.132,.027,bark,true)
			_wood(st,knee+Vector3(-.43,.39,.19),knee+Vector3(-1.1,2.25,.79),.072,.013,bark,true)
			_wood(st,knee.lerp(top,.53),knee.lerp(top,.53)+Vector3(1.5,.72,-.45),.071,.023,bark,true)
			for i in 5:
				var a:=TAU*i/5.
				_wood(st,Vector3(0,.64,0),Vector3(cos(a)*.61,.025,sin(a)*.61),.132,.02,bark.darkened(.26))
		7:
			var start:=Vector3(-1.96,.31,.06)
			var bend:=Vector3(.16,.28,-.068)
			var end:=Vector3(2.09,.23,.28)
			_wood(st,bend,start,.27,.33,bark,true)
			_wood(st,bend,end,.27,.17,bark.darkened(.09),true)
			_wood(st,bend,Vector3(.53,.92,.81),.13,.046,bark,true)
			_wood(st,Vector3(-.8,.31,.0),Vector3(-1.22,.52,-1.07),.086,.024,bark,true)
		8:
			_wood(st,Vector3.ZERO,Vector3(-.08,.73,.05),.38,.29,bark,true)
			for i in 5:
				var a:=TAU*i/5.
				_wood(st,Vector3(0,.35,0),Vector3(cos(a)*.78,.02,sin(a)*.78),.15,.022,bark.darkened(.25))
	var mesh:=st.commit()
	meshes[id]=mesh
	return mesh
