extends RefCounted
## Locate each plot from a legal frontage station. Commit the driveway and
## footprint together; rejecting either means no standalone house gets built.
const ACCESS := preload("res://scripts/world/rural_access.gd")
const WATER := preload("res://scripts/world/metro_shore.gd")
const B := preload("res://scripts/world/city_batch.gd")
const COLORS := [Color("#bfad92"),Color("#a2ae91"),Color("#b98270"),Color("#96a7a7"),Color("#bbb9aa"),Color("#ac9d80")]
const ROOF := [Color("#61554a"),Color("#544e53"),Color("#875a49"),Color("#586361")]
const PAD := Color("#9d9380")

static func plan(roads:Array,area:Rect2,ground:Callable,clearance:Callable,accept:Callable,protected:Array,spacing:=53.0,limit:=25) -> Dictionary:
    var homes:Array=[]
    var lanes:Array=[]
    var occupied:=protected.duplicate()
    for row:Array in roads:
        var kind:String=row[7]
        if not kind in ["local","avenue"]: continue
        var a:Vector2=row[0]
        var b:Vector2=row[1]
        var width:float=row[2]
        var ln:=a.distance_to(b)
        if ln<2.4:continue
        var tangent:=(b-a)/ln
        var start_m:float=row[6]
        var local_spacing:=spacing
        if row[8] in ["West Hollow County Lane","Prairie Orchard Way","Elm Orchard Cutoff"]:
            local_spacing=38.5
        var number:=ceili((start_m-9.7)/local_spacing)
        var station:=number*local_spacing+9.7
        while station<start_m+ln:
            var q:=a+tangent*(station-start_m)
            station+=local_spacing
            if not area.has_point(q) or absf(float(clearance.call(q))+width*.5)>2.4:continue
            var seed:=absi(floori(q.x)*1187+floori(q.y)*7139+number*76117)
            if posmod(seed,17)<2:continue
            for side:float in [-1.,1.]:
                if homes.size()>=limit:return {"homes":homes,"lanes":lanes}
                var variant:=posmod(seed+(173 if side>0. else -49),12)
                if (variant==3 or (kind=="avenue" and variant==7)):continue
                var side_dir:=Vector2(-tangent.y,tangent.x)*side
                var w:=10.+variant%5*1.46
                var d:=8.5+variant%4*1.18
                var setback:=15.5+variant%5*2.65
                var center:=q+side_dir*(width*.5+setback+d*.5)+tangent*(float(variant%5)-2.)*.72
                var half:=(tangent.abs()*w+side_dir.abs()*d)*.5
                var footprint:=Rect2(center-half,half*2.)
                var yard:=footprint.grow(4.6)
                if not area.encloses(yard) or not bool(accept.call(center,footprint.size)):continue
                if occupied.any(func(rect:Rect2)->bool:return yard.intersects(rect.grow(2.4))):continue
                var low:=INF
                var high:=-INF
                var safe:=true
                for ix:float in [-1.,0.,1.]:
                    for iz:float in [-1.,1.]:
                        var sample:=center+tangent*ix*w*.43+side_dir*iz*d*.44
                        var h:=float(ground.call(sample))
                        if float(clearance.call(sample))<4. or WATER.distance(sample)<11.:safe=false
                        low=minf(low,h)
                        high=maxf(high,h)
                if not safe or high-low>2.24:continue
                var entry:=q+side_dir*(width*.5-.56)
                var front:=center-side_dir*(side_dir.abs().dot(half)+3.45)
                if front.distance_to(entry)<5.65 or not area.has_point(front):continue
                var path:=PackedVector2Array()
                var usable:=true
                var span:=Rect2(entry,Vector2.ZERO)
                var last_h:=float(ground.call(entry))
                var intervals:=maxi(8,ceili(entry.distance_to(front)/1.20))
                for j in intervals+1:
                    var t:=float(j)/intervals
                    var xy:=entry.lerp(front,t)+tangent*sin(t*PI)*.85*signf(side)
                    var c:=float(clearance.call(xy))
                    var h:=float(ground.call(xy))
                    if c<lerpf(-.76,3.26,smoothstep(.04,.46,t)) or not area.has_point(xy) or WATER.distance(xy)<9.:
                        usable=false;break
                    if j>0 and absf(h-last_h)>path[-1].distance_to(xy)*.195+.023:
                        usable=false;break
                    if occupied.any(func(o:Rect2)->bool:return o.grow(3.35).has_point(xy)) or ACCESS.nearest(xy,lanes)<6.9:
                        usable=false;break
                    last_h=h
                    path.append(xy)
                    span=span.expand(xy)
                if not usable:continue
                var toward:=-side_dir
                var home:={"p":center,"rect":footprint,"front":toward,"w":w,"d":d,"variant":variant,"y":high+.04,"base":low-.30,"road":q,"entry":entry,"parking":front}
                homes.append(home)
                lanes.append({"site":center,"entry":entry,"line":path,"bounds":span,"road":q,"route":row[8],"type":"road_frontage"})
                occupied.append(yard)
    return {"homes":homes,"lanes":lanes}

