extends SceneTree
const WORLD := preload("res://scripts/world/practice_world.gd")
const BASE := preload("res://tests/city_life_baseline.gd")
const PLAN := preload("res://scripts/world/city_layout.gd")
const RP := preload("res://scripts/world/region_plan.gd")

func _initialize() -> void:
    run.call_deferred()

func geometry_matches(a: Node3D,b: Node3D) -> bool:
    if a.live_counts!=b.live_counts:
        return false
    for kind in a.batches.size():
        var am: MultiMesh=a.batches[kind].multimesh
        var bm: MultiMesh=b.batches[kind].multimesh
        for i in range(a.live_counts[kind]):
            if not am.get_instance_transform(i).is_equal_approx(bm.get_instance_transform(i)):
                return false
            if not am.get_instance_color(i).is_equal_approx(bm.get_instance_color(i)):
                return false
            if not am.get_instance_custom_data(i).is_equal_approx(bm.get_instance_custom_data(i)):
                return false
    for i in range(a.fleet.size()):
        if not is_equal_approx(a.fleet[i].meters,b.fleet[i].meters):
            return false
    return true

func run() -> void:
    var w := WORLD.new()
    root.add_child(w)
    var current: Node3D=w.street_life
    var baseline := BASE.new()
    root.add_child(baseline)
    baseline.set_process(false)
    current.set_process(false)
    baseline.pedestrians=current.pedestrians.duplicate(true)
    var old := PackedInt64Array()
    var fresh := PackedInt64Array()
    var route := PackedVector2Array()
    for edge in PLAN.edges():
        for i in range(20):
            route.append(edge.a.lerp(edge.b,float(i)/19.))
    for path_name in RP.ROUTES:
        route.append_array(RP.path(path_name))
    var n := route.size()
    for i in n:
        var p := route[i]
        var dir := (route[(i+1)%n]-p).normalized()*28.0
        baseline.focus_on(Vector3(p.x,0,p.y),Vector3(dir.x,0,dir.y))
        current.focus_on(Vector3(p.x,0,p.y),Vector3(dir.x,0,dir.y))
        baseline.courier_lane=p.y<430 and i%3==0
        current.courier_lane=baseline.courier_lane
        var start := Time.get_ticks_usec()
        if i%2==0:
            baseline.advance(1./60.)
            old.append(Time.get_ticks_usec()-start)
            start=Time.get_ticks_usec()
            current.advance(1./60.)
            fresh.append(Time.get_ticks_usec()-start)
        else:
            current.advance(1./60.)
            fresh.append(Time.get_ticks_usec()-start)
            start=Time.get_ticks_usec()
            baseline.advance(1./60.)
            old.append(Time.get_ticks_usec()-start)
        if not geometry_matches(current,baseline):
            push_error("Visible transforms/color or simulated time diverged at %s: %s vs %s"%[p,current.live_counts,baseline.live_counts])
            quit(1)
            return
    old.sort()
    fresh.sort()
    print("CITY_LIFE_WORK: PASS | semantic identity at %d samples | old p50/p95 %d/%d us, new %d/%d us"%[n,old[n/2],old[floori(n*.95)],fresh[n/2],fresh[floori(n*.95)]])
    quit()
