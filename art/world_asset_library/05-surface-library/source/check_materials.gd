extends SceneTree
const PATH = "res://art/world_asset_library/05-surface-library/"
var bad:=0
func _initialize()->void:
    verify.call_deferred()

func test_preset(p:String,w:int,detail:bool,id:String)->void:
    var mat:=load(PATH+p) as ORMMaterial3D
    if mat==null:
        printerr("BAD material ",p)
        bad+=1
        return
    if mat.albedo_texture==null or mat.orm_texture==null or mat.albedo_texture.get_width()!=w or mat.orm_texture.get_width()!=w:
        printerr("BAD maps ",p)
        bad+=1
        return
    if detail and (not mat.normal_enabled or mat.normal_texture==null or mat.normal_texture.get_width()!=w):
        printerr("BAD close normal ",p)
        bad+=1
        return
    if not detail and (mat.normal_enabled or mat.normal_texture!=null):
        printerr("BAD extra budget texture ",p)
        bad+=1
        return
    if mat.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED or mat.emission_enabled:
        printerr("Unexpected transparency/emission ",p)
        bad+=1
        return
    print("PASS ",id," ",w," px / ",3 if detail else 2," maps")

func verify()->void:
    var cats:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(PATH+"catalog.json"))
    var list:Array=cats.materials
    var presets:=0
    for d:Dictionary in list:
        test_preset(d.presets.budget,512,false,d.id)
        test_preset(d.presets.detail,512,true,d.id)
        presets+=2
        if d.has("optional_hero"):
            test_preset(d.optional_hero.preset,1024,true,d.id)
            presets+=1
    for tag in ["budget","detail"]:
        var res:=load(PATH+"SurfaceGallery_"+tag+".tscn") as PackedScene
        if res==null:
            bad+=1
            printerr("BAD gallery ",tag)
        else:
            var n:=res.instantiate()
            root.add_child(n)
            var lights:=0
            var samples:=0
            for child in n.get_children():
                if child is Light3D: lights+=1
                if child is MeshInstance3D: samples+=1
            if lights!=1 or samples!=list.size():
                printerr("BAD gallery nodes ",tag," lights=",lights," surfaces=",samples)
                bad+=1
            n.free()
    print("GODOT_PBR_PASS ",presets-bad,"/",presets," presets; ",list.size()," surfaces; 2 gallery scenes; bad=",bad)
    quit(int(bad!=0))
