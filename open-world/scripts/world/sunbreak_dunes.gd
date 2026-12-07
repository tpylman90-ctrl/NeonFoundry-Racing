extends RefCounted
## Art pass confined to the existing walk. Do not move the road or trailhead.
const PLANTS := preload("res://scripts/world/landscape_assets.gd")
const B := preload("res://scripts/world/city_batch.gd")
const METRO := preload("res://scripts/world/metro_plan.gd")
const PATCH := Rect2(2450,4700,166,136)
const DRIFT := Color("#9d8e76")
const OXIDE := Color("#827663")
const TIMBER := Color("#8f755a")
const TEAL := Color("#567678")
const DUNE_GOLD := Color("#cbb088")

static func relief(p: Vector2, clearance: float) -> float:
	if clearance<11. or not PATCH.has_point(p) or METRO.water(p): return 0.
	var d:=p-Vector2(2533.,4768.)
	var envelope:=(1.-smoothstep(.52,1.,(d/Vector2(83.,68.)).length()))*smoothstep(11.,33.,clearance)
	envelope*=smoothstep(15.,35.,p.distance_to(Vector2(2476.45,4764.)))
	var north:=exp(-Vector2((d.x-6.-d.y*.19)/43.,(d.y-28.)/16.).length_squared())
	var south:=exp(-Vector2((d.x+14.+d.y*.13)/41.,(d.y+26.)/17.).length_squared())
	var swale:=exp(-Vector2((d.x+10.)/29.,(d.y-3.)/13.).length_squared())
	var ripple:=.54*sin(d.y*.23+d.x*.063)*sin(d.x*.16)
	return envelope*(north*8.3+south*6.2-swale*1.35+ripple)

static func shade(p:Vector2, clearance:float, color:Color) -> Color:
	if not PATCH.has_point(p) or clearance<11.:return color
	var d:=p-Vector2(2533.,4768.)
	var e:=(1.-smoothstep(.53,1.,(d/Vector2(83.,68.)).length()))*smoothstep(11.,33.,clearance)
	var sand:=smoothstep(-.25,.73,sin(d.y*.095+d.x*.077)+.46*cos(d.x*.151))
	return color.lerp(Color("#969168").lerp(DUNE_GOLD,sand),e*.74)

static func _y(metro: Node3D, p: Vector2) -> float:
	return metro.visual_ground(p,Rect2(Vector2(metro._key(p))*256.,Vector2.ONE*256.))

static func _p(metro: Node3D, q: Vector2, up := 0.) -> Vector3:
	return Vector3(q.x,_y(metro,q)+up,q.y)

static func _available(metro: Node3D, q: Vector2, route: PackedVector2Array, gap: float) -> bool:
	if METRO.water(q) or metro.clearance(q)<4.0: return false
	var sq := gap*gap
	for i in range(1,route.size()):
		if Geometry2D.get_closest_point_to_segment(q,route[i-1],route[i]).distance_squared_to(q)<sq: return false
	return true

static func _rod(out: Array, a: Vector3, b: Vector3, thick: float, tint: Color) -> void:
	var f := a.direction_to(b)
	var s := Vector3.UP.cross(f).normalized()
	if s.is_zero_approx():s=Vector3.RIGHT
	B.add(out,a.lerp(b,.5),Vector3(thick,thick,a.distance_to(b)),tint,Basis(s,f.cross(s),f))

static func _flag(host:Node3D, p:Vector3, forward:Vector2, title:String, color:Color) -> void:
	var label:=Label3D.new()
	label.text=title
	label.position=p
	label.rotation.y=atan2(forward.x,forward.y)
	label.pixel_size=.0049
	label.font_size=44
	label.modulate=color
	label.outline_size=3
	label.outline_modulate=Color("#34423c")
	label.visibility_range_end=62.
	host.add_child(label)

static func _spit(mesh:SurfaceTool, at:Vector3, color:Color) -> void:
	mesh.set_color(color)
	mesh.add_vertex(at)

static func _tuft(mesh:SurfaceTool, origin:Vector3, rng:RandomNumberGenerator, type:int, h:float) -> void:
	var tint:Color=[Color("#879157"),Color("#a5a372"),Color("#768b7c"),Color("#7f9277")][type]
	for j in 7 if type<2 else 5:
		var angle:=rng.randf_range(0.,TAU)
		var dir:=Vector3(cos(angle),0,sin(angle))
		var side:=dir.cross(Vector3.UP)
		var tip:=origin+dir*h*rng.randf_range(.26,.84)+Vector3.UP*h*rng.randf_range(.45,1.05)
		var mid:=origin.lerp(tip,.55)+Vector3.UP*h*.15
		var wide:=h*(.056 if type<2 else .14)
		for v in [origin-side*wide,origin+side*wide,mid-side*wide*.7,origin+side*wide,mid+side*wide*.7,mid-side*wide*.7,mid-side*wide*.7,mid+side*wide*.7,tip]:
			_spit(mesh,v,tint.lightened(rng.randf_range(0.,.15)))
		if type==1 and j%2==0:
			for k in 4:
				var s:=tip+Vector3.DOWN*h*.055*k
				_spit(mesh,s-side*h*.08,Color("#bd9d68"))
				_spit(mesh,s+side*h*.058,Color("#d8bd8c"))
				_spit(mesh,s+Vector3.UP*h*.11,Color("#e0c89b"))
		if type==3 and j%3==0:
			for k in 5:
				var a:=6.283*k/5.
				var f:=Vector3(cos(a),.2,sin(a))*h*.12
				var c:=tip+Vector3.UP*.022
				_spit(mesh,c,Color("#e5bca3"))
				_spit(mesh,c+f.rotated(Vector3.UP,-.52),Color("#ba7d94"))
				_spit(mesh,c+f.rotated(Vector3.UP,.52),Color("#e5bcd3"))

