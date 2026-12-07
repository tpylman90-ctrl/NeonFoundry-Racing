extends SceneTree
const CITY := preload("res://scripts/world/practice_world.gd")
const P := preload("res://scripts/world/metro_plan.gd")
const BIO := preload("res://scripts/world/biome_plan.gd")
const ELM := preload("res://scripts/world/elm_waterfront.gd")
const SHORE := preload("res://scripts/world/metro_shore.gd")
var failures:=0
func _initialize()->void:
	run.call_deferred()
func check(ok:bool,msg:String)->void:
	if not ok:
		failures+=1
		push_error(msg)
func run()->void:
	var world:=CITY.new()
	root.add_child(world)
	var metro:Node3D=world.region.metro
	var seen:Dictionary={}
	for lane:Dictionary in metro.destination_lanes:
		if not ELM.is_site(lane.name): continue
		var p:Vector2=lane.site
		var far:=p+Vector2(768.,0.)
		for i in 56:
			world.update_streaming(Vector3(far.x,86.,far.y),Vector3.ZERO)
			await process_frame
		var key:Vector2i=lane.owner
		check(metro.horizon.has(key) and metro.horizon[key].has_node("Elm waterfront distant silhouette"),"Missing far view for "+lane.name)
		for i in 56:
			world.update_streaming(Vector3(p.x,18.,p.y),Vector3.ZERO)
			await process_frame
		check(metro.residents.has(key),"Missing streamed destination "+lane.name)
		if not metro.residents.has(key): continue
		var host:Node3D=metro.residents[key]
		check(host.get_meta("elm_waterfront_site","")==lane.name,"Missing named destination")
		check(host.has_node("Rural access lanes"),"Driveway surface missing")
		check(int(host.get_meta("elm_close_parts",0))>=24,"Missing finished close props")
		check(int(host.get_meta("elm_close_plants",0))>=12,"Missing site-specific planting")
		var line:PackedVector2Array=lane.line
		check(absf(metro.clearance(line[0]))<2.,"Approach not connected to paved road")
		var speed_grade:=0.
		var meters:=0.
		for i in range(1,line.size()):
			var span:=line[i-1].distance_to(line[i])
			meters+=span
			speed_grade=maxf(speed_grade,absf(world.region.drive_ground(line[i])-world.region.drive_ground(line[i-1]))/span)
			check(not P.water(line[i]),"Gravel approach enters the reservoir")
		check(speed_grade<.22,"Driveway grade exceeds 22%")
		var park:Vector2=host.get_meta("elm_parking")
		check(line[-1].distance_to(park)<8. and not P.water(park),"Parking not next to the lane on dry ground")
		if lane.name==ELM.MARINA:
			check(host.has_node("Rubber dock fenders") and host.has_node("Channel marker floats"),"Marina equipment didn't load")
			check(host.has_node("Floating dock deck"),"Missing dock collision")
			check(host.has_node("Moored marina boats") and (host.get_node("Moored marina boats") as MultiMeshInstance3D).multimesh.instance_count==3,"Moored boats not placed")
			for i in 16:
				var mid:=ELM.DOCK.lerp(ELM.DOCK_END,i/15.)
				check(world.region.ground_y(mid)<SHORE.LEVEL-.15,"Dock placed on shallows or dry land")
				check(world.region.drive_ground(mid)>=SHORE.LEVEL-.01,"Hover can sink below cove water surface")
		seen[lane.name]=true
		print("ELM_WATERFRONT ",lane.name," driveway ",roundi(meters)," m | grade ",snappedf(speed_grade*100.,.1),"% | close props ",host.get_meta("elm_close_parts"))
	check(seen.size()==2,"Both Elm shoreline destinations need verified accesses")
	for i in range(1,BIO.ELM_CHANNEL.size()):
		for j in 12:
			var p:Vector2=BIO.ELM_CHANNEL[i-1].lerp(BIO.ELM_CHANNEL[i],j/11.)
			check(world.region.ground_y(p)<SHORE.LEVEL-.15,"Cove has a dry break "+str(p))
	print("ELM_WATERFRONT: ","PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
