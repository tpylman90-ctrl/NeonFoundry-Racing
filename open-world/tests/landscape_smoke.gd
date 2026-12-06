extends SceneTree
const P := preload("res://scripts/world/region_plan.gd")
const WORLD := preload("res://scripts/world/practice_world.gd")
const ASSETS := preload("res://scripts/world/landscape_assets.gd")
const LOT := preload("res://scripts/world/region_lots.gd")
const CITY := preload("res://scripts/world/city_layout.gd")

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var game := WORLD.new()
    var begin := Time.get_ticks_msec()
    root.add_child(game)
    var build_ms := Time.get_ticks_msec()-begin
    var biome := {}
    var clearance := true
    var height_fit := true
    var stable_grade := true
    var all_lots := LOT.layout()
    for key in game.region.scatter.tiles:
        var species: Dictionary=game.region.scatter.tiles[key]
        for name: String in species:
            biome[name]=biome.get(name,0)+species[name].size()
            for row in species[name]:
                var a: Vector3=row[0].origin
                var p := Vector2(a.x,a.z)
                if not game.region.scatter._safe(p,game.region.road_clearance(p),all_lots):
                    clearance=false
                if absf(a.y+.16-game.region.ground_y(p))>.01:
                    height_fit=false
    for key: String in P.ROUTES:
        for p in P.path(key):
            if absf(game.elevation(Vector3(p.x,0,p.y))-P.elevation(p))>.002:
                stable_grade=false
            for i in 2:
                game.update_streaming(Vector3(p.x,0,p.y),Vector3.ZERO)
    var tiles: int=game.region.scatter.tiles.size()
    var peak: int=game.region.scatter.peak_resident
    var city_count := 0
    for c in game.block_data:
        game._enable(c)
        for n in game.resident[c].find_children("oak*","MultiMeshInstance3D",false,false):
            city_count+=n.multimesh.instance_count
    var textures := ["foundry_dusk.jpg","foundry_day.jpg","sediment.jpg","scree.jpg","woodland.jpg","salt_sand.jpg"]
    var ready := true
    for texture in textures:
        var found := load("res://assets/city/landscape/"+texture) as Texture2D
        ready=ready and found!=null and found.get_width()>=512
    var okay: bool=clearance and stable_grade and height_fit and ready and biome.size()>=8 and peak>0 and peak<37 and city_count>30
    print("LANDSCAPE_SMOKE %s | city trees %d, %d regional tiles, %d peak resident plant tiles, %d ms world init (headless), %s"%["PASS" if okay else "FAIL",city_count,tiles,peak,build_ms,biome])
    print("Terrain clearance %s, road profile preserved %s, planting height %s, textures %s"%[clearance,stable_grade,height_fit,ready])
    quit(0 if okay else 1)
