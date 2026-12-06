extends Node3D
## Always sampled from the authored graph; visual-only actors do not block missions or shop doors.
const PLAN := preload("res://scripts/world/city_layout.gd")
const RP := preload("res://scripts/world/region_plan.gd")
const SHOPS := preload("res://scripts/market/street_shops.gd")
const CATALOG := preload("res://scripts/market/catalog.gd")
const B := preload("res://scripts/world/city_batch.gd")
const MESH := preload("res://scripts/world/city_commuter_mesh.gd")
const KINDS := ["commuter","service","shuttle","walker_a","walker_b"]
const LIMITS := [16,8,5,12,12]
const CAR_RANGE := 275.
const WALK_RANGE := 139.
const WALK_CELL := 96.
const SLOW_ZONE := 13.
const PALETTE := [Color("#b5c8d8"),Color("#d8d0bd"),Color("#c28e7b"),Color("#91bba9"),Color("#d0b889"),Color("#ab9bb9")]
var routes: Array[Dictionary] = []
var fleet: Array[Dictionary] = []
var pedestrians: Array[Dictionary] = []
var batches: Array[MultiMeshInstance3D] = []
var focus := Vector2.ZERO
var moving_player := Vector2.ZERO
var courier_lane := false
var live_counts := [0,0,0,0,0]
var clock := 0.
var initial_site_count := 0
var road_shop_bays := PackedVector2Array()
var active_routes := PackedByteArray()
var walk_buckets := {}
var walk_paths := -1

func _ready() -> void:
    name="District street life"
    _author_routes()
    active_routes.resize(routes.size())
    for id in SHOPS.SIDES:
        road_shop_bays.append(SHOPS.parking_bay(id))
    for i in KINDS.size():
        var mm := MultiMesh.new()
        mm.transform_format=MultiMesh.TRANSFORM_3D
        mm.use_colors=true
        mm.use_custom_data=true
        mm.mesh=MESH.mesh(KINDS[i])
        mm.instance_count=LIMITS[i]
        mm.visible_instance_count=0
        var node := MultiMeshInstance3D.new()
        node.name=KINDS[i]
        node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        node.multimesh=mm
        # Positions move around the region; keep the aggregate AABB stable while rendering.
        node.custom_aabb=AABB(Vector3(-1900,-6,18),Vector3(2470,129.,1560.))
        add_child(node)
        batches.append(node)
    _seed_outer_sidewalks()

func focus_on(p: Vector3,v: Vector3) -> void:
    focus=Vector2(p.x,p.z)
    moving_player=Vector2(v.x,v.z)

func _route_key(a: Vector2,b: Vector2) -> Vector4:
    if a.x>b.x or (is_equal_approx(a.x,b.x) and a.y>b.y):
        return Vector4(b.x,b.y,a.x,a.y)
    return Vector4(a.x,a.y,b.x,b.y)

func _author_routes() -> void:
    var edges := {}
    for e in PLAN.edges():
        if e.kind!="garage":
            edges[_route_key(e.a,e.b)]=e
    for y in PLAN.Z.size()-1:
        for x in PLAN.X.size()-1:
            var corners := PackedVector2Array([Vector2(PLAN.X[x],PLAN.Z[y]),Vector2(PLAN.X[x+1],PLAN.Z[y]),
                Vector2(PLAN.X[x+1],PLAN.Z[y+1]),Vector2(PLAN.X[x],PLAN.Z[y+1])])
            var okay := true
            for i in 4:
                var edge := _route_key(corners[i],corners[(i+1)%4])
                if not edges.has(edge):
                    okay=false
                    break
            if not okay:
                continue
            var route := _loop(corners)
            var index := routes.size()
            routes.append(route)
            for i in (3 if PLAN.district(PLAN.cell_center(Vector2i(x,y))) in [2,4] else 2):
                var kind := (index*2+i*3)%7
                var shape := 2 if kind==0 else (1 if kind in [1,4] else 0)
                var frac := (i*.32+float(posmod(index*41+28,76))/76.*.25)
                fleet.append({"route":index,"meters":float(route.length)*frac,"pace":9.+float((i*3+index*5)%7),
                    "type":shape,"tint":PALETTE[(index+i*3)%PALETTE.size()]})
    # On the regional roads follow the actual rounded alignments, not the
    # coarse map control points. The race, pass, and main bypass stay open.
    var cedar := RP.path("Cedar Lane")
    var crown := PackedVector2Array()
    var reached := false
    for p in RP.path("Crown Boulevard"):
        if p.is_equal_approx(Vector2(-355,1280)):
            reached=true
        if reached:
            crown.append(p)
    crown.append(crown[0])
    for path in [cedar,crown]:
        var route := _distances(path,true)
        routes.append(route)
        for i in 3:
            fleet.append({"route":routes.size()-1,"meters":route.length*(.11+i*.29),"pace":10.2+i*1.8,
                "type":i,"tint":PALETTE[(i+1)%PALETTE.size()]})

