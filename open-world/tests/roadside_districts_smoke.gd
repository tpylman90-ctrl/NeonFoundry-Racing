extends SceneTree
const CITY := preload("res://scripts/world/practice_world.gd")
const P := preload("res://scripts/world/metro_plan.gd")
const STOPS := preload("res://scripts/world/roadside_districts.gd")
const SITES := preload("res://scripts/world/forge_sites.gd")
var failures := 0

func _initialize()->void: run.call_deferred()

func check(pass_:bool, message:String)->void:
	if not pass_:
		failures+=1
		push_error(message)

func stream(world:Node3D,p:Vector2,alt:float)->void:
	for i in 62:
		world.update_streaming(Vector3(p.x,alt,p.y),Vector3.ZERO)
		await process_frame

func run()->void:
	var world:=CITY.new()
	root.add_child(world)
	var metro:Node3D=world.region.metro
	var covered:Dictionary={}
	for lane:Dictionary in metro.destination_lanes:
		var title:String=lane.name
		if not STOPS.STOPS.has(title): continue
		var p:Vector2=lane.site
		var key:Vector2i=lane.owner
		var far:=p+Vector2(735,0) if p.x<1800. else p-Vector2(735,0)
		await stream(world,far,85.)
		var horizon:Node3D=metro.horizon.get(key)
		check(is_instance_valid(horizon) and horizon.has_node("Roadside landmark silhouette - "+title),title+" lacks horizon art")
		if is_instance_valid(horizon):
			check(not horizon.has_node("Roadside close furnishings - "+title),"Far tile has close furnishings")
		await stream(world,p,18.)
		var host:Node3D=metro.residents.get(key)
		check(is_instance_valid(host),title+" did not stream in")
		if not is_instance_valid(host): continue
		check(host.get_meta("roadside_district","")==title,title+" missing close art")
		check(host.has_node("Rural access lanes") and int(host.get_meta("roadside_detail_count",0))>=24,title+" missing road surface or close props")
		var line:PackedVector2Array=lane.line
		check(absf(metro.clearance(line[0]))<2.,title+" not connected to paved road")
		var grade:=0.
		var length:=0.
		for i in range(1,line.size()):
			var length_i:=line[i-1].distance_to(line[i])
			length+=length_i
			grade=maxf(grade,absf(world.region.drive_ground(line[i])-world.region.drive_ground(line[i-1]))/length_i)
			check(not P.water(line[i]),title+" driveway intersects water")
		check(grade<.25,title+" driveway grade too steep")
		check(p.distance_to(line[-1])>9.0,title+" parking runs into the building")
		covered[title]=true
		print("ROADSIDE_DISTRICTS ",title,": ",roundi(length)," m approach; ",snappedf(grade*100,.1),"% grade, ",host.get_meta("roadside_detail_count",0)," close fittings")
	for title:String in STOPS.STOPS:
		check(covered.has(title),"Missing connected site: "+title)
	await stream(world,SITES.TRAILER,12.)
	var models:=["park_entrance_sign","mailbox_cluster","utility_pedestal","salvage_parts_pallet","rolling_tool_chest"]
	for name_:String in models:
		var pieces:=metro.find_children(name_,"Node3D",true,false)
		check(pieces.size()==1,name_+" must be present once in its streamed tile")
		if pieces.size()==1:
			check(pieces[0].has_node("Visual") and pieces[0].has_node("Collision"),name_+" lost its model or collision")
	print("ROADSIDE_DISTRICTS: ","PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
