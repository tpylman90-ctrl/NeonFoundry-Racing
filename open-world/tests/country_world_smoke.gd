extends SceneTree
const CITY:=preload("res://scripts/world/practice_world.gd")
const P:=preload("res://scripts/world/metro_plan.gd")
const PARK:=preload("res://scripts/world/trailer_parks.gd")
var failed:=false
func _initialize()->void: run.call_deferred()
func check(ok:bool,label:String)->void:
    if not ok:
        failed=true
        push_error(label)
func run()->void:
    var w:=CITY.new()
    root.add_child(w)
    var m:Node3D=w.region.metro
    print("COUNTRY_NEW_LAYOUT metro_metres=%.1f routes=%d site_access=%d trailers=%d"%[m.route_meters,P.ROUTES.size(),m.destination_lanes.size(),m.trailer_lots.size()])
    check(m.landmarks.size()==6 and m.destination_lanes.size()==m.landmarks.size(),"All six Metro landmarks have an arrival road.")
    for lane in m.destination_lanes:
        var line:PackedVector2Array=lane.line
        print("COUNTRY_SITE %s | %s -> %s | %d samples"%[lane.name,line[0],line[-1],line.size()])
        check(m.clearance(line[0])<-.03,"Arrival lane begins at road for "+lane.name)
        check(line[-1].distance_to(lane.destination)<=64.,"Arrival lane leads to actual landmark apron.")
    var loop_count:=0
    var biome_assets:={}
    for park in P.TRAILER_PARKS:
        var path:=P.path(park.loop,true)
        var stem:=P.path(park.entry,true)
        check(path[0]==path[-1] and stem[-1]==path[0],"Park has both accessible entry and loop.")
        var homes:Array=m.trailer_lots.filter(func(x:Dictionary)->bool: return x.park==loop_count)
        print("COUNTRY_PARK %s | homes=%d | entry=%s closed=%s"%[park.name,homes.size(),stem[0],path[0]==path[-1]])
        check(homes.size()>=14,"Park has a real set of trailer homes.")
        for lot in homes:
            check(m.clearance(lot.at)>12. and park.bounds.has_point(lot.at) and PARK.reserved(lot.at),"Home right of way.")
        loop_count+=1
        var q:Vector2=park.center
        for i in 52: w.update_streaming(Vector3(q.x,0,q.y),Vector3.ZERO)
        check(not m.find_children("Trailer footprints","StaticBody3D",true,false).is_empty(),"Park bodies stream in.")
        check(not m.find_children("Park entrance sign","MultiMeshInstance3D",true,false).is_empty(),"Signs are mounted.")
        for n in m.find_children("Library_*","MultiMeshInstance3D",true,false):
            biome_assets[n.name]=true
        check(m.residents.size()<=25 and m.horizon.size()<=24,"Streaming cap retained.")
    print("COUNTRY_LIBRARY_ASSETS %s"%[biome_assets.keys()])
    check(biome_assets.size()>=5,"Original library models actually mounted in country tiles.")
    var high:=0.
    for x in range(-4900,-3900,30):
        for z in range(1890,4300,50):
            var q:=Vector2(x,z)
            var delta:=absf(P.country_relief(q,m.clearance(q)))
            if m.clearance(q)<=0.: check(delta<.00001,"Relief must not alter the road surface.")
            high=maxf(high,delta)
    check(high>2.0,"New rural variation beyond the shoulder.")
    print("COUNTRY_WORLD_SMOKE: %s | new relief %.2f m"%["FAIL" if failed else "PASS",high])
    quit(int(failed))
