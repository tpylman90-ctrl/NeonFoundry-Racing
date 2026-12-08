extends RefCounted
## Seeded stands, scree runs and desert islands. Eight shared meshes, no per-plant objects.
const LIB_NATURE := preload("res://scripts/world/library_landscape.gd")
const POOL := preload("res://scripts/world/visual_tile_pool.gd")
const P := preload("res://scripts/world/region_plan.gd")
const CITY := preload("res://scripts/world/city_layout.gd")
const SHOPS := preload("res://scripts/market/street_shops.gd")
const ASSETS := preload("res://scripts/world/landscape_assets.gd")
const CELL := 116.
const LOAD := 250.
const KEEP := 311.
const MAX_PLANTS := 40
var tiles := {}
var regions := {}
var residents := {}
var recycled := POOL.new(12)
var count := 0
var rejected := 0
var peak_resident := 0

func put(group: Dictionary,id: String,p: Vector3,scale_v: Vector3,yaw: float,tint := Color.WHITE) -> void:
    if not group.has(id):
        group[id]=[]
    group[id].append([Transform3D(Basis(Vector3.UP,yaw).scaled_local(scale_v),p),tint])

func _safe(p: Vector2, edge: float, lots: Array) -> bool:
    if edge<4.2:
        return false
    for lot in lots:
        var q: Vector2=lot.p
        if absf(p.x-q.x)<lot.w*.5+6.1 and absf(p.y-q.y)<lot.d*.5+6.1:
            return false
    if p.distance_to(Vector2(-1527,422))<80.:
        return false
    if p.distance_to(P.START)<35.:
        return false
    return true

func plan(region: Node3D,lots: Array) -> void:
    for z in range(1,16):
        for x in range(-16,5):
            var c := Vector2i(x,z)
            var center := Vector2(c)*CELL+Vector2.ONE*CELL*.5
            if center.x>-552. and center.y<1145.:
                continue
            var inland: float=region.road_clearance(center)
            var alpine: bool=center.x<-673. and center.y>1050.
            var xeric: bool=center.x<-1150. and center.y<1040.
            if not alpine and not xeric and inland>50.:
                continue
            var rng := RandomNumberGenerator.new()
            rng.seed=abs(14356+x*91711+z*13529)
            var group := {}
            var placed := 0
            var candidates := 68 if alpine else (42 if xeric else 28)
            var positions: Array[Vector2]=[]
            for i in candidates:
                if placed>=MAX_PLANTS:
                    break
                var p := center+Vector2(rng.randf_range(-55.,55.),rng.randf_range(-55.,55.))
                if not P.outside(p) or p.x<P.WEST+10. or p.y<158. or p.y>P.NORTH+20. or p.x>545.:
                    continue
                var edge: float=region._major_clearance(p)
                if not _safe(p,edge,lots) or region.rural_clearance(p)<4.3:
                    rejected+=1
                    continue
                var field := sin(p.x*.036+p.y*.017)+cos(p.y*.053-p.x*.012)+sin((p.y-p.x)*.029)*.56
                var scatter := rng.randf()
                var id := ""
                var size := 1.
                if alpine:
                    var altitude := P.altitude(p)
                    if field>.21 and altitude<105. and scatter>.24:
                        id="pine_tall" if scatter>.56 else "pine_bent"
                        size=rng.randf_range(.49,1.24)
                    elif scatter>.64:
                        id="rock"
                        size=rng.randf_range(.58,2.7)
                    elif scatter>.38:
                        id="juniper"
                        size=rng.randf_range(.54,1.18)
                    elif edge<20.:
                        id="scree"
                        size=rng.randf_range(.50,1.39)
                elif xeric:
                    if field<.14 and scatter>.60:
                        id="yucca"
                        size=rng.randf_range(.66,1.45)
                    elif field>.66 and scatter>.70 and edge>12.:
                        id="rock"
                        size=rng.randf_range(.43,2.12)
                    elif edge<17. and scatter>.30:
                        id="scree"
                        size=rng.randf_range(.51,1.45)
                else:
                    if edge>8. and edge<41. and field>.13 and scatter>.48:
                        id="oak_full" if scatter>.72 else "oak_split"
                        size=rng.randf_range(.67,1.05)
                    elif edge<24. and scatter>.54:
                        id="juniper"
                        size=rng.randf_range(.52,.92)
                if id.is_empty():
                    continue
                var crowded := false
                var spec := 2.7 if id.begins_with("pine") or id.begins_with("oak") else 1.55
                for n in positions:
                    if n.distance_to(p)<spec*size:
                        crowded=true
                        break
                if crowded:
                    continue
                positions.append(p)
                var h: float=region.ground_y(p)-.16
                var tint := Color("#d5dcca").lerp(Color.WHITE,rng.randf_range(.15,.99))
                if xeric:
                    tint=Color("#e3c49d").lerp(Color.WHITE,rng.randf_range(.37,1.))
                put(group,id,Vector3(p.x,h,p.y),Vector3(size,size*rng.randf_range(.79,1.19),size),rng.randf_range(0.,TAU),tint)
                placed+=1
            if placed>0:
                tiles[c]=group
                count+=placed

