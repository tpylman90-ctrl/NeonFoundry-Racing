extends SceneTree
const CITY:=preload("res://scripts/world/practice_world.gd")
const ART:=preload("res://scripts/world/metro_landmarks.gd")
var failed:=false
func _initialize()->void: run.call_deferred()
func check(ok:bool,msg:String)->void:
    if not ok:
        failed=true
        push_error(msg)
func vec(p:Vector3)->Array:
    return [p.x,p.y,p.z]
func run()->void:
    var world:=CITY.new()
    root.add_child(world)
    var metro:Node3D=world.region.metro
    check(metro.landmarks.size()==6,"All six signature sites were placed.")
    var shape_rows:={}
    var pieces:=0
    for site in metro.landmarks:
        check(ART.acceptable(world.region,metro.clearance,site.p,site.w),"Reservation must avoid road, shoreline and tile boundaries.")
        var geometry:=ART.shape(site,world.region)
        var rows:={}
        var count:=0
        var envelope:Rect2=site.rect.grow(1.)
        for layer in ["shell","glass","trim","sign","green"]:
            var output:=[]
            count+=geometry[layer].size()
            for node in geometry[layer]:
                var t:Transform3D=node[0]
                var c:Color=node[1]
                for x:float in [-.5,.5]:
                    for y:float in [-.5,.5]:
                        for z:float in [-.5,.5]:
                            var p:=t*Vector3(x,y,z)
                            check(envelope.has_point(Vector2(p.x,p.z)),"Fixture escaped %s footprint at %s"%[site.name,p])
                output.append([vec(t.origin),vec(t.basis.x),vec(t.basis.y),vec(t.basis.z),[c.r,c.g,c.b]])
            var key:String={"shell":"far","glass":"glass","trim":"detail","sign":"light","green":"turf"}[layer]
            rows[key]=output
        check(count>=55 and count<=625,"Distinct but bounded landmark geometry.")
        pieces+=count
        var key:=str(site.id)
        var point:Vector2=site.p
        var sign_rows:=[]
        shape_rows[key]={"center":[point.x,point.y],"inward":[0.,1.],"width":site.w.x,"depth":site.w.y,"height":site.h,
            "name":site.name,"shapes":rows,"signs":sign_rows}
        for i in 27:
            world.update_streaming(Vector3(point.x,95.,point.y),Vector3.ZERO)
        var host:Node3D=metro.residents.get(site.key)
        if host==null:
            check(false,"Landmark did not stream in.")
            continue
        var venue:=host.get_node_or_null(NodePath(site.name))
        check(venue!=null,"Sight and collision of "+site.name+" stream with the district.")
        check(host.find_children("*","Light3D",true,false).is_empty(),"No new real-time lights.")
        print("METRO_DISTRICT %s | %.1f, %.1f | %d parts | %d reserved hulls"%[site.name,point.x,point.y,count,geometry.hulls.size()])
    for j in 28: world.update_streaming(Vector3(-2440.,18.,3895.),Vector3.ZERO)
    var shore:Node3D=metro.residents.get(Vector2i(-10,15))
    check(shore!=null and shore.find_child("Elm Shore timber pier",true,false)!=null,"Shoreline pier streams without encroaching on the roads.")
    for j in 8: world.update_streaming(Vector3(0.,0.,35.),Vector3.ZERO)
    check(metro.residents.is_empty() and metro.horizon.is_empty(),"Return to original city detaches Metroplex details.")
    var path:=OS.get_environment("FOUNDRY_DISTRICTS_STUDY")
    if not path.is_empty():
        var file:=FileAccess.open(path,FileAccess.WRITE)
        file.store_string(JSON.stringify(shape_rows))
    print("METRO_DISTRICTS_SMOKE: %s | %d landmarks | %d build pieces"%["FAIL" if failed else "PASS",metro.landmarks.size(),pieces])
    quit(1 if failed else 0)
