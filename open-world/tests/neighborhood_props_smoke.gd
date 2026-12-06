extends SceneTree
const CITY:=preload("res://scripts/world/practice_world.gd")
const KIT:=preload("res://scripts/world/street_prop_models.gd")
const PLAN:=preload("res://scripts/world/metro_plan.gd")
const PROPS:=preload("res://scripts/world/neighborhood_props.gd")
const ACCESS:=preload("res://scripts/world/rural_access.gd")
var failed:=false
var kinds:Dictionary={}
var max_triangles:=0
func _initialize()->void: run.call_deferred()
func check(ok:bool,label:String)->void:
    if ok: return
    failed=true
    push_error(label)

func run()->void:
    var world:=CITY.new()
    root.add_child(world)
    for id in KIT.MODEL_RADIUS:
        var raw:=KIT.compile(id,0)
        check(raw[0].size()>35 and raw[3].size()>105,"Reusable viable model: "+id)
    var m:Node3D=world.region.metro
    var count:=0
    var lab_shelter:=false
    var bins:={}
    var roles:={}
    for pos:Vector2 in [Vector2(1050,2620),Vector2(1100,3200),Vector2(-3800,2060),Vector2(-4450,2870),Vector2(-2460,3735),Vector2(1740,4290),Vector2(2250,1800)]:
        for j in 53:
            world.update_streaming(Vector3(pos.x,8.,pos.y),Vector3.ZERO)
        for key in m.residents:
            if bins.has(key): continue
            var host:Node3D=m.residents[key]
            var sites:Array=host.get_meta("prop_sites",[])
            if sites.is_empty(): continue
            var mesh:MeshInstance3D=host.get_node_or_null("Neighborhood props")
            check(mesh!=null and mesh.mesh.get_surface_count()==1,"Combined opaque tile mesh exists.")
            if mesh!=null:
                max_triangles=maxi(max_triangles,int(mesh.get_meta("kit_triangles")))
            check(sites.size()<=PROPS.LIMIT,"Finite prop budget.")
            var dist:=PLAN.district((Vector2(key)+Vector2.ONE*.5)*PLAN.TILE)
            for s in sites:
                check(PROPS.road_clear(s.id,Vector2(s.p.x,s.p.z),m.clearance,host.get_meta("rural_lanes",[])),"Model footprint clear of both road types.")
                if s.id=="shelter" and absf(s.p.x-1064.)<4. and absf(s.p.z-2605.)<4.: lab_shelter=true
                kinds[s.id]=int(kinds.get(s.id,0))+1
                roles[dist]=int(roles.get(dist,0))+1
                count+=1
            bins[key]=true
    check(lab_shelter,"A new transit stop is just up the road from Flight Lab.")
    var core:=0
    for cell in world.block_data:
        var rows:Array=[]
        PROPS.city(rows,world.block_data[cell].infill,world.roads)
        core+=rows.size()
    check(core>=80,"Original city's sidewalk plan contains varied objects.")
    check(kinds.size()>=26 and count>600 and bins.size()>=62,"Meaningful coverage and variety.")
    check(kinds.has("shelter") and kinds.has("stacked_pallets") and kinds.has("mailbox"),"Passenger, freight and rural identities are all present.")
    check(max_triangles<=KIT.TRIANGLE_CAP,"Dense cell geometry stays bounded.")
    print("NEIGHBORHOOD_KIT %d model types | %d populated sampled metro tiles | %d prop placements | %d core placements planned | busiest sampled tile %d triangles | %s"%[kinds.size(),bins.size(),count,core,max_triangles,roles])
    print("NEIGHBORHOOD_PROPS_SMOKE: %s"%["FAIL" if failed else "PASS"])
    quit(int(failed))
