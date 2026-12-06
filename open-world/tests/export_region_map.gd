extends SceneTree
const P := preload("res://scripts/world/region_plan.gd")
const PLAN := preload("res://scripts/world/city_layout.gd")
const LOT := preload("res://scripts/world/region_lots.gd")
const DATA := preload("res://scripts/market/catalog.gd")

func _initialize() -> void:
    var paths := {}
    for key: String in P.ROUTES:
        var list := []
        for p in P.path(key):
            list.append([p.x,p.y])
        paths[key]={"kind":P.ROUTES[key][1],"line":list}
    var city := []
    for e in PLAN.edges():
        city.append([[e.a.x,e.a.y],[e.b.x,e.b.y],e.kind])
    var places := {}
    for key in DATA.PLACES:
        places[key]=[DATA.PLACES[key].position.x,DATA.PLACES[key].position.y]
    var terrain := []
    for z in range(1701,-1,-10):
        var heights := []
        for x in range(-1870,571,10):
            heights.append(snappedf(P.altitude(Vector2(x,z)),.01))
        terrain.append(heights)
    var lots := []
    for lot in LOT.layout():
        lots.append({"kind":lot.kind,"x":lot.p.x,"z":lot.p.y,"w":lot.w,"d":lot.d})
    var path := OS.get_cmdline_user_args()[0]
    FileAccess.open(path,FileAccess.WRITE).store_string(JSON.stringify({
        "routes":paths,"city":city,"places":places,"lots":lots,"terrain":terrain}))
    quit()
