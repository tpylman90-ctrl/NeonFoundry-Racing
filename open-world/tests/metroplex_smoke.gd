extends SceneTree
const P:=preload("res://scripts/world/metro_plan.gd")
const CITY:=preload("res://scripts/world/practice_world.gd")
const OLD:=preload("res://scripts/world/region_plan.gd")
var failed:=false
func _initialize()->void: run.call_deferred()
func check(condition:bool,msg:String)->void:
    if not condition:
        failed=true
        push_error(msg)

func run()->void:
    var world:=CITY.new()
    root.add_child(world)
    var metro:Node3D=world.region.metro
    var graph:={}
    var road_lines:=[]
    var crossings:=0
    var steepest:=0.0
    var grade_here:=""
    var duplicate:={}
    for id in P.ROUTES:
        var points:=P.path(id,true)
        var view:=[]
        for p:Vector2 in P.path(id):
            view.append([p.x,p.y])
        road_lines.append({"name":id,"kind":P.ROUTES[id][1],"line":view})
        for i in range(1,points.size()):
            var a:=points[i-1]
            var b:=points[i]
            if not graph.has(a): graph[a]=[]
            if not graph.has(b): graph[b]=[]
            graph[a].append(b)
            graph[b].append(a)
            var order:=[a,b]
            order.sort()
            var key:=str(order)
            check(not duplicate.has(key),"Duplicate paved segment "+str(id))
            duplicate[key]=true
            var pos:=(a+b)*.5
            check(world.region.on_road(pos),"Road missing for "+str(id))
            var h:float=world.region.drive_ground(pos)
            if P.in_river(pos):
                crossings+=1
                check(h>2.1,"Road deck clears water.")
            if a.distance_to(b)>1.0:
                var f:float=world.region.drive_ground(a)
                var g:float=world.region.drive_ground(b)
                var grade:=absf(f-g)/a.distance_to(b)
                if grade>steepest:
                    steepest=grade
                    grade_here="%s %s → %s (%.2f → %.2f)"%[id,a,b,f,g]
    var seen:={}
    var todo:=[Vector2(-1040,407)]
    while not todo.is_empty():
        var at:Vector2=todo.pop_back()
        if seen.has(at): continue
        seen[at]=true
        todo.append_array(graph.get(at,[]))
    check(seen.size()==graph.size(),"All Metroplex roads form one connected network")
    check(seen.has(Vector2(-582,1280)) and seen.has(Vector2(400,1280)),"North and East links connect to the original map.")
    check(steepest<.38,"Max paved grade must remain drivable: %.3f at %s"%[steepest,grade_here])
    check(crossings>=20 and metro.route_meters>33000.,"A real river crossing network and dramatic increase in road distance.")
    check(metro.residents.size()==0,"Core garage does not preload distant scenery.")
    var roam:=[Vector2(0,28),Vector2(-2320,350),Vector2(-4800,2010),Vector2(-4900,3860),Vector2(-2565,4730),Vector2(-2720,3870),Vector2(-512,3140),Vector2(925,3045),Vector2(1970,4195),Vector2(2380,1620),Vector2(0,28)]
    for pt:Vector2 in roam:
        for j in 61:
            world.update_streaming(Vector3(pt.x,72.,pt.y),Vector3(39.,0,0))
        check(metro.residents.size()<=metro.LIMIT and metro.horizon.size()<=metro.FAR_LIMIT,"Hot-set meshes never scale with total map size.")
        check(metro.get_child_count()==metro.residents.size()+metro.horizon.size(),"Exited tiles are detached from renderer and physics.")
    check(metro.peak==metro.LIMIT and metro.peak_horizon==metro.FAR_LIMIT and metro.residents.is_empty() and metro.horizon.is_empty(),"Travel warms the bounded rings and returning to garage evicts all new scenery.")
    var path:=OS.get_environment("FOUNDRY_METRO_MAP")
    if not path.is_empty():
        var f:=FileAccess.open(path,FileAccess.WRITE)
        var legacy:=[]
        for id in OLD.ROUTES:
            var line:=[]
            for p:Vector2 in OLD.path(id):
                line.append([p.x,p.y])
            legacy.append(line)
        var pins:=[]
        for k in P.PINS:
            var p:Vector2=P.PINS[k][0]
            pins.append([P.PINS[k][2],p.x,p.y,P.PINS[k][1].to_html(false)])
        var river:=[]
        for z in range(2255,4940,25):
            river.append([P.river_x(z),z])
        f.store_string(JSON.stringify({"roads":road_lines,"legacy":legacy,"river":river,"pins":pins,"meters":metro.route_meters,"peak":metro.peak,"horizon":metro.peak_horizon}))
    print("METROPLEX_SMOKE: %s | %.2f km new roads, %d named routes, %d river-deck samples, %.1f%% maximum grade, %d near + %d horizon peak"%[
        "FAIL" if failed else "PASS",metro.route_meters/1000.,P.ROUTES.size(),crossings,steepest*100,metro.peak,metro.peak_horizon])
    quit(1 if failed else 0)
