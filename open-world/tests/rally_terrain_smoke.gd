extends SceneTree
## Test the existing terrain, not any future landing gear.
const CITY := preload("res://scripts/world/practice_world.gd")
const MAP := preload("res://scripts/world/metro_plan.gd")
const ART := preload("res://scripts/world/rally_terrain.gd")
var failures:=0

func _initialize()->void:run.call_deferred()
func check(ok:bool,why:String)->void:
	if not ok: failures+=1;push_error(why)

func stream(world:Node3D,p:Vector2,h:float)->void:
	for i in 57:
		world.update_streaming(Vector3(p.x,h,p.y),Vector3.ZERO)
		await process_frame

func grade(world:Node3D,q:Vector2)->float:
	var dy:=Vector2(world.region.drive_ground(q+Vector2(2.,0.))-world.region.drive_ground(q-Vector2(2.,0.)),
		world.region.drive_ground(q+Vector2(0.,2.))-world.region.drive_ground(q-Vector2(0.,2.)))
	return dy.length()/4.

func run()->void:
	var world:=CITY.new()
	root.add_child(world)
	var metro:Node3D=world.region.metro
	var material:ShaderMaterial=metro.metro_grass
	for uniform_name in ["ironcap_area","copper_area","chalk_area"]:
		check(material.get_shader_parameter(uniform_name) is Vector4,"Missing region material envelope")
	check(material.get_shader_parameter("rally_micro")==ART.SURFACE,"Original surface atlas not connected")
	var tested_road:=0
	for key:String in MAP.ROUTES:
		var line:=MAP.path(key,true)
		for i in range(0,line.size(),3):
			for area:int in ART.AREAS.size():
				if not ART.bounds(area).grow(40.).has_point(line[i]):continue
				var edge:=float(MAP.ROUTES[key][0])*.5
				var across:=line[maxi(0,i-1)].direction_to(line[mini(line.size()-1,i+1)]).orthogonal()
				for side in [-1.,0.,1.]:
					var p:Vector2=line[i]+across*side*(edge+1.)
					check(is_zero_approx(ART.relief(p,metro.clearance(p))),"Terrain pass raised pavement or the shoulder: "+key)
					tested_road+=1
	check(tested_road>=60,"Road protection wasn't exercised at the new patches")
	for i in ART.AREAS.size():
		var row:Array=ART.AREAS[i]
		var at:Vector2=row[0]
		var name_:String=row[2]
		var far:=at+Vector2(730.,0.) if i!=1 else at-Vector2(730.,0.)
		await stream(world,far,110.)
		var id:Vector2i=metro._key(at)
		var horizon:Node3D=metro.horizon.get(id)
		check(is_instance_valid(horizon) and horizon.has_node("Prairie terrain"),"No distant terrain at "+name_)
		if is_instance_valid(horizon) and horizon.has_node("Prairie terrain"):
			var h:MeshInstance3D=horizon.get_node("Prairie terrain")
			check(h.get_child_count()==0,"Far terrain owns physics at "+name_)
		await stream(world,at,22.)
		var center:Node3D=metro.residents.get(id)
		check(is_instance_valid(center),name_+" did not stream at ground level")
		if center==null: continue
		check(center.has_node("Prairie terrain"),name_+" has no detailed terrain")
		var terrain:MeshInstance3D=center.get_node("Prairie terrain")
		check(terrain.mesh.surface_get_array_len(0)>=1089 and terrain.get_child_count()>0,"Missing finer geometry or terrain collider")
		var relief_min:=INF
		var relief_max:=-INF
		var props:=0
		var outcrops:=0
		for node:Node3D in metro.residents.values():
			props+=int(node.get_meta("rally_habitat_count",0))
			outcrops+=int(node.get_meta("rally_outcrops",0))
		check(outcrops>=4,"Major rock formations missing at "+name_)
		check(props>=16,"Surface dressing missing on "+name_)
		var calm:=0
		var rough:=0
		var worst:=0.0
		var last:=Vector2(INF,INF)
		for z in range(-56,57,7):
			for x in range(-63,64,7):
				var q:=at+Vector2(x,z)
				if MAP.water(q) or metro.clearance(q)<19.:continue
				var raw:=ART.relief(q,metro.clearance(q))
				relief_max=maxf(relief_max,raw);relief_min=minf(relief_min,raw)
				var s:=grade(world,q)
				if calm<7 and s<.18 and q.distance_to(last)>11.:
					var ground_y:float=world.region.drive_ground(q)
					var hit:Dictionary=world.get_world_3d().direct_space_state.intersect_ray(
						PhysicsRayQueryParameters3D.create(Vector3(q.x,ground_y+2.1,q.y),Vector3(q.x,ground_y-3.,q.y)))
					if hit.is_empty():continue
					var collider:Node=hit.collider
					if collider==null or collider.get_parent()==null or collider.get_parent().name!="Prairie terrain":continue
					worst=maxf(worst,absf((hit.position as Vector3).y-ground_y))
					calm+=1
					last=q
				elif s>.25: rough+=1
		check(relief_max-relief_min>=4.0,"Patch still flat: "+name_)
		check(rough>=4 and calm>=5,"Need both sculpted ground and flatter footholds: "+name_)
		check(worst<.75,"Rendered and analytical terrain disagree at gentler footholds: "+name_)
		print("RALLY ",name_," relief ",snappedf(relief_max-relief_min,.1),"m | ",calm," footholds | ",rough," steeper samples | worst contact delta ",snappedf(worst,.01),"m | ",props," ground fittings | ",outcrops," fractured outcrops")
	print("RALLY_TERRAIN: ","FAIL" if failures else "PASS"," | ",tested_road," protected road samples")
	quit(int(failures>0))