static func piece(batch:Array,origin:Vector3,rot:Basis,p:Vector3,span:Vector3,color:Color,tilt:=0.)->void:
    B.add(batch,origin+rot*p,span,color,rot*Basis(Vector3.BACK,tilt))

static func build(host:Node3D,homes:Array)->void:
    if homes.is_empty():return
    var wall:Array=[]
    var trim:Array=[]
    var panes:Array=[]
    var roof:Array=[]
    var slab:Array=[]
    var collider:=StaticBody3D.new()
    collider.name="Road frontage homes collision"
    host.add_child(collider)
    for lot:Dictionary in homes:
        var at:Vector2=lot.p
        var front:Vector2=lot.front
        var y:float=lot.y
        var r:=Basis(Vector3.UP,atan2(front.x,front.y))
        var o:=Vector3(at.x,y,at.y)
        var kind:int=lot.variant
        var w:float=lot.w
        var d:float=lot.d
        var h:=3.25+kind%4*.52
        var tone:Color=COLORS[kind%COLORS.size()]
        var roofing:Color=ROOF[posmod(kind*5,ROOF.size())]
        var foundation:=maxf(.25,y-float(lot.base))
        piece(slab,o,r,Vector3(0,-foundation*.5,0),Vector3(w+.37,foundation,d+.37),PAD)
        piece(wall,o,r,Vector3(0,h*.5,0),Vector3(w,h,d),tone)
        B.solid(collider,o+Vector3.UP*h*.5,Vector3(w,h,d),r)
        var z:=d*.5+.033
        if kind%3==0:
            piece(roof,o,r,Vector3(-w*.26,h+.54,0),Vector3(w*.565,.244,d+.91),roofing,.24)
            piece(roof,o,r,Vector3(w*.26,h+.54,0),Vector3(w*.565,.244,d+.91),roofing,-.24)
            piece(roof,o,r,Vector3(0,h+1.13,0),Vector3(.22,.19,d+.94),roofing.lightened(.13))
        elif kind%3==1:
            piece(roof,o,r,Vector3(0,h+.14,0),Vector3(w+.61,.29,d+.57),roofing)
            piece(wall,o,r,Vector3(w*.24,h+.57,-d*.11),Vector3(w*.45,1.1,d*.63),tone.darkened(.08))
            piece(roof,o,r,Vector3(w*.24,h+1.10,-d*.11),Vector3(w*.49,.26,d*.69),roofing)
        else:
            piece(roof,o,r,Vector3(0,h+.47,0),Vector3(w+1.05,.23,d+.72),roofing,.13)
        var x:=w*.12*(-1. if kind%2 else 1.)
        piece(trim,o,r,Vector3(x,1.1,z),Vector3(1.13,2.2,.122),Color("#494b42"))
        piece(slab,o,r,Vector3(x,.15,z+.72),Vector3(2.55,.30,1.40),PAD.lightened(.14))
        piece(roof,o,r,Vector3(x,2.65,z+.64),Vector3(2.96,.16,1.37),roofing.lightened(.13))
        for s:float in [-1.,1.]:
            piece(trim,o,r,Vector3(x+s*1.24,1.41,z+1.18),Vector3(.095,2.43,.095),tone.darkened(.25))
        for j in range(3):
            var u:=(j-1)*w*.29
            if absf(x-u)<1.18:continue
            piece(trim,o,r,Vector3(u,1.87,z),Vector3(2.03,1.37,.15),tone.lightened(.23))
            piece(panes,o,r,Vector3(u,1.88,z+.11),Vector3(1.74,1.12,.09),Color("#485f61"))
            piece(trim,o,r,Vector3(u,1.87,z+.180),Vector3(.061,1.21,.045),tone.lightened(.15))
        if kind%4==1:
            piece(wall,o,r,Vector3(-w*.32,h+.78,-d*.29),Vector3(.75,2.0,.77),tone.darkened(.30))
    B.build(host,wall,"Road-linked country houses",false,"masonry")
    B.build(host,roof,"Country roof silhouettes",false,"cast")
    B.build(host,slab,"Grounded foundations and porches",false,"cast")
    B.build(host,trim,"Country doors and window frames")
    B.build(host,panes,"Country opaque windows",false,"architectural_glass")
