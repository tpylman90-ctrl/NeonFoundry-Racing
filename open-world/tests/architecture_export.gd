extends SceneTree
## Exports the in-engine recipes for direct reconstruction as native Blender asset collections.
const ARCH := preload("res://scripts/world/city_architecture.gd")
func _initialize() -> void:
    var target := OS.get_environment("FOUNDRY_ARCH_OUT")
    if target.is_empty():
        push_error("Set FOUNDRY_ARCH_OUT to a writable JSON path")
        quit(1)
        return
    var assets: Array=[]
    var ids := ["Foundry","Meridian","Exchange","Canalworks","Skyline"]
    for d in 5:
        for v in 8:
            var name := ARCH.describe(d,v)
            var row: Array=ARCH.BANK[d][v]
            var height: float=row[4]
            var width := 24. + float(posmod(v*5+d,6))*2.1
            var depth := 18. + float(posmod(v*3+d,5))*2.4
            var shell := ARCH.skin(d,v,Vector3.ZERO,width,height,depth,1994+v+d*47)
            assets.append({"name":name,"district":ids[d],"collection":"Whole Buildings","parts":serial(shell,["shell","trim","glow","glass"])})
            var front := {"shell":[],"glass":[],"trim":[],"glow":[]}
            ARCH.box(front.shell,Vector3(0,4.25,0),13.4,8.5,.61,Color(row[5]))
            ARCH.facade(front,Vector3.ZERO,13.4,8.5,.61,Color(row[6]),ARCH.WALL_TRIM[d],d,row[2],1994+v,true)
            assets.append({"name":name+" | Street Bay","district":ids[d],"collection":"Facade Bays","parts":serial(front,["shell","trim","glow","glass"],true)})
            var roof := {"shell":[],"roof":[],"glow":[],"glass":[]}
            ARCH.roof_detail(roof,Vector3.ZERO,Vector2(12.6+float(v)*.70,8.4+float(posmod(v*3,4))*.49),row[3],Color(row[5]),ARCH.WALL_TRIM[d],d,1994+v)
            assets.append({"name":name+" | Roof Kit","district":ids[d],"collection":"Roof Kits","parts":serial(roof,["shell","glow","glass"])})
    var f := FileAccess.open(target,FileAccess.WRITE)
    if f==null:
        quit(2)
        return
    f.store_string(JSON.stringify(assets))
    print("ARCHITECTURE_ASSET_EXPORT: %s collections"%assets.size())
    quit(0)

func vec(v:Vector3) -> Array:
    return [v.x,v.y,v.z]

func serial(groups:Dictionary,keys:Array,front_only:bool=false) -> Dictionary:
    var collections := {}
    for key in keys:
        var data: Array=[]
        for item in groups[key]:
            var t: Transform3D=item[0]
            if front_only and t.origin.z<-.33: continue
            var c: Color=item[1]
            data.append([vec(t.origin),vec(t.basis.x),vec(t.basis.y),vec(t.basis.z),[c.r,c.g,c.b]])
        collections[key]=data
    return collections
