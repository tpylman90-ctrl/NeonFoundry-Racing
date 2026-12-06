extends SceneTree
const CITY := preload("res://scripts/world/practice_world.gd")
const INFILL := preload("res://scripts/world/city_infill.gd")
var failed := false
func _initialize() -> void:
    run.call_deferred()
func check(ok:bool,msg:String) -> void:
    if not ok:
        failed=true
        push_error(msg)
func model(p:Dictionary,enhanced:bool)->Dictionary:
    var d:={"far":[],"glass":[],"detail":[],"light":[],"turf":[],"hulls":[]}
    INFILL.decorate(p,d,enhanced)
    return d
func overlaps(point:Vector3,shapes:Array) -> bool:
    for item in shapes:
        var at:Vector3=item[0]
        var size:Vector3=item[1]
        var r:=AABB(at-size*.5,size)
        if r.has_point(point):
            return true
    return false
func run() -> void:
    var world:=CITY.new()
    root.add_child(world)
    var recesses:=0
    var sites:=0
    var detail:=0
    var roof_boxes:=0
    var civic:=0
    var peaks:=0
    for cell in world.block_data:
        var c:Dictionary=world.block_data[cell]
        var add:=0
        for p in c.infill:
            sites+=1
            var q:Vector2=p.inward
            var coord:Vector2=p.center
            var b:=Basis(Vector3(q.y,0,-q.x),Vector3.UP,Vector3(q.x,0,q.y))
            var o:=Vector3(coord.x,0,coord.y)
            var w:float=p.width
            var h:float=p.depth
            var legacy:=model(p,false)
            var next:=model(p,true)
            add+=next.detail.size()-legacy.detail.size()
            roof_boxes+=next.far.size()-legacy.far.size()
            var lot:Rect2=p.box.grow(.17)
            for kind in ["far","detail","glass","turf"]:
                for item in next[kind]:
                    var xf:Transform3D=item[0]
                    for x:float in [-.5,.5]:
                        for y:float in [-.5,.5]:
                            for z:float in [-.5,.5]:
                                var v:=xf*Vector3(x,y,z)
                                check(lot.has_point(Vector2(v.x,v.z)),"New frontage geometry escapes its lot: %s, %s" %[lot,v])
            if p.style in [2,3]:
                civic+=1
                continue
            var bands:=4 if w>=30. else (3 if w>=23. else 2)
            var pitch:=w*.94/bands
            for n in bands:
                var x:float=(n-(bands-1)*.5)*pitch
                var off:float=float(posmod(int(p.seed)+n*7,4))*.43
                var before_face:=h*.17+off-h*.255
                var face:=h*.17+minf(off,h*.075-.24)-h*.255
                var x_door:float=x+(0. if p.style==1 else pitch*.21)
                var was_inside:=o+b*Vector3(x_door,1.7,before_face+.22)
                var inside:=o+b*Vector3(x_door,1.7,face+.22)
                var back:=o+b*Vector3(x_door,1.7,face+1.20)
                check(overlaps(was_inside,legacy.hulls) and not overlaps(inside,next.hulls),"Entry must be a true recess compared with the v33 collision mesh")
                check(overlaps(back,next.hulls),"Recess ends at a solid wall; no entering scenery-only shops")
                recesses+=1
        detail+=add
        peaks=maxi(peaks,add)
    var cross:=world.get_node("Boulevard crossings") as MultiMeshInstance3D
    var advanced:=cross.multimesh.instance_count
    root.remove_child(world)
    world.free()
    var old:=CITY.new()
    old.built_form_enabled=false
    root.add_child(old)
    var original: MultiMeshInstance3D=old.get_node("Boulevard crossings")
    var new_marks:=advanced-original.multimesh.instance_count
    check(sites==66 and civic==23 and recesses>=110,"Every lot upgraded and substantial structural coverage")
    check(detail>1000 and roof_boxes>540 and peaks<=160,"Preserve bounded workloads as façade depth increases")
    check(new_marks>=110,"Additional markings placed only on connected junction arms")
    print("BUILT_FORM_SMOKE: %s | %d lots, %d true portals, %d civic sites, %d structural boxes, %d trim elements (peak +%d/block), %d road markings"%[
        "FAIL" if failed else "PASS",sites,recesses,civic,roof_boxes,detail,peaks,new_marks])
    quit(1 if failed else 0)
