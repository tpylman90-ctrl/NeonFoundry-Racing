extends RefCounted
## Original authored GLBs from Foundry Volumes 01/02. Main meshes are reserved for
## hero scrutiny; repeated vegetation below uses the actual lower-detail exports.
const GEO:=preload("res://scripts/world/biome_plan.gd")
const SHORE:=preload("res://scripts/world/metro_shore.gd")
const P := preload("res://scripts/world/metro_plan.gd")
const A := preload("res://scripts/world/rural_access.gd")
const PARKS := preload("res://scripts/world/trailer_parks.gd")
const ROOT := "res://assets/city/country_world/"
const NEAR_END := 485.
const BY_BIOME := {
    "prairie": [["live-oak","post-oak"],["little-bluestem","black-eyed-susans","prairie-sumac"],["prairie-limestone-boulder"]],
    "reservoir": [["weeping-willow","river-birch"],["cattail-stand","shore-sedge","soft-rush"],["limestone-creek-shelves"]],
    "mountain": [["ponderosa-pine","blue-spruce"],["bracken-fern","alpine-bunchgrass"],["alpine-granite","shale-scree-run"]],
    "desert": [["honey-mesquite","joshua-tree"],["desert-yucca","prickly-pear","sideoats-grama"],["stratified-sandstone","wind-etched-slab"]]
}
const LEGACY := {
    "pine_tall":"ponderosa-pine", "pine_bent":"blue-spruce","juniper":"bracken-fern",
    "yucca":"desert-yucca","rock":"stratified-sandstone","scree":"wind-etched-slab",
    "oak_full":"live-oak","oak_split":"post-oak"
}
static var cache:Dictionary={}

static func source(id:String)->Mesh:
    if cache.has(id): return cache[id]
    var file:=ROOT+id+".glb"
    if not ResourceLoader.exists(file): return null
    var scene:=load(file) as PackedScene
    if scene==null: return null
    var node:=scene.instantiate()
    var src:Mesh=null
    if node is MeshInstance3D:
        src=node.mesh
    else:
        var children:=node.find_children("*","MeshInstance3D",true,false)
        if not children.is_empty(): src=children[0].mesh
    node.free()
    if src!=null: cache[id]=src
    return src

static func place(groups:Dictionary,id:String,at:Vector3,yaw:float,scale_:Vector3)->void:
    if not groups.has(id): groups[id]=[]
    groups[id].append(Transform3D(Basis(Vector3.UP,yaw).scaled_local(scale_),at))

static func mount(host:Node3D,groups:Dictionary)->void:
    for id:String in groups:
        var mesh:=source(id)
        if mesh==null: continue
        var multi:=MultiMesh.new()
        multi.transform_format=MultiMesh.TRANSFORM_3D
        multi.mesh=mesh
        multi.instance_count=groups[id].size()
        for j in multi.instance_count: multi.set_instance_transform(j,groups[id][j])
        var view:=MultiMeshInstance3D.new()
        view.name="Library_"+id
        view.multimesh=multi
        view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        view.visibility_range_end=NEAR_END
        host.add_child(view)

