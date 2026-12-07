extends RefCounted
## Two serviceable stops, with separate silhouette and close-prop batches.
const B := preload("res://scripts/world/city_batch.gd")
const SHORE := preload("res://scripts/world/metro_shore.gd")
const GEO := preload("res://scripts/world/biome_plan.gd")
const NATURE := preload("res://scripts/world/library_landscape.gd")
const MARINA := "Elm East Marina"
const LOOKOUT := "North Elm Overlook"
const MARINA_POS := Vector2(-2325.,4035.)
const LOOKOUT_POS := Vector2(-2780.,4405.)
const DOCK := Vector2(-2433.,4087.)
const DOCK_END := Vector2(-2490.,4099.)
const WOOD := Color("#816c54")
const STEEL := Color("#4c5d58")
const PALE := Color("#d6ceb0")
const TEAL := Color("#3e6b64")
const RUST := Color("#9c583b")
const TARMAC := Color("#716b59")
const WATERLINE := SHORE.LEVEL + .42

static var float_mesh: CapsuleMesh
static var ring_mesh: TorusMesh
static var hull_mesh: ArrayMesh

static func is_site(title:String)->bool:
	return title in [MARINA,LOOKOUT]

static func site_footprints()->Array[Rect2]:
	return [
		Rect2(-2350.,4017.,53.,41.),
		Rect2(-2496.,4064.,129.,53.),
		Rect2(-2386.,4046.,57.,26.),
		Rect2(-2805.,4380.,54.,45.)
	]

static func terrain(metro:Node3D,p:Vector2)->Vector3:
	return Vector3(p.x,metro.land_source.ground_y(p),p.y)

static func tint(base:Color,n:int)->Color:
	return base.lightened(float(posmod(n*17,13))*.015).darkened(float(posmod(n*29,11))*.010)

static func segment(dst:Array,a:Vector3,b:Vector3,w:float,h:float,c:Color)->void:
	var f:=a.direction_to(b)
	var r:=Vector3.UP.cross(f).normalized()
	B.add(dst,(a+b)*.5,Vector3(w,h,a.distance_to(b)),c,Basis(r,f.cross(r),f))

static func placard(host:Node3D,rows:Array,p:Vector3,title:String,body:String,yaw:float,color:Color)->void:
	var b:=Basis(Vector3.UP,yaw)
	for x:float in [-2.03,2.03]:
		B.add(rows,p+b.x*x+Vector3.UP*1.22,Vector3(.13,2.47,.14),WOOD,b)
	B.add(rows,p+Vector3.UP*2.10,Vector3(4.50,1.14,.14),color,b)
	B.add(rows,p+Vector3.UP*2.73,Vector3(4.66,.14,.22),PALE,b)
	for j in 2:
		var label:=Label3D.new()
		label.text=[title,body][j]
		label.position=p+b.z*.088+Vector3.UP*(2.34 if j==0 else 1.95)
		label.rotation.y=yaw
		label.font_size=48
		label.pixel_size=.007 if j==0 else .004
		label.modulate=PALE
		label.outline_size=2
		host.add_child(label)

static func bench(parts:Array,p:Vector3,yaw:float)->void:
	var b:=Basis(Vector3.UP,yaw)
	for x:float in [-.93,.93]:
		B.add(parts,p+b.x*x+Vector3.UP*.24,Vector3(.11,.48,.58),STEEL,b)
		B.add(parts,p+b.x*x-b.z*.25+Vector3.UP*.53,Vector3(.10,1.07,.10),STEEL,b)
	for j in 3:
		B.add(parts,p+b.z*(j*.16-.18)+Vector3.UP*.47,Vector3(2.28,.065,.145),tint(WOOD,j),b)
		B.add(parts,p-b.z*.278+Vector3.UP*(.70+j*.115),Vector3(2.28,.09,.078),tint(WOOD,j+3),b)