func stream(host: Node3D,at: Vector2,ahead: Vector2) -> void:
    var next := Vector2i.ZERO
    var score := INF
    var evict: Array[Vector2i]=[]
    for k: Vector2i in residents:
        var center := Vector2(k)*CELL+Vector2.ONE*CELL*.5
        if minf(center.distance_squared_to(at),center.distance_squared_to(ahead))>KEEP*KEEP:
            evict.append(k)
    # Preserve the same center-distance test and row-major tie break, but
    # don't visit distant tile keys that cannot meet the existing radius.
    var lo := Vector2i(((at.min(ahead)-Vector2.ONE*LOAD)/CELL-Vector2.ONE*.5).floor())
    var hi := Vector2i(((at.max(ahead)+Vector2.ONE*LOAD)/CELL-Vector2.ONE*.5).ceil())
    for y in range(lo.y,hi.y+1):
        for x in range(lo.x,hi.x+1):
            var k := Vector2i(x,y)
            if not tiles.has(k) or residents.has(k):
                continue
            var center := Vector2(k)*CELL+Vector2.ONE*CELL*.5
            var d := minf(center.distance_squared_to(at),center.distance_squared_to(ahead))
            if d<LOAD*LOAD and d<score:
                next=k
                score=d
    for k in evict:
        recycled.put(host,k,residents[k])
        residents.erase(k)
    if is_finite(score):
        var root := recycled.take(next)
        if root:
            host.add_child(root)
        else:
            root=Node3D.new()
            root.name="Foliage tile"
            host.add_child(root)
            ASSETS.mount(root,LIB_NATURE.legacy(root,tiles[next],next),true)
        residents[next]=root
    peak_resident=maxi(peak_resident,residents.size())

func plant_city(host: Node3D,cell: Vector2i,turf: Array,buildings: Array,urban: Array,infill: Array = []) -> int:
    var area := {}
    for lot in infill:
        if lot.style!=2:
            continue
        var q: Vector2=lot.inward
        var right := Vector2(q.y,-q.x)
        for side: float in [-1.,1.]:
            var point: Vector2=lot.center+q*(lot.depth*.33)+right*(lot.width*.29*side)
            var size := .70+posmod(int(lot.seed+side*11),4)*.055
            put(area,"oak_full",Vector3(point.x,.11,point.y),Vector3.ONE*size,side*.85,Color("#edf0db"))
    var rng := RandomNumberGenerator.new()
    rng.seed=437+cell.x*913+cell.y*8611
    for patch in turf:
        var t: Transform3D=patch[0]
        var dim := Vector2(t.basis.x.length(),t.basis.z.length())
        if minf(dim.x,dim.y)<11.:
            continue
        var n := mini(14,floori(dim.x*dim.y/125.))
        var placed: Array[Vector2]=[]
        for i in range(n*2):
            if placed.size()>=n:
                break
            var p := Vector2(t.origin.x,t.origin.z)+Vector2(rng.randf_range(-.40,.40),rng.randf_range(-.40,.40))*dim
            if absf(p.x-t.origin.x)<4.4 or absf(p.y-t.origin.z)<4.4:
                continue
            if not SHOPS.outside_shops(Vector3(p.x,0,p.y),3.,3.):
                continue
            var clear := true
            for record in buildings:
                var a: Vector3=record.position
                var span: Vector2=record.bounds
                if absf(a.x-p.x)<span.x*.5+3.2 and absf(a.z-p.y)<span.y*.5+3.2:
                    clear=false
                    break
            for row in urban:
                var data := Rect2(Vector2(row[3],row[4])-Vector2(row[6],row[7])*.5,Vector2(row[6],row[7]))
                if data.grow(4.5).has_point(p):
                    clear=false
            for q in placed:
                if q.distance_to(p)<4.65:
                    clear=false
            if not clear:
                continue
            placed.append(p)
            var s := rng.randf_range(.63,1.12)
            put(area,"oak_split" if i%3==0 else "oak_full",Vector3(p.x,t.origin.y+.03,p.y),Vector3.ONE*s,rng.randf_range(0.,TAU),Color("#edf0db"))
    return ASSETS.mount(host,area)
