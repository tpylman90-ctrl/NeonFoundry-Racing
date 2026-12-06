extends SceneTree
const WORLD := preload("res://scripts/world/practice_world.gd")
const PLAN := preload("res://scripts/world/city_layout.gd")
const LIBRARY := preload("res://scripts/world/city_street_library.gd")
const NIGHT := preload("res://scripts/world/afterdark_circuit.gd")
const ARCH := preload("res://scripts/world/city_architecture.gd")
var failed := false

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, message: String) -> void:
    if not ok:
        failed = true
        push_error("Open-road regression: "+message)

func run() -> void:
    var scene := WORLD.new()
    root.add_child(scene)
    var graph := {}
    var length := 0.0
    var bridges := 0
    for e in scene.roads:
        if not graph.has(e.a):
            graph[e.a] = []
        if not graph.has(e.b):
            graph[e.b] = []
        graph[e.a].append(e.b)
        graph[e.b].append(e.a)
        length += (e.a as Vector2).distance_to(e.b)
        bridges += int(e.kind=="canal")
    var seen := {PLAN.START:true}
    var queue: Array = [PLAN.START]
    while not queue.is_empty():
        var p = queue.pop_front()
        for q in graph[p]:
            if not seen.has(q):
                seen[q] = true
                queue.append(q)
    var choices := 0
    for p in graph:
        choices += int(graph[p].size()>=3)
    check(seen.size()==50 and graph.size()==50,"All 49 intersections are reachable from the garage")
    check(scene.roads.size()>=65 and choices>=25,"Network has real navigation choices and cycles")
    check(length>=12000. and bridges>=4,"City coverage and bridge count")
    check(scene.block_data.size()==36,"36 separate city streaming blocks")
    var hero := scene.get_node_or_null("Foundry01")
    check(hero != null,"Hand-built Foundry street exists")
    if hero != null:
        var meshes := hero.find_children("*","MeshInstance3D",true,false)
        check(meshes.size()==1,"Foundry street uses one static mesh")
        if meshes.size()==1:
            check((meshes[0] as MeshInstance3D).mesh.get_surface_count()<=12,"Foundry material budget")

    check(scene.get_node_or_null("Exchange signal spire") != null,"Exchange spire exists")
    check(scene.get_node_or_null("Canal water") != null,"Waterway surface exists")
    var variants := {}
    var clusters := 0
    var night_total := 0
    var node_budget := 0
    for block in scene.block_data.values():
        var plan: Dictionary=block.night
        clusters += plan.labels.size()
        node_budget=maxi(node_budget,plan.props.size())
        for key in plan.props:
            variants[key]=true
            night_total += plan.props[key].size()
    for resident in scene.resident.values():
        check(resident.find_children("*","Light3D",true,false).is_empty(),"No live lighting in street kits")
    check(NIGHT.meshes.size()==60,"Five twelve-piece Blender packs import")
    check(variants.size()>=54 and clusters==5 and night_total>=150,"Every district is fitted and the reusable kit is exercised")
    check(node_budget<=16,"Original street kit draw batches stay bounded per cell")
    print("AFTERDARK_SMOKE: %d kit meshes, %d used, %d placements, %d hubs, max %d groups/cell"%[
        NIGHT.meshes.size(),variants.size(),night_total,clusters,node_budget])
    var model_count := 0
    var arch_choices := {}
    var arch_names: Array=[]
    var glass_windows := 0
    var highest := 0.
    for block in scene.block_data.values():
        glass_windows+=block.glass_count
        model_count+=block.buildings.size()
        for art in block.buildings:
            arch_choices[art.name]=true
            highest=maxf(highest,art.height)
            var p: Vector3=art.position
            check(ARCH.safe(Vector2(p.x,p.z),art.bounds),"Building lot protects road, water and shop access: "+art.name)
            if art.signature: arch_names.append(art.name)
    for district in ARCH.BANK:
        for preset in district:
            check(arch_choices.has(preset[0]),"The map features "+preset[0])
    check(arch_names.size()==5,"Five custom landmark sites were reserved")
    check(model_count>=165 and arch_choices.size()==40,"The map uses a substantial range of new building profiles")
    check(highest>=108. and glass_windows>=2100,"Tall signatures and a citywide window layer")
    print("CITY_ARCHITECTURE: %d buildings, %d unique profiles, %d signature sites, %d window groups, %.1f m tallest envelope"%[
        model_count,arch_choices.size(),arch_names.size(),glass_windows,highest])
    var maximum_detail := 0
    var total_catalog := 0
    var peak_catalog := 0
    var kinds := {}
    var finish_count := {}
    for data in scene.block_data.values():
        var props: Dictionary = data.props
        finish_count[data.finish] = true
        var in_cell := 0
        for id in props:
            kinds[id] = true
            in_cell += props[id].size()
            for tr: Transform3D in props[id]:
                var p := Vector2(tr.origin.x,tr.origin.z)
                for e in scene.roads:
                    var near := Geometry2D.get_closest_point_to_segment(p,e.a,e.b)
                    check(p.distance_to(near) > e.width*.5,"Street asset origin is outside the road: "+id)
        total_catalog += in_cell
        peak_catalog=maxi(peak_catalog,in_cell)
    check(kinds.size()==LIBRARY.KIT.size(),"All street kit assets are placed in the map")
    check(finish_count.size()==5,"Every district has a distinct material palette")
    check(total_catalog>=175 and peak_catalog<=45,"Roadside and park coverage stays within the block budget")
    var models := 0
    var max_model_triangles := 0
    for id in LIBRARY.KIT:
        var m := LIBRARY._mesh(id)
        check(m!=null,"Street model loads: "+id)
        if m==null: continue
        models += 1
        var triangles := 0
        for surface in range(m.get_surface_count()):
            var a := m.surface_get_arrays(surface)
            triangles += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX]!=null else a[Mesh.ARRAY_VERTEX].size())/3
        max_model_triangles=maxi(max_model_triangles,triangles)
    check(max_model_triangles<=4500,"Every new model fits the mobile triangle budget")
    print("CITY_STREET_ASSETS: %d models, %d placed props, max %d props/cell, max %d tris/model"%[
        models,total_catalog,peak_catalog,max_model_triangles])

    for data in scene.block_data.values():
        maximum_detail = maxi(maximum_detail,data.detail.size()+data.light.size())
    check(maximum_detail<=1100,"Street props remain within the per-block instance budget")
    check(is_equal_approx(scene.elevation(Vector3(-355,0,436)),14.),"Skyway reaches 14 m")
    check(is_zero_approx(scene.elevation(Vector3(-165,0,436))),"Parallel ground road remains flat")
    check(is_zero_approx(scene.elevation(Vector3(-355,0,540))),"Skyway returns to road height before the junction")
    var track := [PLAN.START,Vector2(0,28),Vector2(0,172),Vector2(0,348),Vector2(-165,348),
        Vector2(-355,348),Vector2(-355,540),Vector2(-165,540),Vector2(0,540),Vector2(170,540),
        Vector2(345,540),Vector2(535,540),Vector2(535,736),Vector2(535,932),Vector2(535,1110),
        Vector2(345,1110),Vector2(170,1110),Vector2(0,1110),Vector2(-165,1110),Vector2(-355,1110),
        Vector2(-540,1110),Vector2(-540,932),Vector2(-540,736),Vector2(-540,540),Vector2(-540,348),
        Vector2(-540,172),Vector2(-540,28),Vector2(-355,28),Vector2(-165,28),Vector2(0,28),PLAN.START]
    for i in range(20):
        scene.update_streaming(Vector3(0,0,PLAN.START.y),Vector3.ZERO)
    var peak := 0
    var visited := {}
    for i in track.size()-1:
        var a: Vector2 = track[i]
        var b: Vector2 = track[i+1]
        check(graph[a].has(b),"Tour uses only real links: %s > %s"%[a,b])
        var vector := (b-a).normalized()
        var steps := ceili(a.distance_to(b)/(.826))
        for step in range(steps+1):
            var p := a.lerp(b,float(step)/steps)
            scene.update_streaming(Vector3(p.x,0,p.y),Vector3(vector.x*49.56,0,vector.y*49.56))
            peak = maxi(peak,scene.resident.size())
            visited[PLAN.district(p)] = true
            if step%16==0:
                await process_frame
    check(visited.size()==5,"Tour touches all five named districts")
    check(scene.crossings>=15 and scene.late_crossings==0,"No late facade activation during 178 km/h tuned graph traversal")
    check(peak<=20 and scene.resident.size()<scene.block_data.size(),"Only nearby street details remain resident")
    var dest := OS.get_environment("CITY_MAP_JSON")
    if not dest.is_empty():
        var f := FileAccess.open(dest,FileAccess.WRITE)
        var links: Array = []
        for e in scene.roads:
            links.append([e.a.x,e.a.y,e.b.x,e.b.y,e.kind])
        f.store_string(JSON.stringify({"xs":PLAN.X,"zs":PLAN.Z,"links":links,
            "meters":length,"junctions":graph.size()-1,"bridges":bridges,"choices":choices,"peak":peak,
            "crossings":scene.crossings,"late":scene.late_crossings}))
    if not failed:
        print("CITY_NETWORK_SMOKE: PASS | %d intersections | %d links | %.2f km | %d bridges | %d crossings, %d late | peak %d/36 detail blocks"%[
            graph.size()-1,scene.roads.size(),length/1000.,bridges,scene.crossings,scene.late_crossings,peak])
    print("CITY_ART_BUDGET: peak %d detail instances per block"%maximum_detail)
    scene.queue_free()
    await process_frame
    quit(1 if failed else 0)