static func turnout(parts:Array,metro:Node3D,p:Vector2,road_forward:Vector2)->Vector2:
	# The marked parking bays branch sideways off the final gravel run-in.
	var side:=Vector2(road_forward.y,-road_forward.x)
	var mid:=p+side*5.4
	var flat:=Basis(Vector3(side.x,0.,side.y),Vector3.UP,Vector3(road_forward.x,0.,road_forward.y))
	for j in 3:
		for i in 7:
			var q:=mid+side*(i-3.)*2.0+road_forward*(j-1.)*2.02
			var a:=terrain(metro,q)
			var h1:float=metro.land_source.ground_y(q+side)
			var h2:float=metro.land_source.ground_y(q+road_forward)
			var b:=Basis(Quaternion(Vector3.UP,Vector3((a.y-h1)*side.x+(a.y-h2)*road_forward.x,1.,(a.y-h1)*side.y+(a.y-h2)*road_forward.y).normalized()))*flat
			B.add(parts,a+Vector3.UP*.075,Vector3(2.02,.08,2.05),tint(TARMAC,i+j),b)
	for i in 4:
		for j in 3:
			var q:=mid+side*(i-1.5)*4.0+road_forward*(j-1.)*1.35
			B.add(parts,terrain(metro,q)+Vector3.UP*.126,Vector3(.09,.028,.94),PALE,flat)
	return mid

static func footpath(parts:Array,metro:Node3D,a:Vector2,b:Vector2)->void:
	var length:=a.distance_to(b)
	var count:=ceili(length/1.15)
	var f:=a.direction_to(b)
	var side:=Vector2(f.y,-f.x)
	for j in count:
		var p:=a.lerp(b,(j+.5)/count)
		var x:=a.lerp(b,float(j)/count)
		var y:=a.lerp(b,float(j+1)/count)
		var first:=terrain(metro,x)+Vector3.UP*.18
		var last:=terrain(metro,y)+Vector3.UP*.18
		segment(parts,first,last,2.36,.13,tint(WOOD,j))
		if j%5==0:
			B.add(parts,terrain(metro,p+side*1.12)+Vector3.UP*.52,Vector3(.15,1.05,.15),tint(STEEL,j))

static func bollard(parts:Array,p:Vector3)->void:
	B.add(parts,p+Vector3.UP*.33,Vector3(.16,.66,.17),STEEL)
	B.add(parts,p+Vector3.UP*.64,Vector3(.225,.118,.225),PALE)

static func fit_mount(host:Node3D,label:String,mesh:Mesh,trans:Array[Transform3D],colors:Array[Color])->void:
	if trans.is_empty(): return
	var multi:=MultiMesh.new()
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.use_colors=true
	multi.mesh=mesh
	multi.instance_count=trans.size()
	for i in trans.size():
		multi.set_instance_transform(i,trans[i])
		multi.set_instance_color(i,colors[i])
	var node:=MultiMeshInstance3D.new()
	node.name=label
	node.multimesh=multi
	node.visibility_range_end=290.
	node.visibility_range_end_margin=24.
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(node)

static func add_quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,color:Color)->void:
	for p in [a,b,c,a,c,d]:
		st.set_color(color)
		st.add_vertex(p)

static func boat_hull()->ArrayMesh:
	if hull_mesh!=null: return hull_mesh
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var section:=[Vector2(.84,-2.40),Vector2(.97,-1.72),Vector2(.95,.87),Vector2(.74,1.76),Vector2(.10,2.58)]
	for i in range(1,section.size()):
		var a:Vector2=section[i-1]
		var b:Vector2=section[i]
		for side:float in [-1.,1.]:
			var p0:=Vector3(side*a.x*.49,-.34,a.y*.93)
			var p1:=Vector3(side*b.x*.49,-.29,b.y*.93)
			var q0:=Vector3(side*a.x,.16,a.y)
			var q1:=Vector3(side*b.x,.22,b.y)
			var trim0:=q0+Vector3.UP*.095
			var trim1:=q1+Vector3.UP*.095
			add_quad(st,p0,p1,q1,q0,Color("#ece2cd"))
			add_quad(st,q0,q1,trim1,trim0,Color("#bda778"))
		add_quad(st,Vector3(-a.x,.23,a.y),Vector3(a.x,.23,a.y),Vector3(b.x,.29,b.y),Vector3(-b.x,.29,b.y),Color("#d9ccb0"))
	add_quad(st,Vector3(-.44,-.35,-2.26),Vector3(.44,-.35,-2.26),Vector3(.84,.24,-2.40),Vector3(-.84,.24,-2.40),Color("#d9c6ab"))
	st.generate_normals()
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.roughness=.67
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	st.set_material(m)
	hull_mesh=st.commit()
	return hull_mesh