func _loop(corners: PackedVector2Array,regional: bool = false) -> Dictionary:
    var track := PackedVector2Array()
    for i in corners.size():
        var before := corners[posmod(i-1,corners.size())]
        var p := corners[i]
        var after := corners[(i+1)%corners.size()]
        var came := (p-before).normalized()
        var next := (after-p).normalized()
        var entry := p-came*6.6+Vector2(-came.y,came.x)*3.85
        var exit := p+next*6.6+Vector2(-next.y,next.x)*3.85
        var control := p+Vector2(-came.y,came.x)*3.85+Vector2(-next.y,next.x)*3.85
        for j in range(7):
            var u := float(j)/6.
            track.append(entry.lerp(control,u).lerp(control.lerp(exit,u),u))
    track.append(track[0])
    return _distances(track,regional)

func _distances(track: PackedVector2Array,regional: bool) -> Dictionary:
    var lengths := PackedFloat32Array([0.])
    var total := 0.
    var bounds := Rect2(track[0],Vector2.ZERO)
    for i in range(1,track.size()):
        bounds=bounds.expand(track[i])
        total+=track[i-1].distance_to(track[i])
        lengths.append(total)
    # Generously enclose the lane offset as well as the activation radius.
    return {"path":track,"steps":lengths,"length":total,"regional":regional,
        "scan_bounds":bounds.grow(CAR_RANGE+(2.12 if regional else .02))}

func _sample(route: Dictionary,meters: float) -> Vector2:
    var points: PackedVector2Array=route.path
    var steps: PackedFloat32Array=route.steps
    var m := fposmod(meters,route.length)
    var i := clampi(steps.bsearch(m),1,points.size()-1)
    var p := points[i-1].lerp(points[i],inverse_lerp(steps[i-1],steps[i],m))
    if route.regional:
        var direction := (points[i]-points[i-1]).normalized()
        p+=Vector2(-direction.y,direction.x)*2.1
    return p

func _no_traffic(p: Vector2) -> bool:
    # Courier’s timed lane and the approach to each gold bay are always clear.
    if absf(p.x)<10. and (p.y<39. or (courier_lane and p.y<419.)):
        return true
    for bay in road_shop_bays:
        if p.distance_squared_to(bay)<5.5*5.5:
            return true
    return false

func _process(delta: float) -> void:
    if not is_visible_in_tree():
        return
    advance(delta)

func _index_walkers() -> void:
    walk_paths=pedestrians.size()
    walk_buckets.clear()
    for index in range(walk_paths):
        var person: Dictionary=pedestrians[index]
        var a: Vector2=person.a
        var b: Vector2=person.b
        var mid := (a+b)*.5
        person["middle"]=mid
        person["direction"]=(b-a).normalized()
        var lo := Vector2i(((mid-Vector2.ONE*WALK_RANGE)/WALK_CELL).floor())
        var hi := Vector2i(((mid+Vector2.ONE*WALK_RANGE)/WALK_CELL).floor())
        for y in range(lo.y,hi.y+1):
            for x in range(lo.x,hi.x+1):
                var bin := Vector2i(x,y)
                if not walk_buckets.has(bin):
                    walk_buckets[bin]=[]
                walk_buckets[bin].append(index)

