extends RefCounted
## Outdoor-only stops: the parking bay feeds an actual, walkable path.
const B := preload("res://scripts/world/city_batch.gd")
const SUNBREAK := preload("res://scripts/world/sunbreak_dunes.gd")
const TREE := preload("res://scripts/world/landscape_assets.gd")
const METRO := preload("res://scripts/world/metro_plan.gd")
const JUNIPER := "Juniper Trailhead"
const COPPER := "Copper Basin Wind Station"
const WIND := preload("res://scripts/world/copper_wind_station.gd")
const SITE := {
	COPPER:[Vector2(2597,3786),"Red Dune Scenic Loop","WS",Color("#a85e39"),Vector2(16,14)],
	"Juniper Trailhead":[Vector2(-1045,3230),"Meadow Run","JT",Color("#5c7c60"),Vector2(16,14)],
	"Prairie Ridge Walk":[Vector2(-4012,4019),"Prairie Ridge Byway","PW",Color("#a28a58"),Vector2(16,14)],
	"Sunbreak Dune Walk":[Vector2(2490,4764),"Sunbreak Coast Road","DW",Color("#5f8483"),Vector2(18,15)],
}
const WOOD := Color("#947853")
const TRIM := Color("#5d6555")
const STONE := Color("#a39b7d")
const LIGHT := Color("#e1d3ad")
const RAIL := Color("#716447")
const HALF := 1.11

static func bounds(at:Vector2)->Rect2:
	return Rect2(at-Vector2.ONE*102.,Vector2.ONE*204.)

static func exclusions(profile:Dictionary,area:Rect2)->Array:
	var rows:Array=[]
	if not (profile.reserve as Rect2).intersects(area): return rows
	var trail:PackedVector2Array=profile.path
	for i in range(0,trail.size(),5):
		var rect:=Rect2(trail[i]-Vector2.ONE*5.3,Vector2.ONE*10.6)
		if rect.intersects(area): rows.append(rect)
	var shelter:=Rect2(trail[-1]-Vector2.ONE*6.,Vector2.ONE*12.)
	if shelter.intersects(area): rows.append(shelter)
	return rows

static func visual(metro:Node3D,p:Vector2)->float:
	return metro.visual_ground(p,Rect2(Vector2(metro._key(p))*256.,Vector2.ONE*256.))

static func _curve(points:PackedVector2Array,step:float)->PackedVector2Array:
	var out:=PackedVector2Array([points[0]])
	for i in range(1,points.size()):
		var start:=points[i-1]
		var finish:=points[i]
		var prev:=points[maxi(0,i-2)]
		var next:=points[mini(i+1,points.size()-1)]
		var da:=start+(finish-prev).normalized()*start.distance_to(finish)*.24
		var db:=finish-(next-start).normalized()*start.distance_to(finish)*.24
		var n:=maxi(2,ceili(start.distance_to(finish)/step))
		for j in range(1,n+1):
			out.append(start.bezier_interpolate(da,db,finish,j/float(n)))
	return out

