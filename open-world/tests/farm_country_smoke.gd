extends SceneTree
const WORLD := preload("res://scripts/world/practice_world.gd")
const BIO := preload("res://scripts/world/biome_plan.gd")
const PLAN := preload("res://scripts/world/metro_plan.gd")
const FIELD := preload("res://scripts/world/country_fields.gd")
const ACCESS := preload("res://scripts/world/rural_access.gd")
var errors := 0

func _initialize() -> void: run.call_deferred()

func check(ok: bool, reason: String) -> void:
	if not ok:
		errors+=1
		push_error(reason)

func run() -> void:
	var game:=WORLD.new()
	root.add_child(game)
	var metro: Node3D=game.region.metro
	var tested: Dictionary={}
	var acres: Dictionary={}
	var groves: Dictionary={}
	var bale_count:=0
	var far:=0
	var furrows:=Vector2i.ZERO
	for p: Vector2 in [Vector2(-4800,3320),Vector2(-3140,2900),Vector2(-1220,3290),Vector2(80,4000),Vector2(-5420,4000),Vector2(-4450,1750),Vector2(-2250,2780),Vector2(65,3220)]:
		for i in 55:
			game.update_streaming(Vector3(p.x,30.,p.y),Vector3.ZERO)
			await process_frame
		for key: Vector2i in metro.horizon:
			if metro.horizon[key].has_node("Distant woodland canopy"): far+=1
		for key: Vector2i in metro.residents:
			if tested.has(key): continue
			tested[key]=true
			var tile:Node3D=metro.residents[key]
			var crops:Vector2i=tile.get_meta("crop_counts",Vector2i.ZERO)
			furrows+=crops
			bale_count+=int(tile.get_meta("hay_rolls",0))
			var rows:MeshInstance3D=tile.get_node_or_null("Corn rows and cut hay windrows")
			check((crops!=Vector2i.ZERO)==(rows!=null),"Row counts and visible mesh disagree")
			if rows!=null:
				check(rows.mesh.get_surface_count()==1 and rows.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"Crop batching or shadow budget changed")
				var gates:Array=tile.get_meta("rural_lanes",[])+metro.destination_lanes+metro.home_approaches
				for q:Vector2 in tile.get_meta("crop_samples",[]):
					var id:=BIO.field_at(q)
					check(id>=0 and not PLAN.water(q) and metro.clearance(q)>8. and ACCESS.nearest(q,gates)>4.8,"Crop encroaches at "+str(q))
					acres[id]=true
			var canopy:Array=tile.get_meta("biome_sites",[])
			check(canopy.size()<=112,"Woodland instance budget exceeded")
			if canopy.size()>=63:
				groves[key]=true
				check(tile.has_node("Close forest floor and marsh banks"),"Dense grove lacks floor cover")
			for q:Vector2 in canopy:
				check(BIO.field_at(q,4.)<0 and not PLAN.water(q) and metro.clearance(q)>=18.,"Canopy enters the rows, water, or road")
	check(acres.size()==BIO.FIELDS.size(),"Not all fields produced visible rows: "+str(acres.keys()))
	check(furrows.x>4000 and furrows.y>1200 and bale_count>50,"Not enough corn, windrows, or hay rolls")
	check(groves.size()>=8 and far>=6,"Insufficient dense or distant woodland")
	print("FARM_COUNTRY ",("PASS" if errors==0 else "FAIL"),": ",acres.size()," fields, ",furrows," row sections, ",bale_count," bales, ",groves.size()," dense cells, ",far," distant canopy observations")
	quit(int(errors>0))
