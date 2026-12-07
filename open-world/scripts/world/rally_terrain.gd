extends RefCounted
## Terrain-only. The same analytic height is consumed by driving, placement,
## and generated terrain. This deliberately does not implement landing gear.
const TREE := preload("res://scripts/world/landscape_assets.gd")
const PLAN := preload("res://scripts/world/metro_plan.gd")

const AREAS := [
	[Vector2(-3750,4380),Vector2(270,251),"Ironcap Escarpment", Color("#918879")],
	[Vector2(2415,3775),Vector2(219,284),"Copper Basin", Color("#b88559")],
	[Vector2(-1440,3170),Vector2(223,206),"Juniper Chalk Hills", Color("#8b906a")],
]
const SURFACE := preload("res://assets/city/rally/rally_micro.png")

static func uniform_for(i:int)->Vector4:
	var row:Array=AREAS[i]
	return Vector4(row[0].x,row[0].y,row[1].x,row[1].y)

static func bounds(i:int)->Rect2:
	var row:Array=AREAS[i]
	return Rect2(row[0]-row[1],row[1]*2.)

static func tile_has_rally(rect:Rect2)->bool:
	for i in AREAS.size():
		if bounds(i).intersects(rect):return true
	return false

static func fade(local:Vector2,radius:Vector2)->float:
	return 1.-smoothstep(.58,1.,(local/radius).length())

static func terrace(height:float,step:float)->float:
	var units:=height/step
	return (floorf(units)+smoothstep(.23,.84,units-floorf(units)))*step

# Ephemeral streambed through the middle of Copper Basin. Keep its edge
# loose: wind fills the upper banks while the stony center remains visible.
static func copper_wash(d:Vector2)->float:
	return -56.+.14*d.y+17.*sin(d.y*.023)+6.*cos(d.y*.066)

static func relief(p:Vector2,road_gap:float)->float:
	# Road centerline and full shoulders are identical to v68.
	if road_gap<=10. or p.y<2850. or p.y>4650.:return 0.
	var id:=-1
	for i in AREAS.size():
		if bounds(i).has_point(p): id=i;break
	if id<0 or PLAN.water(p):return 0.
	var row:Array=AREAS[id]
	var d:Vector2=p-row[0]
	var envelope:=fade(d,row[1])*smoothstep(10.,30.5,road_gap)
	if envelope<=.001:return 0.
	var shape:=0.
	if id==0:
		# Fractured shale buttresses, broad benches, two eroded ravines.
		var offset:=d.x + d.y*.34 + 19.*sin(d.y*.012)
		var ridge:=exp(-pow((offset+30.)/104.,2.))
		var secondary:=exp(-pow((offset-112.+15.*sin(d.y*.021))/50.,2.))
		var broad:=ridge*(24.+4.1*sin(d.y*.018))+secondary*10.
		var draw:=exp(-pow((offset-37.-14.*sin(d.y*.016))/18.,2.))
		var grooves:=exp(-pow((offset-138.+11.*sin(d.y*.013))/16.,2.))
		shape=terrace(broad,4.8)-6.4*draw-4.7*grooves
		shape+=sin(d.x*.079+d.y*.069)*1.15+sin(d.y*.16-d.x*.048)*.42
	elif id==1:
		# Dune slip faces and a broad interdune pan. No repeated height spikes.
		var downwind:=d.x*.87+d.y*.47
		var along:=d.y*.87-d.x*.47
		var phase:=downwind*.061+sin(along*.019)*.87+sin(along*.009)*.77
		var crest:=pow(.5+.5*sin(phase),1.74)
		var drift:=pow(.5+.5*sin(phase*.54+.74),1.68)
		var basin:=exp(-Vector2((d.x+28.)/74.,(d.y-59.)/116.).length_squared())
		shape=2.1 + crest*8.9+drift*4.1 - basin*7.5
		var offset:=d.x-copper_wash(d)
		var channel:=exp(-pow(offset/11.4,2.))
		var gravel_fan:=exp(-Vector2(offset/34.,(d.y+71.)/118.).length_squared())
		shape-=channel*(2.2+1.4*sin(d.y*.012+.9))+gravel_fan*1.15
		shape+=sin(d.x*.17+d.y*.146)*.30*(1.-channel*.7)
	else:
		# Low grass shelves broken by a cut that wanders across the slope.
		var trough:=d.x + d.y*.27 + 26.*sin(d.y*.018)
		var channel:=exp(-pow(trough/20.,2.))
		var hill:=exp(-Vector2((d.x+54.)/92.,(d.y-35.)/162.).length_squared())
		var bench:=exp(-pow((trough-72.)/40.,2.))
		shape=terrace(hill*11.5+bench*5.7,1.8)-channel*4.2
		shape+=1.35*sin(d.x*.043+d.y*.062)+.38*cos(d.y*.104-d.x*.086)
	return shape*envelope

