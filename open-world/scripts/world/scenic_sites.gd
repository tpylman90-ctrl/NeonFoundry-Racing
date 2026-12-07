extends RefCounted
const B := preload("res://scripts/world/city_batch.gd")
const GEO := preload("res://scripts/world/biome_plan.gd")
const ELM := preload("res://scripts/world/elm_waterfront.gd")
const GREEN := preload("res://scripts/world/greenways.gd")
const TOWN := preload("res://scripts/world/townships.gd")
const ROADSIDE := preload("res://scripts/world/roadside_districts.gd")
const ACCESS := preload("res://scripts/world/rural_access.gd")
const OUTPOSTS := {
	"Westwood Ranger Post": [Vector2(-5348,3952),"Westwood Forest Drive","FOREST ROAD  /  RANGER POST",Color("#526843")],
	"Mill Creek Field Station": [Vector2(-500,3942),"Wetland Station Lane","WETLAND RESERVE  /  FIELD STATION",Color("#3e6660")],
	ELM.MARINA: [ELM.MARINA_POS,"Elm Reservoir Drive"],
	ELM.LOOKOUT: [ELM.LOOKOUT_POS,"Oak Prairie North"]
}
const WOOD := Color("#84725a")
const WHITE := Color("#e3d9b5")
const METAL := Color("#535e5d")
const BLUE := Color("#2c666d")
const OCHRE := Color("#ab704c")

static func ground(metro:Node3D,p:Vector2)->Vector3:
	return Vector3(p.x,metro.land_source.ground_y(p),p.y)

static func text(host:Node3D,title:String,at:Vector3,yaw:float,scale_:float,color:Color)->void:
	var l:=Label3D.new()
	l.text=title
	l.position=at
	l.rotation.y=yaw
	l.font_size=44
	l.pixel_size=scale_
	l.outline_modulate=Color("#253736")
	l.outline_size=5
	l.modulate=color
	host.add_child(l)

static func signpost(host:Node3D,stuff:Array,metro:Node3D,p:Vector2,title:String,slug:String,color:Color,yaw:float)->void:
	var a:=ground(metro,p)
	var b:=Basis(Vector3.UP,yaw)
	for dx in [-2.23,2.23]:
		B.add(stuff,a+b.x*dx+Vector3.UP*1.43,Vector3(.15,3.18,.16),WOOD,b)
	B.add(stuff,a+Vector3.UP*2.53,Vector3(5.04,1.65,.18),color,b)
	B.add(stuff,a+Vector3.UP*3.37,Vector3(5.26,.20,.26),WHITE,b)
	B.add(stuff,a+Vector3.UP*1.69,Vector3(5.12,.13,.24),METAL,b)
	text(host,title,a+Vector3.UP*2.80+b.z*.11,yaw,.010,WHITE)
	text(host,slug,a+Vector3.UP*2.16+b.z*.11,yaw,.005,WHITE)

static func boardwalk(stuff:Array,metro:Node3D,start:Vector2,end:Vector2,w:float)->void:
	var len:=start.distance_to(end)
	var sections:=ceili(len/.92)
	var front:=start.direction_to(end)
	var a:=Vector3(front.x,0.,front.y)
	var side:=Vector3(a.z,0.,-a.x)
	var ends:=[ground(metro,start).y+.34,maxf(GEO.SEA+.85,ground(metro,end).y+.50)]
	for i in sections:
		var t:=(float(i)+.5)/sections
		var p:=start.lerp(end,t)
		var g:=ground(metro,p)
		g.y=maxf(g.y+.20,lerpf(ends[0],ends[1],t))
		var b:=Basis(side,Vector3.UP,a)
		var hue:=WOOD.lightened(float(posmod(i*67,19))*.011)
		B.add(stuff,g,Vector3(w,.18,len/sections*.993),hue,b)
		if i%4==0:
			for d in [-1.,1.]:
				var at:Vector3=g+side*(w*.5-.14)*d
				var floor:=maxf(GEO.SEA-1.2,metro.land_source.ground_y(Vector2(at.x,at.z)))
				var post:=maxf(.35,at.y-floor+.78)
				B.add(stuff,Vector3(at.x,floor+post*.5,at.z),Vector3(.15,post,.15),METAL,b)
				B.add(stuff,at+Vector3.UP*.77+a*1.7,Vector3(.10,.11,minf(3.72,len-float(i)*len/sections)),WOOD,b)

