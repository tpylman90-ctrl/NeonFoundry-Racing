extends SceneTree
const WORLD:=preload("res://scripts/world/practice_world.gd")
const PLAN:=preload("res://scripts/world/metro_plan.gd")
const REG:=preload("res://scripts/world/region_plan.gd")
const HOME:=preload("res://scripts/housing/home_catalog.gd")
const FORGE:=preload("res://scripts/world/forge_sites.gd")
const A:=preload("res://scripts/world/rural_access.gd")
var fails:=0
func _initialize()->void: run.call_deferred()
func check(v:bool,n:String)->void:
    if not v: fails+=1;push_error(n)
func lane_check(h:Dictionary,lane:Dictionary,r:Node3D,gap:Callable)->void:
    var line:PackedVector2Array=lane.line
    check(line.size()>5 and h.entry==line[0] and h.parking==line[-1],"Home has a full matching driveway.")
    check(float(gap.call(line[0]))<0.02 and float(gap.call(line[0]))>-1.9,"Driveway starts at the road deck edge.")
    check(h.p.distance_to(line[-1])>4.6 and not (h.rect as Rect2).has_point(line[-1]),"Driveway ends outside the building.")
    for i in range(1,line.size()):
        var p:=line[i];var a:=line[i-1]
        check(absf(r.drive_ground(p)-r.drive_ground(a))/p.distance_to(a)<.226,"Approach grade under 22.6%.")
        check(not PLAN.water(p),"Dry access.")
    check(not HOME.reserves(h.rect) and not FORGE.reserves(h.rect),"No property overlaps story footprints.")
func run()->void:
    var world:=WORLD.new()
    root.add_child(world)
    var r:Node3D=world.region
    var m:Node3D=r.metro
    var legacy:=0
    for h in r.roadfront_homes:
        var found:Array=r.regional_lanes.filter(func(a:Dictionary):return a.site==h.p)
        check(found.size()==1,"Every legacy house is built from a single access.")
        if not found.is_empty():lane_check(h,found[0],r,r._major_clearance)
        legacy+=1
    for lots in r.parcel.values():
        check(not lots.any(func(a:Dictionary):return a.kind=="house"),"Legacy random house rows no longer spawn.")
    var metros:=0
    var route_homes:=0
    var material_tiles:=0
    var visited:={}
    for k:Vector2i in m.parcels:
        var bounds:=Rect2(Vector2(k)*PLAN.TILE,Vector2.ONE*PLAN.TILE)
        var district:=PLAN.district(bounds.get_center())
        if district in ["TRINITY CENTER","STOCKYARD FREIGHT","AVIATION COMMONS"] or not PLAN.in_metro(bounds.get_center()):continue
        var host:=Node3D.new()
        var result:Array=m._plots(host,k,bounds,{"oak_full":[]})
        var homes:Array=host.get_meta("served_homes",[])
        check(homes.size()==result.size(),"Rural building and driveway counts match in "+str(k))
        for h:Dictionary in homes:
            var match_:Array=result.filter(func(a:Dictionary):return a.site==h.p)
            check(match_.size()==1,"Every Metro house has a matching drive.")
            if not match_.is_empty():lane_check(h,match_[0],r,m.clearance)
            if not match_.is_empty() and match_[0].route=="West Hollow County Lane":route_homes+=1
        metros+=homes.size()
        host.free()
    check(route_homes>=6 and legacy>=9 and metros>=100,"Road-based homes populate both regions and West Hollow.")
    var point:=Vector3(1050,4.,2625)
    for i in 53:world.update_streaming(point,Vector3.ZERO)
    for host:Node3D in m.residents.values():
        var roads:MeshInstance3D=host.get_node_or_null("Aged asphalt from Surface Library")
        if roads!=null:
            material_tiles+=1
            var mat:=roads.mesh.surface_get_material(0) as StandardMaterial3D
            check(mat!=null and mat.albedo_texture!=null and mat.albedo_texture.get_width()==512,"Aged asphalt is connected to rendered road geometry.")
    var tile:Node3D=m.residents.get(Vector2i(4,10))
    check(tile!=null and tile.has_node("V45Art_metro_roadside") and tile.has_node("V45Art_front_bay") and tile.has_node("V45Art_front_prism") and tile.has_node("V45Surface_sidewalk"),"All art sets appear in actual Trinity streamed tile.")
    check(material_tiles>=1 and m.residents.size()<=25 and m.horizon.size()<=24,"Selected art loaded without expanding streaming limits.")
    print("ROADFRONTS_SMOKE ",legacy," Cedar homes, ",metros," Metro homes, ",route_homes," West Hollow samples, ",material_tiles," material tiles, failures=",fails)
    quit(int(fails>0))
