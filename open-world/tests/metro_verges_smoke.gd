extends SceneTree
const CITY:=preload("res://scripts/world/practice_world.gd")
const VERGE:=preload("res://scripts/world/metro_verges.gd")
const P:=preload("res://scripts/world/metro_plan.gd")
var failed:=false

func _initialize()->void: run.call_deferred()

func check(ok:bool,label:String)->void:
    if not ok:
        push_error(label)
        failed=true

func run()->void:
    var world:=CITY.new()
    root.add_child(world)
    var metro:Node3D=world.region.metro
    var totals:={"frontage":0,"shoulder":0,"trees":0,"fixtures":0,"crosswalks":0}
    var type_tiles:={}
    var downtown_start:=0.
    for key in metro.parcels:
        var paint:Array=[]
        var trees:Dictionary={"oak_full":[]}
        var design:=VERGE.add(metro,metro.parcels[key],paint,trees)
        var counts:Dictionary=design[2]
        for label in counts:
            totals[label]+=counts[label]
        if not design[0][0].is_empty():
            type_tiles[key]=true
        var v:PackedVector3Array=design[0][0]
        for corner in v:
            var at:=Vector2(corner.x,corner.z)
            check(metro.clearance(at)>=-.015,"Paving did not enter a traffic lane: %s"%at)
            check(not P.water(at),"Paving does not extend over water.")
        if key.x==4 and key.y in [9,10,11,12,13]:
            downtown_start+=counts.frontage
        check(paint.size()<=160,"Bounded crossings per tile")
    var local_count:=0
    for c in world.block_data:
        for prop in world.block_data[c].sidewalk:
            for t in world.block_data[c].sidewalk[prop]:
                if absf(t.origin.x)<16. and t.origin.z<320.:
                    local_count+=1
    print("STREET_DETAIL metro_tiles=%d frontage_sides=%d shoulder_sides=%d trees=%d fixture_groups=%d crossings=%d north_flight_lab_frontage=%d foundry_props=%d"%[type_tiles.size(),totals.frontage,totals.shoulder,totals.trees,totals.fixtures,totals.crosswalks,downtown_start,local_count])
    check(totals.frontage>1000 and totals.shoulder>3000 and totals.trees>120,"Map-scale street coverage.")
    check(totals.crosswalks>=12,"Intersection crossings present.")
    check(local_count>=22,"Foundry Avenue street objects passed road and hull checks.")
    check(downtown_start>120,"Both Flight Lab street edges receive paving right out of spawn.")
    for j in 55: world.update_streaming(Vector3(1050.,9.,2700.),Vector3(0,0,66))
    var meshes:=metro.find_children("Metro sidewalks and shoulders","MeshInstance3D",true,false)
    check(meshes.size()>9,"New layers visible in the Flight Lab area.")
    check(metro.find_children("*","Light3D",true,false).is_empty(),"No additional real-time lighting.")
    check(metro.residents.size()<=25 and metro.horizon.size()<=24,"Existing streaming caps stay intact.")
    print("METRO_VERGES_SMOKE: %s"%["FAIL" if failed else "PASS"])
    quit(int(failed))