static func moored_boats(host:Node3D,close:Array,a:Vector3,b:Vector3)->void:
	var f:=a.direction_to(b)
	var s:=Vector3.UP.cross(f)
	var bodies:Array[Transform3D]=[]
	var colors:Array[Color]=[]
	for i in 3:
		var side:float=-1. if i==1 else 1.
		var p:=a.lerp(b,[.42,.52,.79][i])+s*side*6.10+Vector3.DOWN*.37
		# Boats point out of their berths, not along the walkway.
		var bow:=s*side
		var basis:=Basis(Vector3.UP.cross(bow),Vector3.UP,bow)
		var size:float=[1.,.77,1.18][i]
		bodies.append(Transform3D(basis.scaled_local(Vector3.ONE*size),p))
		colors.append([Color("#839d97"),Color("#a06a55"),Color("#e3dbc4")][i])
		B.add(close,p+Vector3.UP*(.26*size),Vector3(1.39,.12,2.71)*size,Color("#62574a"),basis)
		for z:float in [-1.2,-.24]:
			B.add(close,p+Vector3.UP*.42*size+bow*z*size,Vector3(1.42,.18,.28)*size,WOOD,basis)
		B.add(close,p-bow*2.41*size+Vector3.UP*.18,Vector3(.42,.52,.38)*size,STEEL,basis)
		if i==2:
			B.add(close,p+bow*.55+Vector3.UP*.63,Vector3(1.45,.71,1.46),PALE,basis)
			B.add(close,p+bow*1.23+Vector3.UP*.82,Vector3(1.33,.33,.065),Color("#536b70"),basis)
			B.add(close,p+bow*.49+Vector3.UP*1.04,Vector3(1.53,.13,1.58),TEAL,basis)
		var tie:=p-s*side*2.22-bow*.48+Vector3.UP*.28
		segment(close,p-bow*.48+Vector3.UP*.26,tie,.028,.028,PALE.darkened(.23))
	fit_mount(host,"Moored marina boats",boat_hull(),bodies,colors)

static func dock(host:Node3D,medium:Array,close:Array,metro:Node3D)->void:
	var a:=Vector3(DOCK.x,WATERLINE,DOCK.y)
	var b:=Vector3(DOCK_END.x,WATERLINE,DOCK_END.y)
	var f:=a.direction_to(b)
	var s:=Vector3.UP.cross(f)
	var wood_basis:=Basis(s,Vector3.UP,f)
	segment(medium,a,b,3.7,.32,WOOD)
	for i in 32:
		var p:=a.lerp(b,(i+.5)/32.)
		B.add(close,p+Vector3.UP*.175,Vector3(3.69,.06,1.68),tint(WOOD,i),wood_basis)
	for at:float in [.35,.61,.86]:
		var p:=a.lerp(b,at)
		for side:float in [-1.,1.]:
			var end:=p+s*side*10.75
			segment(medium,p+s*side*1.65,end,1.68,.31,WOOD)
			B.add(close,end+Vector3.UP*.28,Vector3(.37,.14,.17),STEEL,wood_basis)
			bollard(close,end)
	var posts:Array[Transform3D]=[]
	var colors:Array[Color]=[]
	var buoys:Array[Transform3D]=[]
	var buoy_colors:Array[Color]=[]
	if ring_mesh==null:
		var mat:=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.roughness=.94
		ring_mesh=TorusMesh.new()
		ring_mesh.inner_radius=.26
		ring_mesh.outer_radius=.50
		ring_mesh.rings=12
		ring_mesh.ring_segments=7
		ring_mesh.material=mat
		float_mesh=CapsuleMesh.new()
		float_mesh.radius=.34
		float_mesh.height=.88
		float_mesh.radial_segments=9
		float_mesh.rings=3
		float_mesh.material=mat
	for j in 7:
		var p:=a.lerp(b,(j+.65)/7.6)
		for d:float in [-1.,1.]:
			var side:=p+s*d*1.93
			var bed:Vector3=terrain(metro,Vector2(side.x,side.z))
			var h:=maxf(.72,side.y+.59-bed.y)
			B.add(medium,Vector3(side.x,bed.y+h*.5,side.z),Vector3(.21,h,.21),STEEL,wood_basis)
			posts.append(Transform3D(Basis(f,PI/2.),side+Vector3.DOWN*.20))
			colors.append(Color("#383835"))
			if j%2==0:
				buoys.append(Transform3D(Basis.IDENTITY,p+s*d*(14.0+j*.46)+Vector3.DOWN*.18))
				buoy_colors.append(PALE if j%4==0 else RUST)
	fit_mount(host,"Rubber dock fenders",ring_mesh,posts,colors)
	fit_mount(host,"Channel marker floats",float_mesh,buoys,buoy_colors)
	moored_boats(host,close,a,b)
	var body:=StaticBody3D.new()
	body.name="Floating dock deck"
	body.position=a.lerp(b,.5)
	body.basis=wood_basis
	host.add_child(body)
	var shape:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(3.7,.33,a.distance_to(b))
	shape.shape=box
	body.add_child(shape)
	var ramp:=Vector3(-2378.,0.,4068.)
	ramp.y=terrain(metro,Vector2(ramp.x,ramp.z)).y+.28
	segment(medium,ramp,a,2.45,.20,WOOD)
	for side:float in [-1.,1.]:
		segment(close,ramp+s*side*1.17+Vector3.UP*.76,a+s*side*1.17+Vector3.UP*.76,.12,.11,STEEL)

