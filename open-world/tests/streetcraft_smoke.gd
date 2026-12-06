extends SceneTree
const CITY := preload("res://scripts/world/practice_world.gd")
const DETAIL := preload("res://scripts/world/street_detail.gd")
const INFILL := preload("res://scripts/world/city_infill.gd")
var failed := false

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool,message: String) -> void:
    if not ok:
        failed=true
        push_error(message)

func vec(v: Vector3) -> Array:
    return [v.x,v.y,v.z]

func run() -> void:
    var world := CITY.new()
    root.add_child(world)
    var total := 0
    var sign_count := 0
    var count_mesh := 0
    var peak := 0
    var lots := 0
    var seen_styles := {}
    var seen_signs := {}
    var frames := {}
    var old_preview := "--v33-preview" in OS.get_cmdline_user_args()
    for cell in world.block_data:
        var row: Dictionary=world.block_data[cell]
        var mesh: ArrayMesh=row.street_signs
        if mesh!=null:
            count_mesh+=1
            check(mesh.get_surface_count()==1 and mesh.surface_get_array_len(0)==row.sign_count*6,"One atlas material and two triangles per sign")
        total+=row.detail_added
        peak=maxi(peak,row.detail_added)
        sign_count+=row.sign_count
        for site in row.infill:
            lots+=1
            seen_styles[site.style]=true
            var model := {"far":[],"detail":[],"light":[],"glass":[],"turf":[],"hulls":[],"streetscape_signs":[]}
            INFILL.decorate(site,model,not old_preview)
            var existing: int=model.detail.size()
            DETAIL.add_lot(site,model,not old_preview)
            var rect: Rect2=site.box.grow(.10)
            for index in range(existing,model.detail.size()):
                var t: Transform3D=model.detail[index][0]
                for x: float in [-.5,.5]:
                    for z: float in [-.5,.5]:
                        var corner := t*Vector3(x,0,z)
                        check(rect.has_point(Vector2(corner.x,corner.z)),"Detail trim escaped a reserved sidewalk lot")
            for sign in model.streetscape_signs:
                var center: Vector3=sign[0]
                seen_signs[sign[4]]=true
                check(rect.has_point(Vector2(center.x,center.z)),"Placard escaped its lot")
            var key:=str(site.style)
            if (not frames.has(key)) or (site.width>frames[key].width and site.district in [0,2,3]):
                var out := {}
                for material in ["far","detail","light","glass","turf"]:
                    var rows := []
                    for node in model[material]:
                        var xf: Transform3D=node[0]
                        var tint: Color=node[1]
                        rows.append([vec(xf.origin),vec(xf.basis.x),vec(xf.basis.y),vec(xf.basis.z),[tint.r,tint.g,tint.b]])
                    out[material]=rows
                var signs := []
                for sign in model.streetscape_signs:
                    signs.append([vec(sign[0]),vec(sign[1]),vec(sign[2]),[sign[3].x,sign[3].y],sign[4]])
                frames[key]={"center":[site.center.x,site.center.y],"inward":[site.inward.x,site.inward.y],"width":site.width,"depth":site.depth,"shapes":out,"signs":signs,"style":INFILL.TYPES[site.style]}
    check(lots==66 and seen_styles.size()==5,"All v32 infill sites receive the five authored detail families")
    check(total>1900 and peak<290,"Enough distinct authored elements while bounding each block workload")
    check(sign_count>135 and seen_signs.size()>=22,"Placards are legible and actually varied across the city")
    check(count_mesh==35,"At most one print batch per inhabited block")
    for cell in world.resident:
        var node: Node3D=world.resident[cell]
        check(node.find_children("*","Light3D",true,false).is_empty(),"Detail introduces no real-time lights")
    var save := OS.get_environment("STREETCRAFT_SCENES")
    if not save.is_empty():
        var f:=FileAccess.open(save,FileAccess.WRITE)
        f.store_string(JSON.stringify(frames))
    root.remove_child(world)
    world.free()
    var base := CITY.new()
    base.street_details_enabled=false
    root.add_child(base)
    for cell in base.block_data:
        var r: Dictionary=base.block_data[cell]
        check(r.detail_added==0 and r.street_signs==null,"The comparison can remove the new layer fully")
    print("STREETCRAFT_SMOKE: %s | %d lots, %d detail pieces (peak +%d/block), %d signs (%d designs), %d active sign-blocks"%[
        "FAIL" if failed else "PASS",lots,total,peak,sign_count,seen_signs.size(),count_mesh])
    quit(1 if failed else 0)
