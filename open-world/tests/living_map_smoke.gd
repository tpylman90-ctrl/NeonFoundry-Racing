extends SceneTree
const CITY := preload("res://scripts/world/practice_world.gd")
const PLAN := preload("res://scripts/world/metro_plan.gd")
const BIO := preload("res://scripts/world/biome_plan.gd")
const REG := preload("res://scripts/world/region_plan.gd")
const SITE := preload("res://scripts/world/scenic_sites.gd")
var failures := 0
func _initialize() -> void: run.call_deferred()
func check(ok:bool,msg:String)->void:
	if not ok:
		push_error(msg)
		failures+=1
func run()->void:
	var world:=CITY.new()
	root.add_child(world)
	var metro:Node3D=world.region.metro
	var served:Dictionary={}
	for lanes:Array in world.region.rural_lanes.values():
		for lane:Dictionary in lanes:
			served[lane.site]=true
	for point:Vector2 in [Vector2(-240,1335),Vector2(-283,1235),Vector2(-249,1235),Vector2(-215,1235),Vector2(-181,1235)]:
		check(served.has(point),"Existing Crown building missing a driveway at "+str(point))
	var gate := REG.path("Ironworks Loading Gate")
	check(gate[0] in REG.path("Ironworks Drive"),"Loading gate fails to join Ironworks Drive")
	check(Rect2(-1073,863,66,54.1).has_point(gate[-1]),"Ironworks loading gate stops short of the factory pad")
	var arrivals: Dictionary={}
	for row:Array in metro.scenic_arrivals.values():
		for lane:Dictionary in row:
			check(not arrivals.has(lane.name),"Duplicate scenic driveway "+lane.name)
			arrivals[lane.name]=true
	var expected:=SITE.OUTPOSTS.merged(SITE.ROADSIDE.STOPS).merged(SITE.TOWN.SITES).merged(SITE.GREEN.SITE)
	print("OUTPOST PATHS ",arrivals.size())
	for title:String in expected:
		check(arrivals.has(title),"Missing connected outpost "+title)
	for title: String in SITE.OUTPOSTS:
		if SITE.ELM.is_site(title): continue
		var site:Array=SITE.OUTPOSTS[title]
		var point:Vector2=site[0]
		var route:String=site[1]
		var path:=PLAN.path(route,true)
		var key:Vector2i=metro._key(point)
		var total:=0.
		var steepest:=0.
		for i in range(1,path.size()):
			var d:=path[i-1].distance_to(path[i])
			var h:float=world.region.drive_ground(path[i])
			var prev:float=world.region.drive_ground(path[i-1])
			check(not PLAN.water(path[i]),"Road submerged: "+str(path[i]))
			check(metro.clearance(path[i])<0.,"Route missing from road clearance index")
			total+=d
			steepest=maxf(steepest,absf(h-prev)/maxf(.001,d))
		check(steepest<.22,"Steep grade beyond 22%% (%s): %.3f" % [route,steepest])
		for i in 55:
			world.update_streaming(Vector3(point.x,15.,point.y),Vector3.ZERO)
			await process_frame
		check(metro.residents.has(key),"Destination unavailable")
		var host:Node3D=metro.residents[key]
		check(host.get_meta("connected_outpost","")==title,"Outpost missing: "+title)
		check(host.has_node("Rural access lanes"),"Missing gravel turn-in for "+title)
		check(host.has_node("Textured county gravel road"),"Missing textured main road for "+title)
		for lane: Dictionary in metro.scenic_arrivals.get(key,[]):
			if lane.name!=title: continue
			check(absf(metro.clearance(lane.line[0]))<2.1,"Driveway fails to meet road edge")
			check(lane.line[-1].distance_to(point)<15.,"Driveway fails to reach outpost")
			for p:Vector2 in lane.line:
				check(not PLAN.water(p),"Access lane flooded")
		var far:=0
		var close:=0
		var details:=0
		var marsh:=0
		for tile: Node3D in metro.horizon.values():
			if tile.has_node("Distant woodland canopy"): far+=1
		for tile: Node3D in metro.residents.values():
			close+=(tile.get_meta("understory_sites",[]) as Array).size()
			details+=(tile.get_meta("biome_sites",[]) as Array).size()
			if tile.has_node("Mill Creek wetland pools"): marsh+=1
		check(close>8 and details>0,"Missing below-canopy habitat for "+title)
		var outlook:=point+Vector2(620.,480.)
		for i in 55:
			world.update_streaming(Vector3(outlook.x,92.,outlook.y),Vector3.ZERO)
			await process_frame
		for tile:Node3D in metro.horizon.values():
			if tile.has_node("Distant woodland canopy"): far+=1
		check(far>0,"Missing aerial horizon canopy for "+title)
		if route=="Wetland Station Lane": check(marsh>=2,"Wetland pools missing across tile edges")
		print("MAP_SITE ",title," ",roundi(total)," m, grade ",snappedf(steepest,.001),", horizon canopy ",far,", close habitat ",details,", ground-level objects ",close,", wetland tiles ",marsh)
	for v:Vector4 in BIO.MARSH_POOLS:
		var p:=Vector2(v.x,v.y)
		check(PLAN.water(p),"Wetland center not marked as water")
		check(world.region.ground_y(p)<BIO.SEA and world.region.drive_ground(p)>=BIO.SEA,"Wetland must have a bed and navigable hover height")
	check(BIO.forest(Vector2(-5480,3940))>.6,"Forest core is missing")
	print("LIVING_MAP: ", "PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
