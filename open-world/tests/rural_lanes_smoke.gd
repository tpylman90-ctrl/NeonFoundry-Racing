extends SceneTree
const WORLD:=preload("res://scripts/world/practice_world.gd")
const ACCESS:=preload("res://scripts/world/rural_access.gd")
const M:=preload("res://scripts/world/metro_plan.gd")
var failed:=false
func _initialize()->void: run.call_deferred()
func check(ok:bool,label:String)->void:
    if ok: return
    failed=true
    push_error(label)
func inspect(world:Node3D,lane:Dictionary,metro:bool)->float:
    var points:PackedVector2Array=lane.line
    var dist:=0.
    check(points[0].distance_to(lane.site)>8. and points[-1].distance_to(lane.site)>7.,"Access ends before the building.")
    var is_connected:float=world.region.metro.clearance(points[0]) if metro else world.region.road_clearance(points[0])
    check(is_connected<=-.01 and is_connected>=-1.76,"Dirt starts at paved road edge.")
    for i in range(1,points.size()):
        check(not M.water(points[i]),"Open lane avoids rivers and lakes.")
        var a:float=world.region.drive_ground(points[i-1])
        var b:float=world.region.drive_ground(points[i])
        var m:=points[i-1].distance_to(points[i])
        check(absf(b-a)/m<.25,"Ground-following grade.")
        dist+=m
    return dist
func run()->void:
    var world:=WORLD.new()
    root.add_child(world)
    var metro:Node3D=world.region.metro
    var legacy:Array=world.region.regional_lanes
    var area:Array=[]
    var distance:=0.
    for lane in legacy:
        distance+=inspect(world,lane,false)
    for k:Vector2i in metro.parcels:
        var rect:=Rect2(Vector2(k)*M.TILE,Vector2.ONE*M.TILE)
        if not M.in_metro(rect.get_center()) or M.district(rect.get_center())=="TRINITY CENTER": continue
        var host:=Node3D.new()
        var plants:Dictionary={"oak_full":[]}
        var paths:Array=metro._plots(host,k,rect,plants)
        for lane in paths:
            distance+=inspect(world,lane,true)
            area.append(lane)
        host.free()
    print("COUNTRY_LANES regional=%d metro=%d distance_m=%.1f"%[legacy.size(),area.size(),distance])
    check(legacy.size()>=12 and area.size()>=140,"Meaningful access road coverage.")
    if not area.is_empty():
        var q:Vector2=area[0].site
        for i in 55: world.update_streaming(Vector3(q.x,0.,q.y),Vector3.ZERO)
        var host:Node3D=metro.residents.get(Vector2i((q/M.TILE).floor()))
        check(host!=null and host.has_node("Rural access lanes"),"Dirt mesh is mounted with target lot.")
        if host!=null and host.has_node("Rural access lanes"):
            var view:MeshInstance3D=host.get_node("Rural access lanes")
            check(view.mesh.get_surface_count()==1 and view.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"One opaque dirt batch per tile with shadows off.")
            print("COUNTRY_LANE_SAMPLE first=%s | metres=%.1f | district=%s | to=%s"%[area[0].entry,area[0].entry.distance_to(q),M.district(q),q])
    var sample:=""
    for lane in area:
        var p:Vector2=lane.site
        if M.district(p)=="PRAIRIE COLONIES" and p.y>2300. and p.y<3600. and lane.entry.distance_to(p)>38.:
            sample="COUNTRY_LANE_PRAIRIE entry=%s | site=%s"%[lane.entry,p]
            break
    print(sample)
    print("RURAL_LANES_SMOKE: %s"%["FAIL" if failed else "PASS"])
    quit(int(failed))