static func main_structure(rows:Array,close:Array,at:Vector3,forward:Vector2,paint:Color,marina:bool)->void:
	var yaw:=atan2(forward.x,forward.y)
	var b:=Basis(Vector3.UP,yaw)
	var span:=Vector3(13.6,3.1,7.1) if marina else Vector3(8.6,2.8,5.4)
	var roof:=Vector3(span.x+.74,.24,span.z+.45)
	if marina:
		B.add(rows,at+Vector3.UP*1.51,span,Color("#988975"),b)
	else:
		for dx:float in [-3.72,3.72]:
			for dz:float in [-2.06,2.06]:
				B.add(rows,at+b.x*dx+b.z*dz+Vector3.UP*1.18,Vector3(.24,2.7,.24),WOOD,b)
		B.add(rows,at+Vector3.UP*.04,Vector3(span.x,.25,span.z),WOOD,b)
	for side:float in [-1.,1.]:
		var pitch:=Basis(b.z,side*.27)*b
		B.add(rows,at+b.x*side*(roof.x*.247)+Vector3.UP*(span.y+.55),Vector3(roof.x*.525,roof.y,roof.z),paint,pitch)
	if marina:
		var face:=at+b.z*(span.z*.501)
		for j in 3:
			var door:=face+b.x*(j-1.)*3.5
			B.add(rows,door+Vector3.UP*1.17,Vector3(2.71,2.22,.07),STEEL,b)
			for i in 6:
				B.add(close,door+Vector3.UP*(.35+i*.341)+b.z*.034,Vector3(2.68,.028,.044),PALE.darkened(.34),b)
		B.add(rows,at-b.x*4.65+b.z*4.1+Vector3.UP*2.76,Vector3(3.65,.14,2.1),paint,b)
	else:
		bench(close,at-b.z*1.54+Vector3.UP*.16,yaw)
		bench(close,at+b.z*.65+Vector3.UP*.16,yaw+PI)

