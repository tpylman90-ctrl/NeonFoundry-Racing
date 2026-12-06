extends SceneTree
const CITY:=preload("res://scripts/world/practice_world.gd")
const P:=preload("res://scripts/world/metro_plan.gd")
const SHORE:=preload("res://scripts/world/metro_shore.gd")
const ACCESS:=preload("res://scripts/world/rural_access.gd")
const ROUTES:=["Willowbank Road","Meadow Run","Cottonwood Lane","Eastbank Neighborhood Way","Mill Creek Road","Mill Creek Village Lane"]
var failed:=false
func _initialize()->void: run.call_deferred()
func check(condition:bool,why:String)->void:
    if not condition:
        failed=true
        push_error(why)

func run()->void:
    var world:=CITY.new()
    root.add_child(world)
    var metro:Node3D=world.region.metro
    var tiles:={}
    var yards:=0
    var served:=0
    var fences:=0
    var water_surfaces:=0
    var far_roads:=0
    var dist:=0.
    var grades:=0.
    var sites:=0
    for id:String in ROUTES:
        var line:=P.path(id,true)
        for i in range(1,line.size()):
            var a:=line[i-1]
            var b:=line[i]
            check(world.region.on_road((a+b)*.5),"New pavement registers with driving map.")
            check(SHORE.distance((a+b)*.5)>8.,id+" cuts too close to the bank.")
            dist+=a.distance_to(b)
            grades=maxf(grades,absf(world.region.drive_ground(a)-world.region.drive_ground(b))/a.distance_to(b))
    check(grades<.24 and dist>4000.,"Local streets are connected drivable lengths.")
    for p:Vector2 in [Vector2(-754,2900),Vector2(-769,3542),Vector2(-852,4368),Vector2(150,3180),Vector2(-3370,3740),Vector2(-4630,2550)]:
        for j in 50:
            world.update_streaming(Vector3(p.x,25.,p.y),Vector3.ZERO)
        for key:Vector2i in metro.residents:
            if tiles.has(key): continue
            tiles[key]=true
            var host:Node3D=metro.residents[key]
            var homes:Array=host.get_meta("served_homes",[])
            var lanes:Array=host.get_meta("rural_lanes",[])
            var local_yards:Array=host.get_meta("neighborhood_yards",[])
            var fenced:int=host.get_meta("yard_fences",0)
            for home:Dictionary in homes:
                check(lanes.any(func(lane:Dictionary)->bool:return lane.site==home.p), "No unserved generated house.")
            if not local_yards.is_empty():
                check(host.has_node("Neighborhood lawns"),"Lawn geometry exists.")
                var fence:MultiMeshInstance3D=host.get_node_or_null("Neighborhood fences")
                if fence!=null:
                    check(fence.cast_shadow==0 and fenced==fence.multimesh.instance_count and fenced<=900,"One bounded, shadow-free fence batch.")
            var surface:MeshInstance3D=host.get_node_or_null("Trinity and Elm continuous water")
            if surface!=null:
                water_surfaces+=1
                check(surface.cast_shadow==0 and surface.mesh.get_surface_count()==1,"One water surface, shadows off.")
                var arr:=surface.mesh.surface_get_arrays(0)
                var bounds:=Rect2(Vector2(key)*P.TILE,Vector2.ONE*P.TILE).grow(.015)
                for v:Vector3 in arr[Mesh.ARRAY_VERTEX]:
                    check(absf(v.y-SHORE.LEVEL)<.001 and bounds.has_point(Vector2(v.x,v.z)),"Water elevation and tile clipping.")
            yards+=local_yards.size()
            served+=homes.size()
            fences+=fenced
            if not local_yards.is_empty(): sites+=1
        for key in metro.horizon:
            var host:Node3D=metro.horizon[key]
            if host.has_node("Metro highway ribbons"): far_roads+=1
        check(metro.residents.size()<=25 and metro.horizon.size()<=24,"Existing resident and horizon limits.")
    var open_samples:=0
    for z in range(2400,4820,8):
        var center:=Vector2(P.river_x(z),z)
        var k:=Vector2i((center/P.TILE).floor())
        var bounds:=Rect2(Vector2(k)*P.TILE,Vector2.ONE*P.TILE)
        if metro.visual_ground(center,bounds)<SHORE.LEVEL: open_samples+=1
    check(open_samples>=280,"Continuous submerged centerline.")
    check(served>100 and yards>80 and sites>24 and fences>1000 and water_surfaces>10 and far_roads>10,"Broad rather than single-tile coverage.")
    print("RIVER_DISTRICTS %s | %.2f km added at %.1f%% max grade | %d sampled residential lots with %d lawns in %d tiles | %d fence pieces | %d water tiles, %d visible far road instances sampled | %d wet center samples"%["FAIL" if failed else "PASS",dist/1000.,grades*100.,served,yards,sites,fences,water_surfaces,far_roads,open_samples])
    quit(int(failed))