static func _plant(metro:Node3D, row:Dictionary, route:PackedVector2Array, plants:Dictionary, occupied:Array[Vector2], rng:RandomNumberGenerator, counts:Array[int]) -> void:
	var idx:int=row.i
	var q:=route[idx]+Vector2(row.side)*float(row.offset)
	var tree:bool=row.id in ["juniper","pine_bent","pine_tall","oak_split"]
	var spread:=1.95 if tree else .54
	if not _available(metro,q,route,(3.3+float(row.scale)*1.7) if tree else 2.5): return
	for pos:Vector2 in occupied:
		if pos.distance_squared_to(q)<spread*spread:return
	occupied.append(q)
	if not plants.has(row.id): plants[row.id]=[]
	var g:=_p(metro,q,-.09)
	var basis:=Basis(Vector3.UP,rng.randf_range(0.,TAU)).scaled_local(Vector3(row.scale*rng.randf_range(.81,1.14),row.scale,row.scale*rng.randf_range(.80,1.20)))
	plants[row.id].append([Transform3D(basis,g),Color.WHITE.lerp(Color("#c1bc9c"),rng.randf_range(.04,.43))])
	if tree:counts[0]+=1
	else:counts[1]+=1

static func _station(host:Node3D,metro:Node3D,parts:Array,route:PackedVector2Array,i:int,side:Vector2,sign_:float,kind:int) -> bool:
	var q:=route[i]+side*sign_*4.35
	if not _available(metro,q,route,2.8): return false
	var at:=_p(metro,q)
	var facing:=q.direction_to(route[i])
	var b:=Basis(Vector3.UP,atan2(facing.x,facing.y))
	if kind==0:
		# Timber trail register, boot brush, two weathered wayfinding stakes.
		for x in [-.91,.91]:
			B.add(parts,at+b*Vector3(x,.85,0),Vector3(.12,1.71,.13),TIMBER,b)
			B.add(parts,at+b*Vector3(x,1.53,.077),Vector3(.112,.095,.035),OXIDE,b)
		B.add(parts,at+b*Vector3(0,1.34,.11),Vector3(2.04,.68,.115),TEAL,b)
		B.add(parts,at+b*Vector3(0,1.73,.10),Vector3(2.16,.09,.41),DRIFT,b)
		_flag(host,at+b*Vector3(0,1.35,.182),facing,"SUNBREAK  /  DUNE RESERVE",Color("#ede0bb"))
		B.add(parts,at+b*Vector3(-.53,.17,.60),Vector3(.76,.14,.42),DRIFT,b)
		for j in range(7):
			B.add(parts,at+b*Vector3(-.84+.103*j,.253,.60),Vector3(.035,.065,.29),OXIDE,b)
	elif kind==1:
		# Slats and rails lean with the sand, with an intentional breach.
		for j in 24:
			if j in [8,9,10,19]:continue
			var sp:=q+Vector2(b.x.x,b.x.z)*(j-11.5)*.35
			if not _available(metro,sp,route,2.5):continue
			var h:=.60+.24*sin(j*.63)
			B.add(parts,_p(metro,sp,h*.44),Vector3(.115,h,.067),TIMBER.lerp(DRIFT,(j%4)*.17),b*Basis(Vector3.FORWARD,.17*sin(j*.9)))
		B.add(parts,at+b*Vector3(.7,1.04,0),Vector3(.7,.42,.09),TEAL,b)
		_flag(host,at+b*Vector3(.7,1.04,.058),facing,"DUNE REPAIR",Color("#f5e3c3"))
	elif kind==2:
		# Salt-bleached driftwood and broken root forks above a shell bank.
		var a:=at+b*Vector3(-1.86,.35,.42)
		var z:=at+b*Vector3(1.65,.52,-.61)
		_rod(parts,a,z,.32,DRIFT)
		_rod(parts,a.lerp(z,.29),at+b*Vector3(-1.2,1.12,-.66),.14,DRIFT.lightened(.16))
		_rod(parts,a.lerp(z,.72),at+b*Vector3(1.39,.84,.59),.12,OXIDE)
		for j in 6:
			var f:=float(j)*TAU/6.
			_rod(parts,a,a+b*Vector3(-.68,.39*cos(f),.55*sin(f)),.087,DRIFT.lerp(OXIDE,j*.08))
		for j in 14:
			var sp:=q+Vector2(cos(j*2.4),sin(j*2.4))*(1.25+j*.11)
			if not _available(metro,sp,route,2.45):continue
			B.add(parts,_p(metro,sp,.042),Vector3(.09+j%3*.036,.073,.134),Color("#cfc6ad").darkened((j%5)*.037),Basis(Vector3.UP,j*.93))
	else:
		# Survey post and tide board, with a bench at the rest point.
		for x in [-.71,.71]:
			B.add(parts,at+b*Vector3(x,.25,.14),Vector3(.106,.51,.33),OXIDE,b)
		B.add(parts,at+b*Vector3(0,.52,.17),Vector3(1.74,.11,.51),DRIFT,b)
		B.add(parts,at+b*Vector3(1.29,.83,-.13),Vector3(.12,1.71,.13),TIMBER,b)
		B.add(parts,at+b*Vector3(1.29,1.48,-.038),Vector3(.88,.49,.10),TEAL,b)
		_flag(host,at+b*Vector3(1.29,1.47,.027),facing,"SUNBREAK\n  OVERLOOK",Color("#eddebb"))
	return true