static func plan(metro:Node3D,k:Vector2i,bounds:Rect2,lanes:Array,trees:Dictionary,spots:Array,footprints:Array)->Dictionary:
    var groups:Dictionary={}
    var center:=bounds.get_center()
    var district:=P.district(center)
    if district in ["TRINITY CENTER","STOCKYARD FREIGHT","AVIATION COMMONS"]: return groups
    var in_park:=false
    for park in P.TRAILER_PARKS:
        if park.bounds.intersects(bounds):
            in_park=true
            break
    var bank:=SHORE.distance(center)<190. and SHORE.near_water(bounds)
    if not bank and not in_park and not metro.parcels.has(k) and not metro.parcels.has(k+Vector2i(1,0)) and not metro.parcels.has(k+Vector2i(0,1)) and not metro.parcels.has(k-Vector2i(1,0)) and not metro.parcels.has(k-Vector2i(0,1)):
        return groups
    var biome:="reservoir" if district=="ELM RESERVOIR" or bank else ("mountain" if center.y>4230. and center.x<-1760. else "prairie")
    var rng:=RandomNumberGenerator.new()
    rng.seed=abs(1290443+k.x*30217+k.y*11821)
    var group:Array=BY_BIOME[biome]
    var selected:Array=[group[0][rng.randi()%group[0].size()],group[1][rng.randi()%group[1].size()],group[2][rng.randi()%group[2].size()]]
    if bank: selected[2]="shore-sedge"
    var keep:Array[Vector2]=[]
    var counts:=[0,0,0]
    var park_lots:Array=metro.trailer_lots
    for j in 76:
        if keep.size()>21: break
        var p:=bounds.position+Vector2(rng.randf_range(7.,249.),rng.randf_range(7.,249.))
        if not P.in_metro(p) or P.extension(p)<130. or P.water(p) or GEO.field_at(p,4.)>=0: continue
        var choice:=posmod(j,3)
        var near_shore:bool=SHORE.distance(p)<32. and metro.land_source.ground_y(p)>-.45
        if selected[1] in ["cattail-stand","soft-rush"] and not near_shore and choice==1: continue
        if bank and choice==2 and not near_shore: continue
        if counts[choice]>=(5 if choice==0 else 8): continue
        var range_:float=metro.land_source._major_clearance(p)
        if range_< (10. if choice==0 else 5.9) or A.nearest(p,lanes)<(7.5 if choice==0 else 5.3): continue
        if not in_park and not near_shore and sin(p.x*.039+p.y*.032)+cos(p.y*.076-p.x*.016)<-.38: continue
        var safe:=true
        for cell in metro.landmark_cells.get(k,[]):
            if cell.rect.grow(3.).has_point(p): safe=false
        if not safe: continue
        for item:Rect2 in footprints:
            if item.grow(5.1 if choice==0 else 2.2).has_point(p): safe=false;break
        if not safe: continue
        for tree in trees.oak_full:
            var t:Vector3=tree[0].origin
            if p.distance_squared_to(Vector2(t.x,t.z))<32.: safe=false;break
        if not safe: continue
        for item:Dictionary in spots:
            var a:Vector3=item.p
            if p.distance_squared_to(Vector2(a.x,a.z))<17.: safe=false;break
        if not safe: continue
        if in_park:
            for lot:Dictionary in park_lots:
                if p.distance_squared_to(lot.at)<145. or p.distance_squared_to(lot.lead)<38.:
                    safe=false
                    break
        if not safe: continue
        for q in keep:
            if p.distance_squared_to(q)<(64. if choice==0 else 25.): safe=false;break
        if not safe: continue
        var visual:float=metro.visual_ground(p,bounds)
        if bank and visual<SHORE.LEVEL+.12: continue
        var h:float=maxf(metro.land_source.ground_y(p),visual+.01)
        var dim:=rng.randf_range(.68,1.13) if choice==0 else rng.randf_range(.83,1.74)
        place(groups,selected[choice],Vector3(p.x,h-.052,p.y),rng.randf_range(0.,TAU),Vector3.ONE*dim)
        counts[choice]+=1
        keep.append(p)
    return groups

static func park_kit(host:Node3D,metro:Node3D,bounds:Rect2)->void:
    var groups:Dictionary={}
    for j in P.TRAILER_PARKS.size():
        var park:Dictionary=P.TRAILER_PARKS[j]
        var line:=P.path(park.entry,true)
        var dir:=line[3].direction_to(line[5])
        var side:=Vector2(-dir.y,dir.x)
        var entry:=line[4]
        if not bounds.has_point(entry): continue
        var site:=entry+side*(25.5 if j==0 else 24.)
        if not P.water(site) and metro.clearance(site)>10.5:
            var y:float=metro.land_source.drive_ground(site)
            place(groups,"pump-house",Vector3(site.x,y,site.y),atan2(-side.x,-side.y),Vector3.ONE*.72)
        var edge:=entry-side*13.8
        if not P.water(edge) and metro.clearance(edge)>5.4:
            var h:float=metro.land_source.drive_ground(edge)
            place(groups,"split-rail-section",Vector3(edge.x,h,edge.y),atan2(dir.x,dir.y)+PI*.5,Vector3.ONE*1.42)
            var q:=edge-dir*5.
            if metro.clearance(q)>5.3:
                place(groups,"trail-kiosk",Vector3(q.x,metro.land_source.drive_ground(q),q.y),atan2(-dir.x,-dir.y),Vector3.ONE)
    mount(host,groups)

static func legacy(host:Node3D,groups:Dictionary,k:Vector2i)->Dictionary:
    # Swap a budgeted subset of existing instances, rather than laying an extra forest over them.
    var library:Dictionary={}
    var native:Dictionary={}
    for id:String in groups:
        native[id]=[]
        for j in groups[id].size():
            var item:Array=groups[id][j]
            var t:Transform3D=item[0]
            var id2:String=LEGACY.get(id,"")
            if id2.is_empty() or posmod(j+k.x*9+k.y*7,6)!=1 or library.size()>=5 and not library.has(id2):
                native[id].append(item)
                continue
            var dim:=t.basis.x.length()
            var desired:=1.
            match id:
                "pine_tall","pine_bent":desired=.78
                "oak_full","oak_split":desired=.74
                "rock":desired=.73
                "scree":desired=.49
                "juniper":desired=1.42
                "yucca":desired=1.08
            place(library,id2,t.origin,atan2(t.basis.z.x,t.basis.z.z),Vector3.ONE*dim*desired)
    mount(host,library)
    return native