static func shade(p:Vector2,road_gap:float,n:Vector3,original:Color)->Color:
	if road_gap<10. or p.y<2850. or p.y>4650.:return original
	for i in AREAS.size():
		if not bounds(i).has_point(p):continue
		var row:Array=AREAS[i]
		var d:Vector2=p-row[0]
		var a:=fade(d,row[1])*smoothstep(10.,30.5,road_gap)
		var tint:Color=row[3]
		var marks:=.5+.5*sin(p.x*.058+p.y*.031+sin(p.y*.084))
		var grit:=smoothstep(.035,.29,1.-n.y)
		var rock:=Color("#5e5c55") if i==0 else Color("#936244") if i==1 else Color("#a9a283")
		if i==1:
			var bank:=1.-smoothstep(3.5,24.+4.5*sin(d.y*.09),absf(d.x-copper_wash(d)))
			var gravel:=Color("#92745e").lerp(Color("#c8a685"),.32+.25*sin(d.x*.25+d.y*.16))
			tint=tint.lerp(gravel,bank*.87)
		return original.lerp(tint.lightened(marks*.14).lerp(rock,grit*.57),a*.89)
	return original

static func mount_detail(host:Node3D,metro:Node3D,area:Rect2,forbidden:Array,lanes:Array)->void:
	if not tile_has_rally(area):return
	var plants:Dictionary={}
	var placed:Array[Vector2]=[]
	var area_key:=Vector2i((area.position/256.).floor())
	var rng:=RandomNumberGenerator.new()
	rng.seed=posmod(88559+area_key.x*31081+area_key.y*691,2147483647)
	for i in AREAS.size():
		var clip:=area.grow(-3.7).intersection(bounds(i))
		if not clip.has_area():continue
		for j in 62:
			if placed.size()>=43:break
			var q:=Vector2(rng.randf_range(clip.position.x,clip.end.x),rng.randf_range(clip.position.y,clip.end.y))
			if fade(q-Vector2(AREAS[i][0]),AREAS[i][1])<.27 or metro.clearance(q)<19. or PLAN.water(q):continue
			if not metro.rally_detail_allowed(q,forbidden,lanes):continue
			var blocked:=false
			for old in placed:
				if old.distance_squared_to(q)<21.:blocked=true;break
			if blocked:continue
			var sample:=rng.randf()
			var family: String
			if i==0:family="scree" if sample<.44 else ("rock" if sample<.79 else "juniper")
			elif i==1:family="yucca" if sample<.31 else ("rock" if sample<.58 else "scree")
			else:family="juniper" if sample<.38 else ("scree" if sample<.61 else "rock")
			var h:float=metro.visual_ground(q,area)
			var at:=Vector3(q.x,h-.06,q.y)
			var scale_:=rng.randf_range(.50,1.12)
			var proportions:=Vector3(scale_,scale_*.58,scale_) if family=="rock" else Vector3.ONE*scale_
			var color:Color=AREAS[i][3]
			if not plants.has(family):plants[family]=[]
			plants[family].append([Transform3D(Basis(Vector3.UP,rng.randf_range(0.,TAU)).scaled_local(proportions),at),Color.WHITE.lerp(color,.32)])
			placed.append(q)
	TREE.mount(host,plants)
	host.set_meta("rally_habitat_count",placed.size())

# Larger examples are hand spaced so the runoff cuts and dune pans stay open.
# (east offset, north offset, footprint width, footprint depth, height)
const OUTCROPS := [
	[Vector4(-58,18,13,8),Vector4(-34,-35,11,7),Vector4(23,69,12,9),Vector4(88,-12,10,9),
	 Vector4(-107,-66,16,9),Vector4(-12,-105,11,7),Vector4(59,111,10,7)],
	[Vector4(-86,-62,14,10),Vector4(-42,-56,9,7),Vector4(105,-18,12,8),Vector4(98,50,9,6),
	 Vector4(67,115,10,9),Vector4(-121,93,12,8)],
	[Vector4(-65,-47,10,8),Vector4(-52,6,11,7),Vector4(53,-28,9,6),Vector4(61,43,12,8),
	 Vector4(-107,74,13,9),Vector4(88,85,10,8)],
]
const PROFILES := [
	[0.00,0.18,0.38,0.59,0.71,0.92,1.0],
	[0.00,0.18,0.38,0.56,0.74,0.89,1.0],
	[0.00,0.19,0.35,0.52,0.72,0.88,1.0],
]
const FACETS := [[.94,1.05,.88,1.14,1.08,.88,.95,.92,.83],[1.,.95,.80,.94,1.02,1.09,.89,1.02,.87]]
const LEDGES := [[1.0,1.02,.82,.86,.62,.58,.37],[1.0,.96,.86,.78,.69,.48,.34],[1.0,.99,.89,.91,.66,.55,.49]]
static var stone_materials:Dictionary={}