func advance(delta: float) -> void:
    clock+=delta
    live_counts=[0,0,0,0,0]
    var occupied: Array[Vector2]=[]
    # Far routes can still advance their distance without sampling positions;
    # their padded bounds conservatively contain every actor we could draw.
    for index in routes.size():
        var bounds: Rect2=routes[index].scan_bounds
        active_routes[index]=int(bounds.has_point(focus))
    for vehicle in fleet:
        var index: int=vehicle.route
        var m: float=vehicle.meters
        var target: float=vehicle.pace
        if active_routes[index]==0:
            vehicle.meters=m+target*delta
            continue
        var route: Dictionary=routes[index]
        var p := _sample(route,m)
        var focus_distance := p.distance_squared_to(focus)
        if focus_distance<28.*28.:
            var heading := (_sample(route,m+3.0)-p).normalized()
            var to_player := focus-p
            if heading.dot(to_player)>1.1 and absf(heading.cross(to_player))<3.1:
                target*=.44
        vehicle.meters=m+target*delta
        var kind: int=vehicle.type
        if focus_distance>CAR_RANGE*CAR_RANGE or focus_distance<5.9*5.9 or live_counts[kind]>=LIMITS[kind] or _no_traffic(p):
            continue
        var shared := false
        for q in occupied:
            if q.distance_squared_to(p)<5.1*5.1:
                shared=true
                break
        if shared:
            continue
        var avoid := focus+moving_player*.17
        if p.distance_squared_to(avoid)<5.1*5.1:
            continue
        occupied.append(p)
        var next := _sample(route,m+1.8)
        var back := _sample(route,m-1.8)
        var direction := (next-back).normalized()
        var h := RP.elevation(p) if route.regional else PLAN.elevation(p)
        var look := Basis(Vector3.UP,atan2(-direction.x,-direction.y))
        _push(kind,Transform3D(look,Vector3(p.x,h+.10,p.y)),vehicle.tint,0.)
    if walk_paths!=pedestrians.size():
        _index_walkers()
    var here := Vector2i((focus/WALK_CELL).floor())
    for index: int in walk_buckets.get(here,[]):
        var person: Dictionary=pedestrians[index]
        var start: Vector2=person.a
        var end: Vector2=person.b
        if focus.distance_squared_to(person.middle)>WALK_RANGE*WALK_RANGE:
            continue
        var phase := fposmod(clock*person.speed+person.phase,2.)
        var p := start.lerp(end,phase if phase<1. else 2.-phase)
        if focus.distance_squared_to(p)<2.7*2.7:
            continue
        var d: Vector2=person.direction*(1. if phase<1. else -1.)
        var kind: int=person.type
        if live_counts[kind]<LIMITS[kind]:
            _push(kind,Transform3D(Basis(Vector3.UP,atan2(-d.x,-d.y)),Vector3(p.x,person.y,p.y)),person.color,person.phase)
    for i in batches.size():
        batches[i].multimesh.visible_instance_count=live_counts[i]

func _push(kind: int,xform: Transform3D,color: Color,phase: float) -> void:
    var batch:=batches[kind].multimesh
    var index: int=live_counts[kind]
    batch.set_instance_transform(index,xform)
    batch.set_instance_color(index,color)
    batch.set_instance_custom_data(index,Color(fposmod(phase,.999),0,0,1))
    live_counts[kind]+=1

func _seed_outer_sidewalks() -> void:
    for end in [[Vector2(-13.7,74),Vector2(-13.7,106)], [Vector2(13.5,92),Vector2(13.5,119)], [Vector2(-856,559),Vector2(-749,559)], [Vector2(-965,748),Vector2(-919,748)],
        [Vector2(-295,1263),Vector2(-169,1263)], [Vector2(151,1294),Vector2(224,1294)],
        [Vector2(-769,403),Vector2(-769,458)], [Vector2(-662,245),Vector2(-662,289)]]:
        for j in 2:
            var a: Vector2=end[0]
            var b: Vector2=end[1]
            pedestrians.append({"a":a,"b":b,"type":3+j,"color":PALETTE[(initial_site_count+j)%PALETTE.size()],
                    "y":RP.altitude((a+b)*.5)+(.16 if initial_site_count<2 else .14),"speed":1.05/a.distance_to(b),"phase":.16+float(j)*.76})
        initial_site_count+=1

func plan_city(block: Vector2i,data: Dictionary) -> Array[Dictionary]:
    var paths: Array[Dictionary]=[]
    var rng := RandomNumberGenerator.new()
    rng.seed=27+block.x*557+block.y*8191
    var low := Vector2(PLAN.X[block.x],PLAN.Z[block.y])
    var high := Vector2(PLAN.X[block.x+1],PLAN.Z[block.y+1])
    if block.x==4:
        return paths
    for side in [0,1,2,3]:
        var horiz: bool=side<2
        var locked := ((low.y+16.) if side==0 else high.y-16.) if horiz else ((low.x+15.) if side==2 else high.x-15.)
        if not horiz and absf(locked)<30. and block.y==0:
            continue
        var first := (low.x if horiz else low.y)+32.
        var last := (high.x if horiz else high.y)-31.
        var center := (first+last)*.5+rng.randf_range(-14.,14.)
        var a := Vector2(center-16.,locked) if horiz else Vector2(locked,center-16.)
        var b := Vector2(center+16.,locked) if horiz else Vector2(locked,center+16.)
        if not _clear(a,data) or not _clear((a+b)*.5,data) or not _clear(b,data):
            continue
        for i in (2 if side==block.y%4 else 1):
            var shade: Color=PALETTE[(block.x+i+side*2)%PALETTE.size()]
            paths.append({"a":a,"b":b,"type":3+int((i+side)%2),"color":shade,"y":.18,
                "speed":rng.randf_range(.83,1.28)/a.distance_to(b),"phase":rng.randf_range(0.,2.)})
    return paths