static func shelter(stuff:Array,metro:Node3D,p:Vector2,paint:Color,yaw:float)->void:
	var base:=ground(metro,p)
	var b:=Basis(Vector3.UP,yaw)
	for x in [-3.05,3.05]:
		for z in [-1.65,1.65]:
			var corner:Vector3=base+b.x*x+b.z*z
			var h:float=metro.land_source.ground_y(Vector2(corner.x,corner.z))
			B.add(stuff,Vector3(corner.x,(base.y+3.2+h)*.5,corner.z),Vector3(.18,base.y+3.2-h,.18),METAL,b)
	B.add(stuff,base+Vector3.UP*3.3,Vector3(7.1,.24,4.05),paint,b)
	B.add(stuff,base+Vector3.UP*3.22+b.z*1.92,Vector3(7.15,.38,.18),WHITE,b)
	for k in 8:
		B.add(stuff,base+Vector3.UP*3.48+b.x*(k*.87-3.01),Vector3(.08,.12,3.98),paint.lightened(.22),b)
	B.add(stuff,base+Vector3.UP*.77-b.z*1.20,Vector3(4.1,.17,.63),WOOD,b)
	B.add(stuff,base+Vector3.UP*1.24-b.z*1.47,Vector3(4.1,.46,.12),WOOD,b)
	for x in [-1.65,1.65]:
		B.add(stuff,base+Vector3.UP*.39+b.x*x-b.z*1.20,Vector3(.13,.76,.64),METAL,b)

static func fence(stuff:Array,metro:Node3D,start:Vector2,end:Vector2,count:int,rail:Color)->void:
	for i in count:
		var a:=ground(metro,start.lerp(end,float(i)/count))
		var b:=ground(metro,start.lerp(end,float(i+1)/count))
		var forward:=a.direction_to(b)
		if absf(forward.y)>.46: continue
		B.add(stuff,a+Vector3.UP*.46,Vector3(.14,.96,.14),WOOD)
		var basis:=Basis(Vector3.UP.cross(forward).normalized(),forward.cross(Vector3.UP.cross(forward)).normalized(),forward)
		B.add(stuff,a.lerp(b,.5)+Vector3.UP*.58,Vector3(.07,.10,a.distance_to(b)),rail,basis)

static func reserves(footprint:Rect2)->bool:
	for data: Array in GREEN.SITE.values():
		if footprint.intersects(GREEN.bounds(data[0])): return true
	for entry: Array in TOWN.SITES.values():
		if footprint.intersects(TOWN.reserve(entry[0])): return true
	for entry: Array in ROADSIDE.STOPS.values():
		if footprint.intersects(ROADSIDE.footprint(entry[0])): return true
	for rect:Rect2 in ELM.site_footprints():
		if footprint.intersects(rect): return true
	for row: Array in OUTPOSTS.values():
		if footprint.intersects(Rect2(row[0]-Vector2.ONE*17.,Vector2.ONE*34.)): return true
	return false

static func outpost_paths(metro:Node3D)->Array:
	var routes: Array = []
	var all_sites := OUTPOSTS.merged(ROADSIDE.STOPS).merged(TOWN.SITES).merged(GREEN.SITE)
	for title: String in all_sites:
		var row: Array = all_sites[title]
		var point: Vector2 = row[0]
		var key: Vector2i = metro._key(point)
		var roads: Array = metro.parcels.get(key,[]).filter(func(road:Array)->bool: return road[8]==row[1])
		var cell := Rect2(Vector2(key)*256.,Vector2.ONE*256.)
		var span := Vector2(14.,10.) if ELM.is_site(title) else Vector2(10.6,7.6)
		if ROADSIDE.STOPS.has(title): span = ROADSIDE.SPAN
		if TOWN.SITES.has(title): span = row[3]
		if GREEN.SITE.has(title): span = row[4]
		var lot := {"p":point,"rect":Rect2(point-span*.5,span)}
		var paths := ACCESS.select([lot],roads,cell.grow(-1.),metro.land_source.drive_ground,metro.clearance,[lot.rect],metro.destination_lanes + routes if ELM.is_site(title) or ROADSIDE.STOPS.has(title) or TOWN.SITES.has(title) or GREEN.SITE.has(title) else [])
		for lane: Dictionary in paths:
			lane["name"]=title
			lane["owner"]=key
			if GREEN.SITE.has(title):
				var profile:=GREEN.plan(metro,lane)
				if profile.is_empty(): continue
				lane["greenway_profile"]=profile
			routes.append(lane)
	return routes

static func outpost(host:Node3D,parts:Array,metro:Node3D,at:Vector2,yaw:float,paint:Color)->void:
	var g:=ground(metro,at)
	var b:=Basis(Vector3.UP,yaw)
	var walls:=Color("#85735b")
	B.add(parts,g+Vector3.UP*1.55,Vector3(8.9,3.05,5.2),walls,b)
	B.add(parts,g+Vector3.UP*3.25,Vector3(9.72,.34,5.92),paint,b)
	for side:float in [-1.,1.]:
		var raised:=g+b.x*side*2.48+Vector3.UP*3.94
		B.add(parts,raised,Vector3(5.05,.18,6.3),paint,Basis(b.z,side*.245)*b)
		B.add(parts,g+b.x*side*2.78+b.z*2.64+Vector3.UP*1.79,Vector3(1.66,1.02,.10),Color("#455859"),b)
		B.add(parts,g+b.x*side*2.78+b.z*2.705+Vector3.UP*1.77,Vector3(1.79,.13,.16),WOOD,b)
	B.add(parts,g+b.z*2.65+Vector3.UP*1.21,Vector3(1.19,2.24,.15),METAL,b)
	B.add(parts,g+b.z*3.43+Vector3.UP*.18,Vector3(4.1,.31,1.8),WOOD,b)
	B.add(parts,g+b.z*4.33+Vector3.UP*.09,Vector3(3.2,.16,.70),WOOD,b)
	for j in 6:
		B.add(parts,g+b.x*(float(j)*1.6-4.)+b.z*2.64+Vector3.UP*.32,Vector3(.098,.55,.10),paint,b)
	var solid := StaticBody3D.new()
	solid.name = "Outpost shell"
	host.add_child(solid)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(8.9,3.1,5.2)
	shape.shape=box
	shape.transform=Transform3D(b,g+Vector3.UP*1.55)
	solid.add_child(shape)

