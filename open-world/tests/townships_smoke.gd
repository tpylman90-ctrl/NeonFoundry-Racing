extends SceneTree
const WORLD := preload("res://scripts/world/practice_world.gd")
const TOWN := preload("res://scripts/world/townships.gd")
const PLAN := preload("res://scripts/world/metro_plan.gd")
var failures := 0
func _initialize(): run.call_deferred()
func check(ok:bool,reason:String)->void:
	if not ok:
		failures+=1
		push_error(reason)
func stream(world:Node3D,p:Vector2, alt:float)->void:
	for i in 55:
		world.update_streaming(Vector3(p.x,alt,p.y),Vector3.ZERO)
		await process_frame
func run()->void:
	var world:=WORLD.new()
	root.add_child(world)
	var metro:Node3D=world.region.metro
	var found:Dictionary={}
	for lane:Dictionary in metro.destination_lanes:
		if not TOWN.SITES.has(lane.name):continue
		var title:String=lane.name
		var at:Vector2=lane.site
		var key:Vector2i=lane.owner
		await stream(world,at+Vector2(740,0),90.)
		var distant:Node3D=metro.horizon.get(key)
		check(is_instance_valid(distant) and distant.has_node("Town roofs - "+title),"Missing aerial silhouette "+title)
		if is_instance_valid(distant):
			check(distant.find_children("*","StaticBody3D",true,false).is_empty(),"Horizon should not own collision")
		await stream(world,at,15.)
		var tile:Node3D=metro.residents.get(key)
		if not is_instance_valid(tile):
			check(false,"Missing near tile "+title)
			continue
		check(tile.get_meta("township_name","")==title,"Missing near site "+title)
		check(tile.has_node("Rural access lanes") and tile.has_node("Town surfaces - "+title),"Driveway or pathways missing "+title)
		check(tile.has_node("Town buildings") and tile.has_node("Town fixtures - "+title),"Close detail or collision missing "+title)
		check(int(tile.get_meta("township_details",0))>=95,"Missing small details "+title)
		if title=="Mill Creek Square":
			check(tile.has_node("Fountain still water"),"Mill Creek fountain missing")
		var route:PackedVector2Array=lane.line
		check(absf(metro.clearance(route[0]))<2.,"Access does not connect to roadway "+title)
		check(route[-1].distance_to(at)>15.,"Arrival overlaps shell "+title)
		var grade:=0.
		var length:=0.
		for j in range(1,route.size()):
			var gap:=route[j].distance_to(route[j-1])
			grade=maxf(grade,absf(world.region.drive_ground(route[j])-world.region.drive_ground(route[j-1]))/gap)
			length+=gap
			check(not PLAN.water(route[j]),"Road lies in water")
		check(grade<=.25,"Grade exceeds approved gravel limit")
		found[title]=true
		print("TOWN ",title," ",roundi(length),"m approach, ",snappedf(grade*100.,.1),"% grade; ",tile.get_meta("township_details",0)," detail fittings.")
	check(found.size()==TOWN.SITES.size(),"A scheduled site didn't get a connected driveway: "+str(found.keys()))
	print("TOWNSHIPS: ","PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