static func edge_detail(host:Node3D,metro:Node3D,at:Vector2,is_marina:bool)->void:
	var plants:Dictionary={}
	var rng:=RandomNumberGenerator.new()
	rng.seed=400836 if is_marina else 252540
	var spots:=PackedVector2Array()
	for j in 150:
		if spots.size()>=22: break
		var p:=at+Vector2(rng.randf_range(-41.,39.),rng.randf_range(-34.,42.))
		var h:=terrain(metro,p).y
		if h<SHORE.LEVEL+.13 or p.distance_to(at)<15. or metro.clearance(p)<13.: continue
		if is_marina and (p.y>4052. or p.y<4038. and absf(p.x-at.x)<16.): continue
		if not is_marina and p.y>4384. and p.y<4420. and absf(p.x-at.x)<24.: continue
		var blocked:=false
		for q in spots:
			if p.distance_squared_to(q)<12.: blocked=true;break
		if blocked: continue
		var ids:=["shore-sedge","soft-rush","bracken-fern","limestone-creek-shelves"] if is_marina else ["bracken-fern","alpine-granite","little-bluestem","prairie-sumac"]
		NATURE.place(plants,ids[j%ids.size()],Vector3(p.x,h-.06,p.y),rng.randf_range(0.,TAU),Vector3.ONE*rng.randf_range(.62,1.24))
		spots.append(p)
	var layer:=Node3D.new()
	layer.name="Waterfront planting pockets"
	host.add_child(layer)
	NATURE.mount(layer,plants)
	for node:Node in layer.get_children():
		if node is MultiMeshInstance3D: node.visibility_range_end=245.
	host.set_meta("elm_close_plants",spots.size())

static func mount(host:Node3D,metro:Node3D,lane:Dictionary,far:=false)->void:
	var is_marina:bool=lane.name==MARINA
	var at:Vector2=lane.site
	var points:PackedVector2Array=lane.line
	var finish:=points[-1]
	var f:=finish.direction_to(at)
	var base:=terrain(metro,at)
	var med:Array=[]
	var close:Array=[]
	main_structure(med,close,base,-f,TEAL if is_marina else RUST,is_marina)
	if far:
		if is_marina:
			segment(med,Vector3(DOCK.x,WATERLINE,DOCK.y),Vector3(DOCK_END.x,WATERLINE,DOCK_END.y),3.7,.31,WOOD)
		B.build(host,med,"Elm waterfront distant silhouette",false,"masonry")
		return
	var park:=turnout(med,metro,finish,f)
	var side:=Vector2(f.y,-f.x)
	var yaw:=atan2(-f.x,-f.y)
	var sign_at:=finish-side*5.5
	placard(host,close,terrain(metro,sign_at),lane.name.to_upper(),"SERVICE / FLOATING DOCK" if is_marina else "PICNIC / LAKE VIEW",yaw,TEAL if is_marina else RUST)
	for i in 4:
		bollard(close,terrain(metro,park+f*3.8+side*(i-1.5)*4.0))
	if is_marina:
		footpath(med,metro,at+Vector2(-8.,1.),Vector2(-2352.,4047.))
		footpath(med,metro,Vector2(-2352.,4047.),Vector2(-2377.,4060.))
		footpath(med,metro,Vector2(-2377.,4060.),Vector2(-2378.,4068.))
		dock(host,med,close,metro)
		bench(close,terrain(metro,Vector2(-2374.,4065.)),PI*.5)
		var solid:=StaticBody3D.new()
		solid.name="Marina service shed collider"
		host.add_child(solid)
		var shape:=CollisionShape3D.new()
		var box:=BoxShape3D.new()
		box.size=Vector3(13.6,3.1,7.1)
		shape.shape=box
		shape.transform=Transform3D(Basis(Vector3.UP,yaw),base+Vector3.UP*1.51)
		solid.add_child(shape)
	else:
		var vista:=at+Vector2(0.,-16.)
		footpath(med,metro,at+Vector2(0.,-4.),vista)
		for j in 3:
			bench(close,terrain(metro,vista+Vector2((j-1.)*6.7,-4.1)),PI)
		for j in 9:
			var p:=vista+Vector2((j-4.)*2.6,-8.8)
			var a:=terrain(metro,p)+Vector3.UP*.82
			bollard(close,a-Vector3.UP*.58)
			if j<8:
				var b:=terrain(metro,p+Vector2(2.6,0.))+Vector3.UP*.82
				segment(close,a,b,.12,.13,WOOD)
	var bulk:=B.build(host,med,"Elm waterfront structures",false,"masonry")
	if bulk!=null: bulk.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var small:=B.build(host,close,"Elm waterfront small fittings",false,"cast")
	if small!=null:
		small.visibility_range_end=340.
		small.visibility_range_end_margin=24.
		small.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	edge_detail(host,metro,at,is_marina)
	host.set_meta("elm_waterfront_site",lane.name)
	host.set_meta("elm_parking",park)
	host.set_meta("elm_close_parts",close.size())
