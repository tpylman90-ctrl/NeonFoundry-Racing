extends SceneTree
const REGION := preload("res://scripts/world/greater_region.gd")
const PATH := preload("res://scripts/world/region_plan.gd")
const POOL := preload("res://scripts/world/visual_tile_pool.gd")
var passed := true

func _initialize() -> void:
    run.call_deferred()

func check(value: bool,msg: String) -> void:
    if not value:
        passed=false
        push_error("VISUAL_POOL: "+msg)

func run() -> void:
    var region := REGION.new()
    root.add_child(region)
    for i in 28:
        region.stream(Vector2(-1030,1300),Vector2(-1030,1300))
    var loop := PATH.path("Juniper Pass")
    var back := loop.duplicate()
    back.reverse()
    for route in [loop,back,loop]:
        for i in range(1,route.size()):
            var from: Vector2=route[i-1]
            var to: Vector2=route[i]
            var n := maxi(1,ceili(from.distance_to(to)/4.))
            for j in n:
                var at := from.lerp(to,float(j)/n)
                region.stream(at,at)
    check(region.recycled.entries.size()<=6 and region.scatter.recycled.entries.size()<=12,"Inactive resource budget")
    for key in region.recycled.entries:
        check(region.recycled.entries[key].get_parent()==null and not region.recycled.entries[key].is_inside_tree(),"Detached lots cannot render or collide")
    for key in region.scatter.recycled.entries:
        check(region.scatter.recycled.entries[key].get_parent()==null and not region.scatter.recycled.entries[key].is_inside_tree(),"Detached foliage cannot render")
    var identity_lots: int=region.recycled.hits
    var identity_foliage: int=region.scatter.recycled.hits
    check(identity_lots>0 and identity_foliage>0,"Revisited scenery reuses exact nodes")
    var standalone := POOL.new(1)
    var old := Node3D.new()
    region.add_child(old)
    standalone.put(region,Vector2i.ZERO,old)
    check(standalone.take(Vector2i.ZERO)==old,"Pool returns the exact node")
    old.free()
    var keep := region.recycled
    var green := region.scatter.recycled
    region.free()
    check(keep.entries.is_empty() and green.entries.is_empty(),"World teardown frees all detached scenery")
    print("VISUAL_POOL_SMOKE %s | same-node reuse %d lots and %d foliage tiles"%["PASS" if passed else "FAIL",identity_lots,identity_foliage])
    quit(0 if passed else 1)