static func plan(metro:Node3D,lane:Dictionary)->Dictionary:
	var parking:PackedVector2Array=lane.line
	var at:Vector2=lane.site
	var outward:=at.direction_to(parking[-1])
	var side:=Vector2(outward.y,-outward.x)
	var start:=parking[-1]+side*2.06
	var recipe:Array=[Vector2(1,0),Vector2(8,12),Vector2(12,27),Vector2(7,45),Vector2(-4,56),Vector2(-8,71),Vector2(-2,90)]
	if lane.name=="Sunbreak Dune Walk":
		recipe=[Vector2(2,0),Vector2(9,13),Vector2(19,24),Vector2(18,39),Vector2(10,53),Vector2(2,67),Vector2(0,81)]
	if lane.name=="Prairie Ridge Walk":
		recipe=[Vector2(2,0),Vector2(-2,13),Vector2(-11,27),Vector2(-18,40),Vector2(-13,54),Vector2(3,63),Vector2(13,78)]
	if lane.name==COPPER:
		recipe=[Vector2(1,0),Vector2(9,10),Vector2(17,25),Vector2(20,38),Vector2(8,53),Vector2(1,67),Vector2(4,84)]
	var path:=PackedVector2Array()
	for flip in [1.0,-1.0]:
		var points:=PackedVector2Array([start])
		for p:Vector2 in recipe: points.append(at + p.x*side*flip - p.y*outward)
		var test:=_curve(points,1.65)
		var ok:=true
		for q:Vector2 in test:
			if METRO.water(q) or not METRO.in_metro(q) or metro.clearance(q)<2.9 or not bounds(at).has_point(q):
				ok=false
				break
		if ok:
			path=test
			break
	if path.is_empty(): return {}
	var gravel_from := -1
	var gravel_to := -1
	var river: bool = lane.name == JUNIPER
	if river:
		# Start on the existing grove path and cut diagonally through the
		# harvested hay parcel before turning down the dry west bank.
		gravel_from = path.size() - 1
		var extension := _curve(PackedVector2Array([path[-1],
			Vector2(-928,3238),Vector2(-891,3250),Vector2(-854,3251),
			Vector2(-817,3249),Vector2(-782,3260),Vector2(-751,3274),
			Vector2(-727,3276),Vector2(-710,3271),Vector2(-700,3268),
			METRO.JUNIPER_RIVER_OVERLOOK]),1.65)
		for i in range(1,extension.size()):
			var q := extension[i]
			if METRO.water(q) or metro.clearance(q)<6.5: return {}
			path.append(q)
			if q.x < -733.: gravel_to = path.size() - 1
	var reserve := Rect2(path[0],Vector2.ZERO)
	var levels:=PackedFloat32Array()
	var halfs:=PackedFloat32Array()
	var frames:Array[Vector2]=[]
	for i in path.size():
		var p:=path[i]
		reserve = reserve.expand(p)
		var fw:=path[maxi(0,i-1)].direction_to(path[mini(path.size()-1,i+1)])
		var right:=Vector2(fw.y,-fw.x)
		frames.append(right)
		var wide:=HALF+smoothstep(path.size()-7,path.size()-2,i)*(2.1 if river else 1.40)
		if river and i>gravel_from and i<gravel_to:
			wide += .17*smoothstep(0.,5.,mini(i-gravel_from,gravel_to-i))
		halfs.append(wide)
		var h:=visual(metro,p)
		for x in [-1.,1.]: h=maxf(h,visual(metro,p+right*wide*x))
		var y := h + lerpf(.13,.23,smoothstep(0.,6.,i))
		if river:
			var deck_blend := 1.0-smoothstep(0.,24.,p.distance_to(path[-1]))
			y = maxf(y,lerpf(h+.23,1.78,deck_blend))
		levels.append(y)
	# A continuous deck never cuts through terrain. Flatten short spikes by
	# lifting the adjoining segment instead of making a stair in the middle.
	for i in range(1,path.size()):
		levels[i]=maxf(levels[i],levels[i-1]-path[i].distance_to(path[i-1])*.155)
	for i in range(path.size()-2,-1,-1):
		levels[i]=maxf(levels[i],levels[i+1]-path[i].distance_to(path[i+1])*.155)
	var floor_points:=PackedVector3Array()
	for i in path.size():
		var q:=path[i]
		floor_points.append(Vector3(q.x,levels[i],q.y))
	return {"path":path,"levels":levels,"halfs":halfs,"frames":frames,"bay":parking[-1],"floor":floor_points,"site":at,"outward":outward,"side":side,"reserve":reserve.grow(14.),"gravel_from":gravel_from,"gravel_to":gravel_to}

static func stick(items:Array,a:Vector3,b:Vector3,wide:float,h:float,shade:Color)->void:
	var f:=a.direction_to(b)
	var side:=Vector3.UP.cross(f).normalized()
	if side.length_squared()<.50: side=Vector3.RIGHT
	B.add(items,a.lerp(b,.5),Vector3(wide,h,a.distance_to(b)),shade,Basis(side,f.cross(side),f))