static func mount(host:Node3D,metro:Node3D,r:Rect2)->void:
	var parts:Array=[]
	if r.has_point(Vector2(2542,4994)):
		signpost(host,parts,metro,Vector2(2538,4991),"SUNBREAK BEACH","BOARDWALK  /  DUNE WALK",BLUE,PI)
		shelter(parts,metro,Vector2(2522,5004),BLUE,-.3)
		boardwalk(parts,metro,Vector2(2548,5000),Vector2(2545,5056),4.15)
		boardwalk(parts,metro,Vector2(2545,5056),Vector2(2561,5073),5.2)
		fence(parts,metro,Vector2(2542,5010),Vector2(2536,5059),16,WOOD)
		fence(parts,metro,Vector2(2557,5017),Vector2(2553,5048),11,WOOD)
		for j in 3:
			var p:=ground(metro,Vector2(2571+j*10.,5019+j*.7))
			B.add(parts,p+Vector3.UP*.61,Vector3(2.9,1.22,2.36),[BLUE,OCHRE,BLUE.darkened(.18)][j])
			B.add(parts,p+Vector3.UP*1.27,Vector3(3.08,.12,2.48),WHITE)
	elif r.has_point(Vector2(365,4900)):
		signpost(host,parts,metro,Vector2(370,4890),"GLASSWATER LANDING","TRINITY ESTUARY  /  OVERLOOK",BLUE,PI)
		shelter(parts,metro,Vector2(389,4894),BLUE,.14)
		boardwalk(parts,metro,Vector2(350,4885),Vector2(350,4958),4.4)
		boardwalk(parts,metro,Vector2(350,4958),Vector2(374,4958),6.0)
	elif r.has_point(Vector2(2670,3804)):
		signpost(host,parts,metro,Vector2(2670,3804),"RED DUNE POINT","PRESERVE  /  SCENIC LOOP",OCHRE,PI*.5)
		shelter(parts,metro,Vector2(2685,3810),OCHRE,PI*.5)
		fence(parts,metro,Vector2(2690,3798),Vector2(2698,3831),11,WHITE)
	elif r.has_point(Vector2(-5250,3370)):
		signpost(host,parts,metro,Vector2(-5250,3370),"WESTWOOD COUNTY","ORCHARDS  /  WORKING FARMS",Color("#52714e"),PI*.12)
	for route: Dictionary in metro.scenic_arrivals.get(metro._key(r.get_center()),[]):
		if ELM.is_site(route.name):
			ELM.mount(host,metro,route)
			host.set_meta("connected_outpost",route.name)
			continue
		if ROADSIDE.STOPS.has(route.name):
			ROADSIDE.mount(host,metro,route)
			continue
		if TOWN.SITES.has(route.name):
			TOWN.mount(host,metro,route)
			continue
		if GREEN.SITE.has(route.name):
			GREEN.mount(host,metro,route)
			continue
		var row: Array = OUTPOSTS[route.name]
		var at: Vector2 = row[0]
		var line: PackedVector2Array = route.line
		var finish: Vector2 = line[-1]
		var f := at.direction_to(finish)
		var yaw := atan2(f.x,f.y)
		outpost(host,parts,metro,at,yaw,row[3])
		var side := Vector2(f.y,-f.x)
		signpost(host,parts,metro,finish+side*4.9,route.name,row[2],row[3],yaw)
		fence(parts,metro,at-side*12.0-f*7.0,at-side*12.0+f*13.0,7,WOOD)
		if route.name == "Mill Creek Field Station":
			boardwalk(parts,metro,at+Vector2(-7.,5.),Vector2(-551,3971),2.35)
		host.set_meta("connected_outpost",route.name)
	if not parts.is_empty():
		B.build(host,parts,"Scenic site furnishings")
		host.set_meta("scenic_site_parts",parts.size())

static func mount_horizon(host:Node3D,metro:Node3D,key:Vector2i)->void:
	for lane:Dictionary in metro.scenic_arrivals.get(key,[]):
		if ELM.is_site(lane.name): ELM.mount(host,metro,lane,true)
		elif ROADSIDE.STOPS.has(lane.name): ROADSIDE.mount(host,metro,lane,true)
		elif TOWN.SITES.has(lane.name): TOWN.mount(host,metro,lane,true)
		elif GREEN.SITE.has(lane.name): GREEN.mount(host,metro,lane,true)
