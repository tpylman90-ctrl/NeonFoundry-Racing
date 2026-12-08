extends "res://tests/country_world_drive_smoke.gd"
const SUN := preload("res://scripts/world/sunbreak_dunes.gd")
const BIO := preload("res://scripts/world/biome_plan.gd")
const METRO := preload("res://scripts/world/metro_plan.gd")
const GREEN := preload("res://scripts/world/greenways.gd")

func check(ok:bool,reason:String)->void:
	if not ok: failed=true;push_error(reason)

func run()->void:
	root.size=Vector2i(1280,720)
	set_meta("nfr_graphics_test","free_drive_exotic")
	change_scene_to_file("res://scenes/garage/Walkthrough.tscn")
	await process_frame
	await process_frame
	var game:=current_scene
	check(game.clean_free_drive and game.driving,"Greenway check needs clean Exotic Free Drive.")
	for i in 100: await physics_frame
	var min_relief:=INF
	var max_relief:=-INF
	for x in range(2460,2600,4):
		for z in range(4715,4829,4):
			var q:=Vector2(x,z)
			var h:=SUN.relief(q,60.)
			min_relief=minf(h,min_relief)
			max_relief=maxf(h,max_relief)
			check(is_zero_approx(SUN.relief(q,7.)),"Sunbreak relief reaches pavement")
	check(max_relief-min_relief>6.,"Sunbreak still lacks dune relief")
	var used:=0
	var throttle:Vector2=game.throttle_pad.get_global_rect().get_center()
	var metro:Node3D=game.world.region.metro
	# The legacy Crown foliage planner also borders the newer highway.
	var roadside_oaks:=0
	for tile:Dictionary in game.world.region.scatter.tiles.values():
		for kit:String in tile:
			for row:Array in tile[kit]:
				var origin:Vector3=row[0].origin
				var q:=Vector2(origin.x,origin.z)
				if not Rect2(373.,1230.,237.,250.).has_point(q): continue
				check(metro.clearance(q)>=4.19,"Tree or ground planting on North Foundry Parkway")
				if kit.begins_with("oak"): roadside_oaks+=1
	check(roadside_oaks>0,"Crown roadside trees should remain outside the lane")
	for lane:Dictionary in metro.destination_lanes:
		if not GREEN.SITE.has(lane.name): continue
		var title:String=lane.name
		var path:PackedVector3Array=lane.greenway_profile.floor
		check(path.size()>40,title+" trail too short")
		if title==GREEN.COPPER:
			check(path[-1].x<2540.,"Copper Basin trail does not reach the dunes")
		if title==GREEN.JUNIPER:
			var end:=Vector2(path[-1].x,path[-1].z)
			check(end==METRO.JUNIPER_RIVER_OVERLOOK and not METRO.water(end),"River deck was not on the dry west bank")
			check(METRO.in_river(Vector2(METRO.river_x(end.y),end.y)) and METRO.river_x(end.y)-METRO.river_half(end.y)-end.x<41.,"Trail did not reach the Trinity riverbank")
			var in_hay:=0
			for q:Vector3 in path:
				check(not METRO.water(Vector2(q.x,q.z)),"Juniper trail crossed open water")
				if BIO.field_at(Vector2(q.x,q.z)) in BIO.HAY_FIELDS: in_hay+=1
			check(in_hay>90,"Juniper trail does not run through the hay field")
		check(path[0].y-game.world.elevation(path[0])<.43,"Trailhead step too tall")
		await drive(game,throttle,lane.line,title,10.)
		game.speed=0.
		game.craft.velocity=Vector3.ZERO
		await physics_frame
		game._interact()
		for i in 40: await physics_frame
		check(not game.driving and game.player.is_on_floor(),title+" did not put the player on a walkable deck")
		if game.driving: break
		var host:Node3D=metro.residents.get(lane.owner)
		check(is_instance_valid(host),title+" did not stream")
		if host!=null:
			check(host.get_meta("greenway_name","")==title and host.has_node("Greenway walking deck"),title+" missing deck")
			check(int(host.get_meta("greenway_plant_count",0))>=20,title+" missing trail planting")
			if title==GREEN.COPPER:
				check(host.get_meta("copper_station",false),"Missing the wind station")
			if title==GREEN.JUNIPER:
				check(host.has_node("Juniper hay-field footpath") and host.has_node("Juniper river boardwalk") and host.has_meta("juniper_river_overlook"),"Missing one of the Juniper trail sections")
			if title=="Sunbreak Dune Walk":
				var beats:int=host.get_meta("sunbreak_beats",0)
				var trees:int=host.get_meta("sunbreak_canopy",0)
				var types:int=host.get_meta("sunbreak_prop_types",0)
				check(beats==4 and trees>=24 and types>=13,"Sunbreak walk still lacks distinct scenery")
				print("SUNBREAK ",beats," sections | ",trees," varied trees | ",types," scenery families | relief ",snappedf(max_relief-min_relief,.1),"m")
		var meters:=0.
		var shortest_grade:=0.
		for i in range(1,path.size()):
			var to:=Vector2(path[i].x,path[i].z)
			var prior:=Vector2(path[i-1].x,path[i-1].z)
			var ds:=prior.distance_to(to)
			meters+=ds
			shortest_grade=maxf(shortest_grade,absf(path[i].y-path[i-1].y)/ds)
			var got:=false
			for t in 180:
				var here:=Vector2(game.player.position.x,game.player.position.z)
				var reach := .46 if title==GREEN.JUNIPER and i==path.size()-1 else .33
				if here.distance_to(to)<reach:
					got=true
					break
				game.walk_controls.movement=here.direction_to(to).rotated(game.player.rotation.y)
				await physics_frame
			check(got,title+" walker stalled at "+str(game.player.position)+" before "+str(path[i]))
			if not got: break
			check(game.player.position.y>=path[i].y+.45,title+" walker fell through the deck")
		game.walk_controls.movement=Vector2.ZERO
		check(meters>=70. and shortest_grade<=.156,title+" is not a continuous graded trail")
		if title==GREEN.JUNIPER: check(meters>360.,"Juniper should connect the trailhead, hay field and river")
		print("GREENWAY ",title," | walked ",roundi(meters),"m | max grade ",snappedf(shortest_grade*100.,.1),"%")
		game.player.position=path[0]+Vector3.UP*.85
		await physics_frame
		game._interact()
		check(game.driving,title+" reboarding failed")
		used+=1
		if not game.driving: break
	check(used==GREEN.SITE.size(),"Not all greenways have a road connection")
	print("GREENWAYS: ","FAIL" if failed else "PASS")
	quit(int(failed))