static func _deck(host:Node3D, data:Dictionary, coast:bool, far:bool, start:=0, stop:=-1, gravel:=false, label:="Greenway walking deck")->void:
	var surface:PackedVector3Array=data.floor
	var halfs:PackedFloat32Array=data.halfs
	var sides:Array=data.frames
	var v:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var normals:=PackedVector3Array()
	var colors:=PackedColorArray()
	var idx:=PackedInt32Array()
	var distance:=0.
	for i in range(start,surface.size() if stop<0 else stop+1):
		if i>start: distance+=surface[i].distance_to(surface[i-1])
		var side:Vector2=sides[i]
		var direction:=Vector3(side.x,0,side.y)
		for sign_:float in [-1.,1.]:
			var p:=surface[i]+direction*halfs[i]*sign_
			v.append(p)
			var tint:=WOOD.lerp(Color("#c3a47b"),.45+.31*sin(distance*.81)) if coast else WOOD.lerp(Color("#8b7657"),.45+.31*sin(distance*.81))
			colors.append(Color("#a7997f").lerp(Color("#c3b499"),.5+.13*sin(distance*.43)) if gravel else tint)
			uv.append(Vector2(sign_*.5+.5,distance*.74))
			normals.append(Vector3.UP)
		if i>start:
			var a:=(i-start-1)*2
			idx.append_array([a,a+1,a+2,a+1,a+3,a+2])
	var first:=idx[0]
	if (v[idx[1]]-v[first]).cross(v[idx[2]]-v[first]).y>0.0:
		for i in range(0,idx.size(),3):
			var old:=idx[i+1]
			idx[i+1]=idx[i+2]
			idx[i+2]=old
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=v
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=idx
	var m:=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var material:=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.albedo_texture=preload("res://assets/city/materials/gravel.png") if gravel else preload("res://assets/garage/Foundry_FrontWorkshop_Oil_marked_hardwood.jpg")
	material.roughness=.91
	material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.surface_set_material(0,material)
	var node:=MeshInstance3D.new()
	node.name=label
	node.mesh=m
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(node)
	if not far: node.create_trimesh_collision()

static func _label(host:Node3D,a:Vector3,front:Vector2,caption:String,sz:float)->void:
	var n:=Label3D.new()
	n.text=caption
	n.position=a
	n.rotation.y=atan2(front.x,front.y)
	n.font_size=48
	n.pixel_size=sz
	n.modulate=LIGHT
	n.outline_size=4
	n.outline_modulate=Color("#2e3f39")
	n.visibility_range_end=100.
	host.add_child(n)

