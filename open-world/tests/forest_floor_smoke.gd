extends SceneTree
const GAME := preload("res://scripts/world/practice_world.gd")
const BIO := preload("res://scripts/world/biome_plan.gd")
const PLAN := preload("res://scripts/world/metro_plan.gd")
const FF := preload("res://scripts/world/forest_floor.gd")
const ACCESS := preload("res://scripts/world/rural_access.gd")
var failures := 0

func _initialize() -> void: run.call_deferred()

func verify(ok:bool,reason:String)->void:
	if ok: return
	failures+=1
	push_error(reason)

func run()->void:
	var game:=GAME.new()
	root.add_child(game)
	var metro:Node3D=game.region.metro
	var areas:Dictionary={}
	var totals:=PackedInt32Array();totals.resize(FF.FAMILY.size())
	for p:Vector2 in [Vector2(-5396.,4023.),Vector2(-2255.,4520.),Vector2(-1640.,4020.),Vector2(-640.,4390.),Vector2(150.,4440.)]:
		for j in 57:
			game.update_streaming(Vector3(p.x,25.,p.y),Vector3.ZERO)
			await process_frame
		var groups:=0
		for k:Vector2i in metro.residents:
			var tile:Node3D=metro.residents[k]
			var n:=tile.get_node_or_null("Woodland floor pockets")
			if n==null: continue
			groups+=1
			if areas.has(k): continue
			areas[k]=true
			var counts:PackedInt32Array=tile.get_meta("forest_floor_counts")
			var sites:Array=tile.get_meta("forest_floor_sites")
			verify(sites.size()<=FF.LIMIT and n.get_child_count()<=FF.FAMILY.size(),"Tile exceeded foliage budget")
			var count:=0
			for i in counts.size():
				totals[i]+=counts[i]
				count+=counts[i]
			verify(count==sites.size(),"Mesh count and anchor count disagree")
			for batch:MultiMeshInstance3D in n.get_children():
				verify(batch.multimesh.mesh.get_surface_count()==1 and batch.cast_shadow==0 and batch.visibility_range_end<=262.,"Woodland dressing cannot create extra surfaces or shadows")
			var paths:Array=tile.get_meta("rural_lanes",[])+metro.destination_lanes+metro.home_approaches
			for q:Vector2 in sites:
				verify(not PLAN.water(q) and BIO.field_at(q,2.)<0 and metro.clearance(q)>5. and ACCESS.nearest(q,paths)>4.,"Dressing encroaches into existing water, crops or access at "+str(q))
		verify(groups>=4,"No connected forest-floor pockets near "+str(p))
	for i in totals.size():
		verify(totals[i]>=10,"Family is absent or rare: "+FF.FAMILY[i])
	print("FOREST_FLOOR ", "PASS" if failures==0 else "FAIL", " | ",areas.size()," dressed cells | ",totals)
	quit(int(failures>0))
