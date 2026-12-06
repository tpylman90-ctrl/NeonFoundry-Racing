extends SceneTree

const CITY := preload("res://scripts/world/practice_world.gd")
const PLAN := preload("res://scripts/world/city_layout.gd")
const INFILL := preload("res://scripts/world/city_infill.gd")
const BLOCK := preload("res://scripts/world/city_blocks.gd")
const BATCH := preload("res://scripts/world/city_batch.gd")
var failed := false

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool,msg: String) -> void:
    if not ok:
        failed=true
        push_error(msg)

func run() -> void:
    var world := CITY.new()
    root.add_child(world)
    var kinds := {}
    var districts := {}
    var lots := []
    var buildings := []
    var active_cells := 0
    var area := 0.
    for c in world.block_data:
        var data: Dictionary=world.block_data[c]
        var original := BLOCK.profile(c)
        original.buildings.append_array(original.annex.buildings)
        var held := INFILL.occupied(original,data.urban)
        check(data.infill.size()<=2,"Per-block infill budget.")
        active_cells+=int(not data.infill.is_empty())
        for building in data.buildings:
            buildings.append({"x":building.position.x,"z":building.position.z,"w":building.bounds.x,"h":building.bounds.y})
        for p in data.infill:
            check(INFILL.clear(p.center,p.size,held),"Infill at %s blocks an existing road, lot, park, landmark or shop."%p.center)
            held.append((p.box as Rect2).grow(3.))
            area+=p.size.x*p.size.y
            kinds[p.style]=kinds.get(p.style,0)+1
            districts[p.district]=districts.get(p.district,0)+1
            lots.append({"x":p.center.x,"z":p.center.y,"w":p.size.x,"h":p.size.y,"type":INFILL.TYPES[p.style],"d":PLAN.LABELS[p.district]})
    var surfaces := 0
    var compare_routes := []
    for edge in world.roads:
        compare_routes.append([edge.a.x,edge.a.y,edge.b.x,edge.b.y,edge.width])
    for mesh in world.get_children():
        if str(mesh.name).begins_with("Pavement_"):
            check(mesh.multimesh.use_custom_data,"Every straight paved road batch contains shader coordinates.")
            surfaces+=mesh.multimesh.instance_count
    check(surfaces==(world.roads.size()-1)+4,"Every normal span and every Skyway ramp section is mapped.")
    world.set_realism(true)
    for view in world.legacy_road_paint:
        check(not view.visible,"Daylight should not double-draw lane paint.")
    world.set_realism(false)
    for view in world.legacy_road_paint:
        check(view.visible,"Night still has original painted lines.")
    check(districts.size()==5 and kinds.size()==5 and active_cells>=26,"Coverage across all five districts with all five frontage types.")
    check(lots.size()>=48,"Substantial infill, not just press row.")
    print("CITYWIDE_INFILL: %s | %d lots in %d blocks, %.0f m² of frontages, %d painted road spans, %s"%[
        "FAIL" if failed else "PASS",lots.size(),active_cells,area,surfaces,kinds])
    var path:=OS.get_environment("CITYWIDE_MAP_JSON")
    if not path.is_empty():
        var file:=FileAccess.open(path,FileAccess.WRITE)
        file.store_string(JSON.stringify({"lots":lots,"buildings":buildings,"roads":compare_routes,"count":lots.size(),"cells":active_cells,"area":area}))
    quit(1 if failed else 0)
