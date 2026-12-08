extends RefCounted
## Cross-sections are generated from the same edge tangents as the road ribbon.
## Paving, curbs, gardens and shoulders share a single indexed mesh.
const PROPS := preload("res://scripts/world/neighborhood_props.gd")
const ACCESS := preload("res://scripts/world/rural_access.gd")
const P := preload("res://scripts/world/metro_plan.gd")
const B := preload("res://scripts/world/city_batch.gd")
const PAVERS := preload("res://assets/city/materials/pavers.png")
const DOWNTOWN := "TRINITY CENTER"
const CURB := Color("#a7a59a")
const FIXTURE := Color("#465657")
static var paving: StandardMaterial3D

static func surface() -> StandardMaterial3D:
    if paving==null:
        paving=StandardMaterial3D.new()
        paving.vertex_color_use_as_albedo=true
        paving.roughness=.95
        paving.albedo_texture=PAVERS
        paving.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    return paving

static func clear(metro:Node3D,p:Vector2,gap:float)->bool:
    if not P.in_metro(p) or P.extension(p)<32. or P.water(p) or metro.land_source._major_clearance(p)<gap:
        return false
    if p.distance_to(Vector2(925,3045))<18.:
        return false
    for site in metro.landmark_cells.get(Vector2i((p/P.TILE).floor()),[]):
        if site.rect.grow(.7).has_point(p): return false
    return true

static func point(metro:Node3D,p:Vector2,rise:float)->Vector3:
    var h:float=metro.land_source.ground_y(p)
    return Vector3(p.x,metro.drive_height(p,h)+rise,p.y)

static func quad(geo:Array,a:Vector3,b:Vector3,c:Vector3,d:Vector3,tone:Color)->void:
    var first:int=geo[0].size()
    var normal:=(c-a).cross(b-a).normalized()
    if normal.is_zero_approx(): return
    geo[0].append_array(PackedVector3Array([a,b,c,d]))
    geo[1].append_array(PackedVector3Array([normal,normal,normal,normal]))
    geo[2].append_array(PackedInt32Array([first,first+1,first+2,first+1,first+3,first+2]))
    geo[3].append_array(PackedColorArray([tone,tone,tone,tone]))

static func strip(geo:Array,metro:Node3D,a:Vector2,b:Vector2,sa:Vector2,sb:Vector2,inner:float,outer:float,side:float,h0:float,h1:float,tint:Color)->void:
    var p:=point(metro,a+sa*inner,h0)
    var q:=point(metro,a+sa*outer,h1)
    var r:=point(metro,b+sb*inner,h0)
    var s:=point(metro,b+sb*outer,h1)
    if side>0.: quad(geo,q,p,s,r,tint)
    else: quad(geo,p,q,r,s,tint)

static func district_style(district:String,fast:bool)->int:
    if district==DOWNTOWN: return 0
    if fast: return 4
    if district in ["PRAIRIE COLONIES","UNIVERSITY BELT"]: return 1
    if district in ["STOCKYARD FREIGHT","AVIATION COMMONS"]: return 2
    return 3 # natural corridor, gravel only