static func mount(host:Node3D,metro:Node3D,data:Dictionary,far:bool) -> void:
	if far:return
	var route:PackedVector2Array=data.path
	var edges:Array=data.frames
	var trees:Dictionary={}
	var occupied:Array[Vector2]=[]
	var rng:=RandomNumberGenerator.new()
	rng.seed=760483
	var counts:Array[int]=[0,0]
	var furnishings:Array=[]
	var station_count:=0
	for kind in 4:
		var i:=roundi((route.size()-1)*float([.14,.35,.62,.80][kind]))
		var side:Vector2=edges[i]
		var sign_:float=[-1.,1.,-1.,1.][kind]
		if _station(host,metro,furnishings,route,i,side,sign_,kind) or _station(host,metro,furnishings,route,i,side,-sign_,kind):
			station_count+=1
	B.build(host,furnishings,"Sunbreak field objects",false,"flat")
	for j in 116:
		var frac:=rng.randf_range(.16,.68)
		var i:=clampi(roundi(frac*(route.size()-1)),1,route.size()-2)
		var side:Vector2=edges[i]
		# Asymmetric windbreak: thick on one flank, scattered and lower on the other.
		var flank:float=-1. if rng.randf()<.71 else 1.
		var offset:=rng.randf_range(7.4,21.1)*flank
		var family: String = ["pine_bent","juniper","oak_split","pine_bent","juniper"][j%5]
		if j%3==0 and flank>0.: family="juniper"
		_plant(metro,{"i":i,"side":side,"offset":offset,"id":family,"scale":rng.randf_range(.39,1.13)},route,trees,occupied,rng,counts)
		if counts[0]>=33:break
	for j in 39:
		var i:=rng.randi_range(8,route.size()-6)
		var offset:=rng.randf_range(3.3,10.7)*(-1. if rng.randf()<.56 else 1.)
		var family: String=["scree","yucca","rock","juniper","scree","yucca"][j%6]
		# Small young scrub, not another repeating avenue of full-size trees.
		_plant(metro,{"i":i,"side":edges[i],"offset":offset,"id":family,"scale":rng.randf_range(.36,.82)},route,trees,occupied,rng,counts)
	PLANTS.mount(host,trees,true)
	var tufts:=SurfaceTool.new()
	tufts.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tuft_count:=0
	for j in 147:
		var i:=rng.randi_range(4,route.size()-4)
		var side:Vector2=edges[i]
		var q:=route[i]+side*rng.randf_range(2.7,14.4)*(-1. if rng.randf()<.46 else 1.)
		if not _available(metro,q,route,2.35):continue
		var type:=0 if i<route.size()*.27 else 1 if i<route.size()*.53 else 2 if i<route.size()*.71 else 3
		_tuft(tufts,_p(metro,q,-.027),rng,type,rng.randf_range(.18,.81 if type<2 else .40))
		tuft_count+=1
	if tuft_count>0:
		tufts.generate_normals()
		var mesh:=tufts.commit()
		var material:=StandardMaterial3D.new()
		material.cull_mode=BaseMaterial3D.CULL_DISABLED
		material.vertex_color_use_as_albedo=true
		material.roughness=.96
		mesh.surface_set_material(0,material)
		var extra:=MeshInstance3D.new()
		extra.name="Sunbreak sea oats grass and blooms"
		extra.mesh=mesh
		extra.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		extra.visibility_range_end=123.
		host.add_child(extra)
	host.set_meta("sunbreak_beats",station_count)
	host.set_meta("sunbreak_canopy",counts[0])
	host.set_meta("sunbreak_prop_types",trees.size()+4+station_count)
	host.set_meta("greenway_plant_count",counts[0]+counts[1]+tuft_count)