static func scenery(host:Node3D,metro:Node3D,data:Dictionary,lane:Dictionary,far:bool)->void:
	var a:PackedVector3Array=data.floor
	var frames:Array=data.frames
	var widths:PackedFloat32Array=data.halfs
	var path:PackedVector2Array=data.path
	var out:Vector2=data.outward
	var side:Vector2=data.side
	var tint:Color=SITE[lane.name][3]
	var coastal:bool=lane.name=="Sunbreak Dune Walk"
	var prairie:bool=lane.name=="Prairie Ridge Walk"
	var copper:bool=lane.name==COPPER
	var river:bool=lane.name==JUNIPER
	var g0:int=data.gravel_from
	var g1:int=data.gravel_to
	var board:Array=[]
	var structure:Array=[]
	var ground:Array=[]
	var growth:Dictionary={}
	var support_body:StaticBody3D
	if not far:
		support_body=StaticBody3D.new()
		support_body.name="Greenway guardrail collision"
		host.add_child(support_body)
	for i in range(2,a.size(),2 if not far else 6):
		var q:=a[i]
		var p:=a[i-2]
		var sd:Vector2=frames[i]
		var sd0:Vector2=frames[i-2]
		var frame:=Vector3(sd.x,0,sd.y)
		var frame0:=Vector3(sd0.x,0,sd0.y)
		var field_section := river and i>g0 and i<g1
		if field_section: continue
		if not far and i%2==0:
			stick(board,q-frame*(widths[i]-.02)+Vector3.UP*.028,q+frame*(widths[i]-.02)+Vector3.UP*.028,.047,.045,WOOD.lightened(.27))
		for sign_:float in [-1.,1.]:
			var limit:=q+frame*widths[i]*sign_
			var last:=p+frame0*widths[i-2]*sign_
			var rail:bool=i>7 and (coastal or prairie or copper or i>floori(a.size()*.46))
			if river: rail = i > g1+2 or (i>15 and i < g0)
			if rail:
				var foot:=visual(metro,Vector2(limit.x,limit.z))-.11
				var top:=limit.y+.79
				var col:=Vector3(limit.x,(top+foot)*.5,limit.z)
				if not far:
					B.add(board,col,Vector3(.135,top-foot,.14),RAIL)
					if top-foot>.07:
						var across:=last+Vector3.UP*.50
						var to:=limit+Vector3.UP*.50
						var f:=across.direction_to(to)
						var right:=Vector3.UP.cross(f).normalized()
						B.solid(support_body,across.lerp(to,.5),Vector3(.088,1.02,across.distance_to(to)),Basis(right,f.cross(right),f))
				stick(board,last+Vector3.UP*.73,limit+Vector3.UP*.73,.108,.124,RAIL)
	for i in range(5,5 if coastal else path.size()-2,2):
		# Keep the field open and preserve the river sightline from the rail.
		if river and i>g0: continue
		var center:=path[i]
		for s:float in [-1.,1.]:
			var r:Vector2=frames[i]
			var dr:=4.7+float(posmod(i*17+(11 if s<0. else 3),11))*.71
			var q:=center+r*s*dr
			if metro.clearance(q)<3.0 or METRO.water(q):continue
			var close_to_trail:=false
			for k:Vector2 in path:
				if k.distance_squared_to(q)<15.0: close_to_trail=true;break
			if close_to_trail: continue
			var y:=visual(metro,q)
			var id: String
			if copper: id=["yucca","scree","rock","juniper"][(i/2)%4]
			elif prairie: id=["juniper","rock","oak_split","scree"][(i/2)%4]
			else:id=["oak_full","juniper","scree","oak_split"][(i/2)%4]
			if far:
				if id.begins_with("oak"):
					B.add(ground,Vector3(q.x,y+1.66,q.y),Vector3(2.37,2.23,2.41),tint.darkened(.24))
				continue
			var scale_:=.53+float(posmod(i*13+(7 if s<0. else 0),11))*.046
			if not growth.has(id): growth[id]=[]
			growth[id].append([Transform3D(Basis(Vector3.UP,i*.61+s).scaled_local(Vector3.ONE*scale_),Vector3(q.x,y-.04,q.y)),Color.WHITE.lerp(tint,.13 if coastal else .20)])
	var head:=path[mini(5,path.size()-1)]-side*3.2
	var sign_height:=visual(metro,head)
	var sign_pos:=Vector3(head.x,sign_height,head.y)
	var basis:=Basis(Vector3.UP,atan2(out.x,out.y))
	for dx in [-1.72,1.72]:
		B.add(structure,sign_pos+basis*Vector3(dx,1.22,0),Vector3(.17,2.44,.18),WOOD,basis)
	B.add(structure,sign_pos+Vector3.UP*1.92,Vector3(4.05,1.02,.20),tint,basis)
	B.add(structure,sign_pos+Vector3.UP*2.47,Vector3(4.33,.16,.33),LIGHT,basis)
	if not far:
		_label(host,sign_pos+Vector3.UP*2.03+basis.z*.12,out,lane.name.to_upper(),.009)
		_label(host,sign_pos+Vector3.UP*1.69+basis.z*.12,out,"HAY FIELD  /  RIVER OVERLOOK" if river else ("COUNTY ENVIRONMENTAL MONITORING" if copper else "FOOTPATH  /  KEEP TO THE DECK"),.0052)
	if river:
		for j:int in [g0+7,g1-8]:
			var frame:Vector2=frames[j]
			var marker:=a[j]+Vector3(frame.x,0,frame.y)*2.55
			var facing:=path[j].direction_to(path[j-1])
			var sign_frame:=Basis(Vector3.UP,atan2(facing.x,facing.y))
			B.add(structure,marker+Vector3.UP*.70,Vector3(.14,1.52,.15),RAIL,sign_frame)
			B.add(structure,marker+Vector3.UP*1.32,Vector3(1.65,.38,.14),tint,sign_frame)
			if not far: _label(host,marker+Vector3.UP*1.33+sign_frame.z*.083,facing,"RIVER OVERLOOK",.0041)
		if support_body:
			var end_basis:=Basis(Vector3.UP,atan2(path[-2].direction_to(path[-1]).x,path[-2].direction_to(path[-1]).y))
			B.solid(support_body,a[-1]+Vector3.UP*.5,Vector3(widths[-1]*2.0,1.03,.14),end_basis)
		host.set_meta("juniper_river_overlook",a[-1])
	if copper: WIND.mount(host,metro,data,structure,board,far)
	else: _overlook(host,metro,data,lane,structure,board,far)
	B.build(host,structure,"Greenway shelter and information boards",false,"masonry")
	B.build(host,board,"Greenway poles and guardrails",false,"flat")
	B.build(host,ground,"Greenway distant tree canopy")
	if not far: TREE.mount(host,growth,true)
	host.set_meta("greenway_plant_count",growth.values().reduce(func(total:int,rows:Array):return total+rows.size(),0))
	if coastal: SUNBREAK.mount(host,metro,data,far)