static func add(metro:Node3D,rows:Array,markings:Array,plants:Dictionary,lanes:Array=[],spots:Array=[],pacer:Node=null)->Array:
    var geo:=[PackedVector3Array(),PackedVector3Array(),PackedInt32Array(),PackedColorArray()]
    var items:Array=[]
    var metrics:={"frontage":0,"shoulder":0,"trees":0,"fixtures":0,"crosswalks":0}
    for row in rows:
        if pacer != null and pacer.due(): await pacer.next_slice
        if row.size()>7 and row[7]=="park": continue
        var a:Vector2=row[0]; var b:Vector2=row[1]; var width:float=row[2]
        var m:=(a+b)*.5
        var d:=a.direction_to(b); var l:=Vector2(-d.y,d.x)
        var sa:=Vector2(-row[4].y,row[4].x)
        var sb:=Vector2(-row[5].y,row[5].x)
        var half:=width*.5
        var style:=district_style(P.district(m),row[3])
        var urban:=style<3
        var walk:=7.4 if style==0 else (4.1 if urban else (2.6 if style==4 else 1.75))
        if not clear(metro,m+l*(half+walk),.22) and not clear(metro,m-l*(half+walk),.22): continue
        var joint:bool=metro.junctions.has(a) or metro.junctions.has(b)
        var curb_done:=0
        for side:float in [-1.,1.]:
            var va:=sa*side; var vb:=sb*side; var left:=l*side
            var q:=m+left*(half+.30)
            if not lanes.is_empty() and minf(ACCESS.nearest(q,lanes),minf(ACCESS.nearest(a+va*(half+.3),lanes),ACCESS.nearest(b+vb*(half+.3),lanes))) < 4.6: continue
            # Check both edge rails and strip midpoints. Skip crossings instead of paving across them.
            if not clear(metro,q,.16) or not clear(metro,a+va*(half+.30),.13) or not clear(metro,b+vb*(half+.30),.13): continue
            if not clear(metro,a+va*(half+walk),.16) or not clear(metro,b+vb*(half+walk),.16) or not clear(metro,m+left*(half+walk),.16): continue
            var hash_id:=posmod(floori(a.x)*17+floori(a.y)*31,101)
            if urban:
                var tint:Color=[Color("#aaa69a"),Color("#9c9b8b"),Color("#888e8e")][style]
                strip(geo,metro,a,b,va,vb,half+.20,half+.20,side,.105,.285,CURB.darkened(.14))
                strip(geo,metro,a,b,va,vb,half+.20,half+.56,side,.285,.285,CURB)
                strip(geo,metro,a,b,va,vb,half+.56,half+walk,side,.277,.268,tint.darkened(.018*(hash_id%5)))
                strip(geo,metro,a,b,va,vb,half+walk,half+walk,side,.268,-.18,tint.darkened(.12))
                metrics.frontage+=1
                curb_done+=1
            else:
                strip(geo,metro,a,b,va,vb,half+.24,half+walk,side,.088,.054,Color("#777365") if style==3 else Color("#686966"))
                metrics.shoulder+=1

            var rhythm:=floori(float(row[6])/10.)
            var lab_stop:=style==0 and absf(m.x-1050.)<5. and absf(m.y-2605.)<4. and left.x>.8
            if not joint and a.distance_to(b)>6.5 and style<4 and ((rhythm+int(side>0.)*3)%8==5 or lab_stop):
                PROPS.place_walk(spots,metro,lanes,m,left,d,half,walk,style,hash_id,floori(rhythm/8.0))
            if row[0].distance_to(row[1])<6. or (rhythm+int(side>0.))%3!=0: continue
            var basis:=Basis(Vector3(-l.x,0,-l.y),Vector3.UP,Vector3(d.x,0,d.y))
            if urban:
                var pit:=m+left*(half+walk-1.15)
                if not clear(metro,pit,2.): continue
                var at:=point(metro,pit,.26)
                if style<2 and rhythm%2==0:
                    var tree_scale:=.73+.13*sin(float(hash_id))
                    plants.oak_full.append([Transform3D(Basis(Vector3.UP,hash_id*.32).scaled(Vector3.ONE*tree_scale),at),Color("#c7d1ac")])
                    B.add(items,at+Vector3.UP*.055,Vector3(1.48,.11,2.09),Color("#524e42"),basis)
                    metrics.trees+=1
                elif style<2 and rhythm%4==1:
                    var f:=point(metro,m+left*(half+1.05),.28)
                    B.add(items,f+Vector3.UP*2.45,Vector3(.12,4.9,.12),FIXTURE,basis)
                    B.add(items,f+Vector3.UP*4.9+basis.x*side*.48,Vector3(1.09,.14,.28),FIXTURE,basis)
                    B.add(items,f+Vector3.UP*4.81+basis.x*side*.78,Vector3(.40,.035,.19),Color("#d4d2ca"),basis)
                    B.add(items,at+Vector3.UP*.53,Vector3(.54,.12,1.7),Color("#8b6a4d"),basis)
                    B.add(items,at+Vector3.UP*.23+basis.z*.55,Vector3(.33,.46,.12),FIXTURE,basis)
                    B.add(items,at+Vector3.UP*.23-basis.z*.55,Vector3(.33,.46,.12),FIXTURE,basis)
                    metrics.fixtures+=1
                elif style==2:
                    B.add(items,at+Vector3.UP*.47,Vector3(.15,.94,.15),Color("#bb9051"),basis)
                    metrics.fixtures+=1
            elif style==4:
                var at:=point(metro,m+left*(half+walk-.35),.06)
                B.add(items,at+Vector3.UP*.34,Vector3(.115,.68,.12),Color("#b0afa4"),basis)
                B.add(items,at+Vector3.UP*.55,Vector3(.123,.16,.13),FIXTURE,basis)
                metrics.fixtures+=1
        # Junction approaches are deliberately set back one short segment from the junction.
        if style==0 and not row[3] and not joint and curb_done==2:
            var end:=a-d*a.distance_to(b)
            var next:=b+d*a.distance_to(b)
            if metro.junctions.has(Vector2(roundf(end.x),roundf(end.y))) or metro.junctions.has(Vector2(roundf(next.x),roundf(next.y))):
                # Paint only; no new collisions or roadway changes.
                var basis:=Basis(Vector3(-l.x,0,-l.y),Vector3.UP,Vector3(d.x,0,d.y))
                var count:=floori((width-2.)/1.6)
                for j in count:
                    var q:=m+l*(float(j)-(count-1)*.5)*1.6
                    var at:=point(metro,q,.154)
                    B.add(markings,at,Vector3(.65,.015,2.48),Color("#c9c5ad"),basis)
                metrics.crosswalks+=1
    return [geo,items,metrics]
