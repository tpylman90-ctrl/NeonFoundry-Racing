extends SceneTree
const CITY := preload("res://scripts/world/practice_world.gd")
const PLAN := preload("res://scripts/world/city_layout.gd")
const REGION := preload("res://scripts/world/region_plan.gd")
const SHOPS := preload("res://scripts/market/street_shops.gd")
const LIFE := preload("res://scripts/world/city_life.gd")
var failed := false

func _initialize() -> void:
    run.call_deferred()

func check(okay: bool,msg: String) -> void:
    if not okay:
        failed=true
        push_error(msg)

func run() -> void:
    var game := CITY.new()
    root.add_child(game)
    var life: Node3D=game.street_life
    check(life.routes.size()>15 and life.fleet.size()>35,"Five city districts have a varied circuit of ambient traffic")
    check(life.pedestrians.size()>75,"Sidewalk walkers distributed beyond the starter corridor")
    var limits: Array=LIFE.LIMITS
    var visits := [Vector2(0,100),Vector2(-350,280),Vector2(24,509),Vector2(360,647),Vector2(-140,860),Vector2(-800,321),Vector2(-152,1358)]
    var peak_road := 0
    var peak_walk := 0
    for p: Vector2 in visits:
        for j in 10:
            game.update_streaming(Vector3(p.x,0,p.y),Vector3.ZERO)
            life.advance(3.0)
            check(life.live_counts[0]<=limits[0] and life.live_counts[1]<=limits[1] and life.live_counts[2]<=limits[2],"Road traffic stays within its local instance budget")
            peak_road=maxi(peak_road,life.live_counts[0]+life.live_counts[1]+life.live_counts[2])
            peak_walk=maxi(peak_walk,life.live_counts[3]+life.live_counts[4])
        check(life.live_counts[0]+life.live_counts[1]+life.live_counts[2]>0,"Route includes moving craft near %s"%p)
        check(life.live_counts[3]+life.live_counts[4]>0,"Route includes people near %s"%p)
    for route: Dictionary in life.routes:
        for sample in range(84):
            var p: Vector2=life._sample(route,route.length*float(sample)/84.)
            if route.regional:
                check(game.region.on_road(p),"Regional ambient traffic remains on asphalt")
            else:
                var d := 1e6
                for road in PLAN.edges():
                    var candidate := Geometry2D.get_closest_point_to_segment(p,road.a,road.b)
                    d=minf(d,p.distance_to(candidate)-float(road.width)*.5)
                check(d<0.,"No plotted traffic leaves the road network")
    var meter: float=life.fleet[0].meters
    life.advance(1.4)
    check(life.fleet[0].meters>meter+2.,"Draw positions advance as time passes")
    life.courier_lane=true
    check(life._no_traffic(Vector2(3.8,223)) and not life._no_traffic(Vector2(-50,223)),"Timed courier corridor and gold bays are preserved")
    life.courier_lane=false
    for id in SHOPS.SIDES:
        check(life._no_traffic(SHOPS.parking_bay(id)),"Keep all vendors' parking bays clear")
    check(life.find_children("*","CollisionObject3D",true,false).is_empty(),"Ambient actors never block races or walking")
    check(life.find_children("*","Light3D",true,false).is_empty(),"Vehicle lighting is emissive only")
    game.set_urban_visible(false)
    check(not life.visible,"City Kit toggle removes ambient actor cost")
    game.set_urban_visible(true)
    check(life.visible,"City Kit can restore street life")
    print("CITY_LIFE_SMOKE: %s | %d commuters on %d loops, %d walker tracks, peak %d moving craft and %d walkers in view bubble"%[
        "FAIL" if failed else "PASS",life.fleet.size(),life.routes.size(),life.pedestrians.size(),peak_road,peak_walk])
    quit(1 if failed else 0)