static func stone_material(id:int)->StandardMaterial3D:
	if not stone_materials.has(id):
		var m:=StandardMaterial3D.new()
		m.albedo_texture=preload("res://assets/city/landscape/sediment.jpg")
		m.vertex_color_use_as_albedo=true
		m.roughness=.97
		m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		stone_materials[id]=m
	return stone_materials[id]

static func rock_spires(area:Rect2,metro:Node3D,far:=false)->Array[Dictionary]:
	var stones:Array[Dictionary]=[]
	for id in AREAS.size():
		if not bounds(id).intersects(area):continue
		var at:Vector2=AREAS[id][0]
		for index in OUTCROPS[id].size():
			var form:Vector4=OUTCROPS[id][index]
			var p:=at+Vector2(form.x,form.y)
			if not area.has_point(p) or PLAN.water(p) or metro.clearance(p)<form.z*.63+11.:continue
			var depth:=form.w
			var wide:=form.z
			var count:=9
			var rings:int=PROFILES[id].size()
			var ht:float=[6.8,3.7,2.45][id]+float(posmod(index*5,7))*.23
			var base:float=metro.land_source.ground_y(p)-.2
			var yaw:float=[-.43,.68,-.16][id]+float(index%3)*.17
			var rows:=PackedVector3Array()
			var colors:=PackedColorArray()
			var uv:=PackedVector2Array()
			var tint:Color=[Color("#7d7980"),Color("#b06c47"),Color("#a49f7d")][id]
			var loop:Array=FACETS[index%FACETS.size()]
			for level in rings:
				var h:float=PROFILES[id][level]
				var scale_:float=LEDGES[id][level]
				for face in count:
					var a:=TAU*face/count + .062*sin(face*5.+index)
					var radius:float=loop[face]*scale_
					var side:=Vector2(cos(a)*wide*.5,sin(a)*depth*.5)*radius
					var plane:=p+(side+Vector2(h*wide*.16,(h-.15)*depth*.12)).rotated(yaw)
					var y:=base+h*ht+sin(face*1.84+index)*.40*h
					if level==0: y=metro.land_source.ground_y(plane)-.48
					if level==1: y=maxf(y,metro.land_source.ground_y(plane)+.14)
					rows.append(Vector3(plane.x,y,plane.y))
					uv.append(Vector2((plane.x*.51+plane.y*.44)*.34,y*.49))
					var fleck:=float((face+index*2)%5)*.034
					var seam:float=[.82,.91,1.06,.92,1.12,.89,1.07][level]
					colors.append(tint.lightened(fleck)*seam if not far else tint*seam)
			rows.append(Vector3(p.x,base+ht+.29,p.y)+Vector3(cos(yaw)*wide*.14,0,sin(yaw)*wide*.14))
			colors.append(tint.lightened(.07))
			uv.append(Vector2((p.x*.51+p.y*.44)*.34,(base+ht)*.49))
			var indices:=PackedInt32Array()
			for level in range(rings-1):
				for face in count:
					var j:=level*count+face
					var k:=level*count+posmod(face+1,count)
					indices.append_array([j,k,j+count,k,k+count,j+count])
			for face in count:
				var a:=(rings-1)*count+face
				var b:=(rings-1)*count+posmod(face+1,count)
				indices.append_array([a,b,rows.size()-1])
			stones.append({"id":id,"points":rows,"colors":colors,"uv":uv,"indices":indices})
	return stones

static func mount_spires(host:Node3D,metro:Node3D,area:Rect2,far:=false)->void:
	var stones:=rock_spires(area,metro,far)
	if stones.is_empty():return
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for rock:Dictionary in stones:
		var points:PackedVector3Array=rock.points
		for i:int in rock.indices:
			st.set_uv(rock.uv[i])
			st.set_color(rock.colors[i])
			st.set_smooth_group(-1)
			st.add_vertex(points[i])
	st.generate_normals()
	var m:=st.commit()
	if m==null:return
	m.surface_set_material(0,stone_material(stones[0].id))
	var node:=MeshInstance3D.new()
	node.name="Weathered rally outcrops"
	node.mesh=m
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(node)
	if not far:
		node.create_trimesh_collision()
		host.set_meta("rally_outcrops",stones.size())
