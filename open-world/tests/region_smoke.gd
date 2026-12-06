extends SceneTree
const P := preload("res://scripts/world/region_plan.gd")
const WORLD := preload("res://scripts/world/practice_world.gd")
const LOT := preload("res://scripts/world/region_lots.gd")
const PROFILE := preload("res://scripts/market/progress.gd")
const TRIAL := preload("res://scripts/world/region_trial.gd")
var failed := false

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool,description: String) -> void:
    if not ok:
        failed=true
        push_error(description)

func run() -> void:
    var game := WORLD.new()
    root.add_child(game)
    var lengths := 0.
    var high := 0.
    var graph := {}
    for key: String in P.ROUTES:
        var points := P.path(key)
        lengths+=P.length(points)
        for i in range(points.size()-1):
            var a := points[i]
            var b := points[i+1]
            if not graph.has(a):
                graph[a]=[]
            if not graph.has(b):
                graph[b]=[]
            graph[a].append(b)
            graph[b].append(a)
            high=maxf(high,game.elevation(Vector3(a.x,0.,a.y)))
            if a.distance_to(b)>.5:
                check(absf(P.elevation(a)-P.elevation(b))/a.distance_to(b)<.36,"One road segment is too steep: "+key)
    var todo: Array=[Vector2(-540,348)]
    var linked := {}
    while not todo.is_empty():
        var n: Vector2=todo.pop_back()
        if linked.has(n):
            continue
        linked[n]=true
        todo.append_array(graph[n])
    check(linked.size()==graph.size(),"Every new road joins the connected region")
    check(linked.has(Vector2(-540,932)) and linked.has(Vector2(-355,1110)),"The new network joins three old city intersections")
    check(lengths>6300. and high>45.,"The map adds kilometres of roads and a real mountain grade")
    # Sample physics entrances at craft height, and keep the city wall closed between them.
    await physics_frame
    var space := game.get_world_3d().direct_space_state
    for gate: Vector2 in P.JUNCTIONS:
        var along := Vector3.RIGHT if gate.x==-555. else Vector3.FORWARD
        var at := Vector3(gate.x,.66,gate.y)
        for offset: float in [-3.,0.,3.]:
            var d := Vector3.UP.cross(along)*offset
            var ray := PhysicsRayQueryParameters3D.create(at-along*11.+d,at+along*11.+d)
            check(space.intersect_ray(ray).is_empty(),"City barrier crossed open throat %s"%gate)
    var lot_counts := {}
    var lots := LOT.layout()
    for lot in lots:
        lot_counts[lot.kind]=lot_counts.get(lot.kind,0)+1
        var p: Vector2=lot.p
        for x: float in [-.49,0.,.49]:
            for z: float in [-.49,0.,.49]:
                var sample := p+Vector2(x*lot.w,z*lot.d)
                check(not game.region.on_road(sample,.15),"Building footprint crosses road: %s %s %s"%[lot.kind,lot.id,lot.p])
    for i in range(lots.size()):
        for j in range(i+1,lots.size()):
            var a: Dictionary=lots[i]
            var b: Dictionary=lots[j]
            var spread: Vector2=(a.p-b.p).abs()
            check(spread.x>(a.w+b.w)*.5 or spread.y>(a.d+b.d)*.5,"Lots overlap: %s %s/%s %s"%[a.kind,a.p,b.kind,b.p])
    var peak := 0
    for key: String in P.ROUTES:
        for p in P.path(key):
            for i in 3:
                game.update_streaming(Vector3(p.x,0,p.y),Vector3.ZERO)
            peak=maxi(peak,game.region.active.size())
    check(peak>0 and peak<18,"District lots are culled by distance")
    var save_path := "user://region-test-%d.cfg"%Time.get_ticks_usec()
    var profile := PROFILE.new(save_path)
    var trial := TRIAL.new()
    trial.start()
    trial.tick(P.START,2.,profile)
    check(trial.stage==0 and trial.running,"Finish alone cannot award a lap")
    for gate in trial.gates:
        check(game.region.on_road(gate),"Checkpoint is on the race surface")
        trial.tick(gate,4.,profile)
    check(not trial.running and is_equal_approx(profile.redline_best,50.),"Full ordered lap writes the time")
    var loaded := PROFILE.new(save_path)
    check(is_equal_approx(loaded.redline_best,50.) and not loaded.record_redline(70.),"Restart restores the saved personal best")
    check(loaded.earn(50) and is_equal_approx(PROFILE.new(save_path).redline_best,50.),"City economy preserves the record")
    DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
    print("REGION_SMOKE: %s | %.2f km added, %.2f km circuit, %.1f m road elevation, %d peak regional blocks, %s" % ["FAIL" if failed else "PASS",lengths/1000.,P.length(P.path("Redline Park Circuit"))/1000.,high,peak,lot_counts])
    quit(1 if failed else 0)
