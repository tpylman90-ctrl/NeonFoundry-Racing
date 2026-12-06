extends SceneTree
const WORLD := preload("res://scripts/world/practice_world.gd")
const R := preload("res://scripts/world/region_plan.gd")
const SPEED := 44.
const STEP := 3.75
const CITY_ROUTE := [Vector2(0,28),Vector2(0,172),Vector2(0,348),Vector2(-165,348),Vector2(-355,348),
    Vector2(-355,172),Vector2(-165,172),Vector2(0,172),Vector2(0,348),Vector2(0,540),
    Vector2(170,540),Vector2(345,540),Vector2(345,736),Vector2(535,736),Vector2(535,932)]
var samples: Array[float]=[]
var builds: Array[float]=[]
var signature := 1469598103
var peak_city := 0
var peak_plants := 0
var peak_region := 0

func _initialize() -> void:
    run.call_deferred()

func q(values: Array[float],f: float) -> float:
    if values.is_empty():
        return 0.
    var a := values.duplicate()
    a.sort()
    return a[clampi(ceili(a.size()*f)-1,0,a.size()-1)]

func sign_set(values: Array, offset: int) -> void:
    var cells := values.duplicate()
    cells.sort()
    for c in cells:
        signature=posmod(signature*16777619+c.x*17+c.y*77+offset,2147483629)
    signature=posmod(signature*16777619+cells.size()+offset,2147483629)

func stage(w: Node3D, path: PackedVector2Array) -> void:
    for j in range(1,path.size()):
        var a: Vector2=path[j-1]
        var b: Vector2=path[j]
        var factor: int=maxi(1,ceili(a.distance_to(b)/STEP))
        var d: Vector2=(b-a).normalized()*SPEED
        for i in range(factor):
            var p := a.lerp(b,float(i)/factor)
            w.last_attach_ms=0.
            var t := Time.get_ticks_usec()
            w.update_streaming(Vector3(p.x,0,p.y),Vector3(d.x,0,d.y))
            samples.append((Time.get_ticks_usec()-t)/1000.)
            if w.last_attach_ms>0.:
                builds.append(w.last_attach_ms)
            sign_set(w.resident.keys(),1)
            sign_set(w.region.active.keys(),13)
            sign_set(w.region.scatter.residents.keys(),29)
            peak_city=maxi(peak_city,w.resident.size())
            peak_region=maxi(peak_region,w.region.active.size())
            peak_plants=maxi(peak_plants,w.region.scatter.residents.size())
            await process_frame

func run() -> void:
    var w := WORLD.new()
    var t := Time.get_ticks_usec()
    root.add_child(w)
    var boot := (Time.get_ticks_usec()-t)/1000.
    var city := PackedVector2Array(CITY_ROUTE)
    var reversed := city.duplicate()
    reversed.reverse()
    await stage(w,city)
    await stage(w,reversed)
    await stage(w,city)
    var west := R.path("Cedar Avenue")
    west.append_array(R.path("Foundry Beltway"))
    west.append_array(R.path("Juniper Pass"))
    west.append_array(R.path("Summit Parkway").slice(3))
    var west_back := west.duplicate()
    west_back.reverse()
    await stage(w,west)
    await stage(w,west_back)
    var report := {"samples":samples.size(),"residency_signature":signature,"startup_ms":boot,
      "median_update_ms":q(samples,.50),"p95_update_ms":q(samples,.95),"p99_update_ms":q(samples,.99),
      "total_update_ms":samples.reduce(func(sum,item):return sum+item,0.),
      "city_cold_count":builds.size(),"p95_city_cold_ms":q(builds,.95),
      "peak_city":peak_city,"peak_regional_lots":peak_region,"peak_plants":peak_plants,
      "region_cache_peak":w.region.recycled.peak if "recycled" in w.region else 0,
      "foliage_cache_peak":w.region.scatter.recycled.peak if "recycled" in w.region.scatter else 0,
      "reused_foliage":w.region.scatter.recycled.hits if "recycled" in w.region.scatter else 0,
      "reused_lots":w.region.recycled.hits if "recycled" in w.region else 0}
    print("VISUAL_WORK ",JSON.stringify(report))
    quit()