func _clear(p: Vector2,data: Dictionary) -> bool:
    if not SHOPS.outside_shops(Vector3(p.x,0,p.y),7.,7.):
        return false
    # Reserve the vendor pull-off, courier marker and foreground Press Row set.
    if absf(p.x)<76. and p.y<157.:
        return false
    for item in data.buildings:
        var at: Vector3=item.position
        var w: Vector2=item.bounds
        if absf(p.x-at.x)<w.x*.5+3. and absf(p.y-at.z)<w.y*.5+3.:
            return false
    for row in data.urban:
        var w := maxf(row[6],row[7])*.5+4.
        if absf(p.x-row[3])<w and absf(p.y-row[4])<w:
            return false
    return true

func decorate(host: Node3D,block: Vector2i,paths: Array) -> void:
    if paths.is_empty() or (block.x+3*block.y)%3==1:
        return
    var path: Dictionary=paths.front()
    var a: Vector2=path.a
    var b: Vector2=path.b
    var mid := (a+b)*.5
    var dir := (b-a).normalized()
    var district:=PLAN.district(mid)
    var color: Color=PLAN.COLORS[district]
    var yaw := PI*.5 if absf(dir.x)>.5 else 0.
    var frame := Basis(Vector3.UP,yaw)
    var anchor := Vector3(mid.x,.16,mid.y)+frame.x*1.3
    var street: Array=[]
    var glow: Array=[]
    B.add(street,anchor+Vector3.UP*.06,Vector3(2.6,.14,5.1),Color("#908c80"),frame)
    B.add(street,anchor+Vector3.UP*2.86,Vector3(1.5,.18,4.0),Color("#52626f"),frame)
    for sign: float in [-1.,1.]:
        B.add(street,anchor+frame.z*1.72*sign+Vector3.UP*1.38,Vector3(.10,2.74,.12),Color("#374952"),frame)
    B.add(street,anchor+frame.x*.38+Vector3.UP*.54,Vector3(.49,.13,2.30),Color("#ac9175"),frame)
    B.add(street,anchor+frame.x*.50+Vector3.UP*1.7,Vector3(.13,1.58,2.92),Color("#415263"),frame)
    B.add(glow,anchor+frame.x*.42+Vector3.UP*2.59,Vector3(.12,.15,2.87),color.lightened(.30),frame)
    var poster := anchor+frame.z*2.8
    B.add(street,poster+Vector3.UP*1.32,Vector3(.22,2.63,.55),Color("#334755"),frame)
    B.add(glow,poster+Vector3.UP*2.12,Vector3(.25,.31,.60),color.lightened(.38),frame)
    if district in [0,3]:
        for j in 3:
            B.add(street,anchor+frame.x*.63+frame.z*((j-1)*.72-2.65)+Vector3.UP*(.31+float(j%2)*.12),
                Vector3(.58,.61+float(j%2)*.23,.55),Color("#60594d").lightened(j*.09),frame)
    elif district==1:
        for j in 2:
            var p := anchor+frame.z*((j*2.-1.)*2.63)+frame.x*.72
            B.add(street,p+Vector3.UP*.22,Vector3(.82,.39,.96),Color("#aaa18a"),frame)
            B.add(street,p+Vector3.UP*.53,Vector3(.62,.54,.68),Color("#657e55"),frame)
    else:
        var placard := anchor+frame.z*3.43+frame.x*.75
        B.add(street,placard+Vector3.UP*1.18,Vector3(.17,2.41,.88),Color("#394854"),frame)
        for j in 5:
            B.add(glow,placard-frame.x*.091+Vector3.UP*(.83+j*.18),Vector3(.035,.065,.53-float(j%2)*.16),color.darkened(.22),frame)
    B.build(host,street,"Local transit shelters and route posts",false,"metal")
    B.build(host,glow,"Baked transit markers",true)
    var sign := Label3D.new()
    sign.name="District bus route sign"
    sign.text=["FOUNDRY LINK","MERIDIAN LOCAL","EXCHANGE LOOP","CANAL SHUTTLE","SKYLINE NORTH"][district]
    sign.font_size=52
    sign.outline_size=4
    sign.pixel_size=.0043
    sign.modulate=color.lightened(.6)
    sign.position=anchor-frame.x*.79+Vector3.UP*2.79
    sign.rotation.y=yaw-PI*.5
    sign.visibility_range_end=95.
    host.add_child(sign)
