extends SceneTree
const BIO:=preload("res://scripts/world/biome_plan.gd")
const P:=preload("res://scripts/world/metro_plan.gd")
const CITY:=preload("res://scripts/world/practice_world.gd")
const MESH:=preload("res://scripts/world/biome_tiles.gd")
const LEGACY:=preload("res://scripts/world/metro_shore.gd")
const STOPS:=[Vector2(-5150,3350),Vector2(367,4878),Vector2(2545,5010),Vector2(2650,3790)]
var failed:=false
func _initialize()->void: run.call_deferred()
func check(ok:bool,label:String)->void:
	if not ok:
		failed=true
		push_error(label)
func run()->void:
	var world:=CITY.new()
	root.add_child(world)
	var region:Node3D=world.region
	var metro:Node3D=region.metro
	var samples:={}
	for j in STOPS.size():
		var pt:Vector2=STOPS[j]
		for i in 55: world.update_streaming(Vector3(pt.x,74.,pt.y),Vector3.ZERO)
		var props:=0
		var sites:=0
		var water_tiles:=0
		for host:Node3D in metro.residents.values():
			var list:Array=host.get_meta("biome_sites",[])
			props+=list.size()
			check(list.size()<=MESH.MAX_PROPS,"Per-tile scatter budget exceeded.")
			for p:Vector2 in list:
				check(metro.clearance(p)>=18. and BIO.water_gap(p)>=8. and BIO.field_at(p)<0,"New props stay clear of road, fields and water.")
			sites+=int(host.get_meta("scenic_site_parts",0))
			if host.has_node("Glasswater and Sunbreak tide"): water_tiles+=1
		check(metro.residents.size()<=25 and metro.horizon.size()<=24,"Streaming budget changed.")
		check(sites>0,"Scenic roadside landmark failed to mount at %s" % pt)
		check(props>0,"No nearby instanced habitat at %s" % pt)
		if j in [1,2]: check(water_tiles>=2,"No new water meshes at %s"%pt)
		samples[str(pt)]=[props,sites,water_tiles]
	var old_join:=Vector2(P.river_x(4867.),4867.)
	check(P.in_river(old_join) and BIO.upper_gap(old_join)<0.,"Upper Trinity touches established river at its north end.")
	check(region.ground_y(old_join)<BIO.SEA,"River junction channel is below water.")
	for x in range(-890,1890,23):
		var p:=Vector2(x,BIO.upper_z(x))
		check(BIO.water_gap(p)<0. and region.ground_y(p)<BIO.SEA,"Lake to North Ocean water continuity at %s"%p)
	var outlet:=Vector2(1845.,BIO.upper_z(1845.))
	check(outlet.y>BIO.coast_z(outlet.x)+12.,"Estuary must reach the sea, not just run parallel.")
	check(metro.clearance(Vector2(420.,BIO.upper_z(420.)-80.))>20.,"Lake is clear of roads.")
	check(region.ground_y(Vector2(2490.,BIO.coast_z(2490.)-49.))>2.,"Dry usable beach above the tide.")
	check(region.ground_y(Vector2(2490.,5230.))<BIO.SEA and region.drive_ground(Vector2(2490.,5230.))>=BIO.SEA,"Ocean has depth with a safe hover surface.")
	check(BIO.forest(Vector2(-5490,3150))>.8 and BIO.desert(Vector2(2720,3790))>.85,"Distinct west forest and southeast desert land.")
	check(BIO.FIELDS.size()==4 and BIO.field_at(Vector2(-4810,3230))>=0,"Fields present.")
	print("SCENIC_BIOMES: ", "FAIL" if failed else "PASS", " | ",samples)
	quit(int(failed))