static func _overlook(host:Node3D,metro:Node3D,data:Dictionary,lane:Dictionary,shell:Array,close:Array,far:bool)->void:
	var a:PackedVector3Array=data.floor
	var path:PackedVector2Array=data.path
	var f:=path[-3].direction_to(path[-1])
	var basis:=Basis(Vector3.UP,atan2(f.x,f.y))
	var at:=a[-2]
	var coastal:bool=lane.name=="Sunbreak Dune Walk"
	var prairie:bool=lane.name=="Prairie Ridge Walk"
	var cover:Color=SITE[lane.name][3]
	for side in [-1.,1.]:
		var p:=at+basis*Vector3(side*1.84,0.,-.49)
		var q:=at+basis*Vector3(side*1.84,0.,1.30)
		for limb in [p,q]:
			var footing:=visual(metro,Vector2(limb.x,limb.z))-.15
			B.add(shell,Vector3(limb.x,(footing+at.y+2.82)*.5,limb.z),Vector3(.16,at.y+2.82-footing,.17),WOOD,basis)
		if not far:
			B.add(close,at+basis*Vector3(side*1.66,.49,.15),Vector3(.38,.106,1.62),WOOD,basis)
			for k in [-.51,.62]:
				B.add(close,at+basis*Vector3(side*1.66,.24,k),Vector3(.10,.50,.12),TRIM,basis)
	for i in 7:
		var slab:=at+basis*Vector3(-2.20+i*.73,2.88,.32)
		B.add(shell,slab,Vector3(.735,.19,3.75),cover.lightened(i%3*.05),basis*Basis(Vector3.RIGHT,.104 if coastal else -.071))
	var edge:=a[-1]
	if prairie:
		var near:=edge+basis.x*7.3+basis.z*1.1
		var base:=Vector3(near.x,visual(metro,Vector2(near.x,near.z)),near.z)
		for x in [-1.,1.]:
			for z in [-1.,1.]:
				var low:=base+basis*Vector3(x*1.02,0.,z*1.02)
				var up:=base+basis*Vector3(x*.25,6.52,z*.25)
				stick(shell,low,up,.13,.14,TRIM)
				for i in [2.1,4.24]:
					var t:float=i/6.52
					stick(shell,low.lerp(up,t),(base+basis*Vector3(-x*1.02,0,z*1.02)).lerp(base+basis*Vector3(-x*.25,6.52,z*.25),t),.083,.092,TRIM)
		var hub:=base+basis*Vector3(0,6.82,.53)
		B.add(shell,hub,Vector3(.39,.36,.39),TRIM,basis)
		for i in 9:
			var angle:=TAU*i/9.
			var blade:=basis*Basis(Vector3.BACK,angle)
			B.add(shell,hub+blade.y*1.02,Vector3(.26,1.29,.14),Color("#aaa798"),blade)
	B.add(shell,edge+Vector3.UP*.68,Vector3(float(data.halfs[-1])*2.,.13,.164),RAIL,basis)
	if lane.name==JUNIPER:
		B.add(shell,edge+Vector3.UP*.30,Vector3(float(data.halfs[-1])*2.,.10,.11),RAIL,basis)
		for offset:float in [-3.08,-1.55,0.,1.55,3.08]:
			B.add(shell,edge+basis*Vector3(offset,.37,0),Vector3(.14,.75,.14),RAIL,basis)
		if not far:
			var viewer:=edge+basis*Vector3(-1.75,0,-.70)
			B.add(close,viewer+Vector3.UP*.58,Vector3(.13,1.16,.13),TRIM,basis)
			B.add(close,viewer+Vector3.UP*1.20,Vector3(.35,.19,.29),Color("#75878b"),basis)
			for x:float in [-.105,.105]:
				B.add(close,viewer+basis*Vector3(x,1.22,.158),Vector3(.10,.093,.063),Color("#33544e"),basis)
	if not far:
		var caption:="JUNIPER  /  TRINITY RIVER" if lane.name==JUNIPER else ("SUNBREAK  /  DUNE OVERLOOK" if coastal else "PRAIRIE RIDGE  /  WIND SHELTER")
		B.add(close,at+basis*Vector3(0,2.55,-1.48),Vector3(2.5,.38,.125),cover.darkened(.32),basis)
		_label(host,at+basis*Vector3(0,2.55,-1.57),-f,caption,.0068)
		var p:=edge+basis.x*1.38
		if coastal:
			B.add(close,p+Vector3.UP*.67,Vector3(.15,1.34,.15),TRIM,basis)
			B.add(close,p+Vector3.UP*1.37,Vector3(.59,.31,.49),Color("#4f6a72"),basis)
			for lens in [-.18,.18]:
				B.add(close,p+basis*Vector3(lens,1.38,.25),Vector3(.18,.18,.19),Color("#c6b49a"),basis)
				B.add(close,p+basis*Vector3(lens,1.38,.36),Vector3(.11,.11,.07),Color("#3a4a52"),basis)
			p=edge-basis.x*1.18
		B.add(close,p+Vector3.UP*.88,Vector3(.11,1.70,.12),TRIM,basis)
		B.add(close,p+Vector3.UP*1.55,Vector3(1.49,.093,.63),STONE,basis*Basis(Vector3.RIGHT,-.32))
		B.add(close,p+basis*Vector3(0,1.58,0),Vector3(1.34,.043,.56),cover,basis*Basis(Vector3.RIGHT,-.32))

static func mount(host:Node3D,metro:Node3D,lane:Dictionary,far:=false)->void:
	var data:Dictionary=lane.get("greenway_profile",{})
	if data.is_empty(): return
	if lane.name==JUNIPER:
		_deck(host,data,false,far,0,data.gravel_from)
		_deck(host,data,false,far,data.gravel_from,data.gravel_to,true,"Juniper hay-field footpath")
		_deck(host,data,false,far,data.gravel_to,-1,false,"Juniper river boardwalk")
	else:
		_deck(host,data,lane.name=="Sunbreak Dune Walk",far)
	scenery(host,metro,data,lane,far)
	host.set_meta("greenway_name",lane.name)
