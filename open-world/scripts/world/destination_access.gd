extends RefCounted
const B := preload("res://scripts/world/city_batch.gd")
const P := preload("res://scripts/world/metro_plan.gd")
const ACCESS := preload("res://scripts/world/rural_access.gd")
const DRESS := preload("res://scripts/world/metro_landmarks.gd")

static func plan(metro:Node3D)->Array:
    var paths:Array=[]
    for site in metro.landmarks:
        var p:Vector2=site.p
        var k:Vector2i=site.key
        var candidates:Array=[]
        for z in range(k.y-1,k.y+2):
            for x in range(k.x-1,k.x+2):
                candidates.append_array(metro.parcels.get(Vector2i(x,z),[]))
        var obstacles:Array=[]
        for s in metro.landmarks:
            if s.id!=site.id:
                obstacles.append(s.rect)
        for pair in DRESS.shape(site,metro.land_source).hulls:
            var at:Vector3=pair[0]
            var size:Vector3=pair[1]
            var d:=Vector2(size.x,size.z)
            obstacles.append(Rect2(Vector2(at.x,at.z)-d*.5,d))
        var done:=false
        # Each gate lies in an arrival apron, not the middle of the landmark.
        var offsets:Array=[Vector2(0.,-28.),Vector2(-12.,-23.),Vector2(12.,-23.),Vector2(-29.,-29.),Vector2(29.,-29.),Vector2(-31.,0.),Vector2(31.,0.),Vector2(0.,27.)]
        if site.id==2:
            offsets=[Vector2(0.,-29.),Vector2(-18.,-27.),Vector2(18.,-27.),Vector2(-33.,-9.),Vector2(33.,-9.),Vector2(0.,36.)]
        if site.id==1:
            offsets=[Vector2(-31.,-27.),Vector2(0.,-28.),Vector2(31.,-27.),Vector2(-37.,-13.),Vector2(37.,-14.),Vector2(32.,19.),Vector2(-38.,18.)]
        var area:=Rect2(p-Vector2.ONE*188.,Vector2.ONE*376.)
        for delta:Vector2 in offsets:
            var point:=p+delta
            var lot:={"p":point,"rect":Rect2(point-Vector2.ONE*.50,Vector2.ONE),"front":Vector2(0.,-1.)}
            var rows:=ACCESS.select([lot],candidates,area,metro.land_source.drive_ground,metro.clearance,obstacles,paths)
            if rows.is_empty(): continue
            var path:Dictionary=rows[0]
            path["name"]=site.name
            path["owner"]=site.key
            path["destination"]=site.p
            paths.append(path)
            done=true
            break
        if not done:
            push_warning("Arrival lane unavailable for "+site.name)
    return paths

static func blocked(p:Vector2,span:Vector2,paths:Array)->bool:
    var footprint:=Rect2(p-span*.5,span).grow(4.0)
    for row in paths:
        if not footprint.intersects(row.bounds.grow(3.)): continue
        for q in row.line:
            if footprint.has_point(q): return true
    return false

static func signs(host:Node3D,paths:Array,bounds:Rect2,metro:Node3D)->void:
    var panels:Array=[]
    for row in paths:
        var line:PackedVector2Array=row.line
        if line.size()<6 or not bounds.has_point(line[4]): continue
        var f:=line[2].direction_to(line[5])
        var side:=Vector2(f.y,-f.x)
        var p:=line[4]+side*5.1
        if metro.clearance(p)<3.1: p=line[4]-side*5.1
        if metro.clearance(p)<3.1 or P.water(p): continue
        var o:=Vector3(p.x,metro.land_source.drive_ground(p),p.y)
        var yaw:=atan2(f.x,f.y)
        var basis:=Basis(Vector3.UP,yaw)
        B.add(panels,o+Vector3.UP*2.04,Vector3(4.8,.73,.124),Color("#446750"),basis)
        for s:float in [-1.,1.]:
            B.add(panels,o+basis.x*s*1.95+Vector3.UP*.92,Vector3(.105,1.84,.12),Color("#8a8c79"),basis)
            var label:=Label3D.new()
            label.text=row.name
            label.font_size=56
            label.pixel_size=.0037
            label.modulate=Color("#e9e7cd")
            label.outline_size=2
            label.position=o+basis.z*(s*.072)+Vector3.UP*2.055
            label.rotation.y=yaw if s>0. else yaw+PI
            host.add_child(label)
    B.build(host,panels,"Landmark arrival signs")
