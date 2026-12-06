extends RefCounted
## Streetwall additions for the existing city, not a new road graph.
const FORM := preload("res://scripts/world/built_form.gd")
const P := preload("res://scripts/world/city_layout.gd")
const A := preload("res://scripts/world/city_architecture.gd")
const S := preload("res://scripts/market/street_shops.gd")
const B := preload("res://scripts/world/city_batch.gd")
const K := preload("res://scripts/world/city_street_library.gd")
const WALK := preload("res://scripts/world/sidewalk_collection.gd")
const WALL := [Color("#a4785e"),Color("#b8ad8b"),Color("#908985"),Color("#748885"),Color("#adaeac")]
const TRIM := [Color("#634d43"),Color("#675c3f"),Color("#594957"),Color("#455b5a"),Color("#4e5e64")]
const GLASS := Color("#43545d")
const LAMP := Color("#ddbd8d")
const PAVING := [Color("#79736b"),Color("#a39680"),Color("#8b8983"),Color("#747c7a"),Color("#969b9b")]
const TYPES := ["shop row","workshop yard","planted court","transit pavilion","townhouse row"]
# Existing stages extending beyond the ordinary procedural lots.
const RESERVED := [
    Rect2(-63,52,48,68), Rect2(16,43,44,87), Rect2(-17,52,34,10),
    Rect2(-19,122,38,32), Rect2(-36,564,24,29),
]
static var roads := P.edges()

static func occupied(data: Dictionary, venues: Array) -> Array[Rect2]:
    var boxes: Array[Rect2]=[]
    boxes.append_array(RESERVED)
    for record in data.buildings:
        boxes.append(bounds(Vector2(record.position.x,record.position.z),record.bounds).grow(2.))
    for row in venues:
        var s := Vector2(row[6],row[7])
        if absf(sin(row[5]))>.5:
            s=Vector2(s.y,s.x)
        boxes.append(bounds(Vector2(row[3],row[4]),s).grow(2.))
    for t in data.turf:
        var xf: Transform3D=t[0]
        boxes.append(bounds(Vector2(xf.origin.x,xf.origin.z),Vector2(xf.basis.x.length(),xf.basis.z.length())).grow(1.3))
    for p in K.PAD_LAYOUT:
        boxes.append(bounds(Vector2(p[0],p[1]),Vector2(p[2],p[3])).grow(1.5))
    for p in WALK.SETS:
        boxes.append(bounds(Vector2(p[1],p[2]),Vector2(3.,3.)))
    return boxes

static func bounds(at: Vector2,dim: Vector2) -> Rect2:
    return Rect2(at-dim*.5,dim)

static func clear(at: Vector2, span: Vector2, held: Array[Rect2]) -> bool:
    if not A.safe(at,span) or A.in_landmark_forecourt(at):
        return false
    var box := bounds(at,span)
    for id in S.SIDES:
        if S.footprint(id).grow(6.).intersects(box) or box.grow(5.).has_point(S.parking_bay(id)):
            return false
    for rect in held:
        if box.intersects(rect):
            return false
    return true

static func generate(c: Vector2i,d: Dictionary,venues: Array) -> Array[Dictionary]:
    var held := occupied(d,venues)
    var lo := Vector2(P.X[c.x],P.Z[c.y])
    var hi := Vector2(P.X[c.x+1],P.Z[c.y+1])
    var pick := P.district((lo+hi)*.5)
    var seed := c.x*43+c.y*137
    var plans: Array[Dictionary]=[]
    var sides := [3,2,0,1] if c.x in [2,3] else [posmod(seed,4),posmod(seed+1,4),posmod(seed+2,4),posmod(seed+3,4)]
    # Full-length frontages first, with a compact fallback on busy corners.
    for side in sides:
        if plans.size()>=2: break
        var horizontal: bool=side<2
        var inward := [Vector2.DOWN,Vector2.UP,Vector2.RIGHT,Vector2.LEFT][side] as Vector2
        var tangent := Vector2(inward.y,-inward.x)
        var edge_at := Vector2((lo.x+hi.x)*.5,lo.y if side==0 else hi.y) if horizontal else Vector2(lo.x if side==2 else hi.x,(lo.y+hi.y)*.5)
        var extent := (hi.x-lo.x) if horizontal else (hi.y-lo.y)
        var edge_width := 0.0
        for e in roads:
            var a: Vector2=e.a
            var b: Vector2=e.b
            if edge_at.distance_to(Geometry2D.get_closest_point_to_segment(edge_at,a,b))<.02:
                if e.kind=="skyway": break # Keep the full approach and supports open.
                edge_width=float(e.width)
                break
        if edge_width==0.: continue
        var offsets := [0.0,-.23,.23,-.34,.34]
        if seed%2==1: offsets=[0.0,.23,-.23,.34,-.34]
        var placed := false
        for frontage: float in [35.,25.,17.]:
            if placed: break
            var depth := 13.5 if frontage>=25. else 10.5
            var span := Vector2(frontage,depth) if horizontal else Vector2(depth,frontage)
            for spread: float in offsets:
                if absf(spread)*extent+frontage*.5>extent*.5-20.: continue
                var at := edge_at+tangent*(extent*spread)+inward*(maxf(17.8,edge_width*.5+7.6)+depth*.5)
                if not clear(at,span,held): continue
                var style := [[1,0,1],[2,4,2],[0,3,0],[1,3,1],[3,4,0]][pick][posmod(seed+side+plans.size(),3)] as int
                if c.y==0 and c.x in [2,3] and absf(at.x)<66.:
                    style=0 if c.x==3 else 2
                var plan := {"center":at,"size":span,"width":frontage,"depth":depth,"district":pick,"style":style,
                    "inward":inward,"seed":seed+side*29,"box":bounds(at,span)}
                plans.append(plan)
                held.append(bounds(at,span).grow(3.))
                placed=true
                break
    return plans

static func decorate(plan: Dictionary,d: Dictionary, deep_form:bool=false) -> void:
    var v: Vector2=plan.center
    var q: Vector2=plan.inward
    var b := Basis(Vector3(q.y,0,-q.x),Vector3.UP,Vector3(q.x,0,q.y))
    var at := Vector3(v.x,0,v.y)
    var w: float=plan.width
    var deep: float=plan.depth
    var seed: int=plan.seed
    var mode: int=plan.style
    var district: int=plan.district
    var wall: Color=WALL[district].lerp(Color("#aaa49a"),.08*posmod(seed,4))
    var trim: Color=TRIM[district]
    var curb := Color("#878879")
    # Existing shell, detail, glass and glow batches take these modules; no live lighting.
    _box(d.far,b,at,Vector3(0,.005,0),Vector3(w,.17,deep),PAVING[district])
    _box(d.far,b,at,Vector3(0,.16,-deep*.43),Vector3(w*.96,.13,.45),curb)
    if deep_form and mode in [2,3]:
        FORM.public_space(d,plan,b,at)
    if mode==2:
        for s: float in [-1.,1.]:
            _planter(d,b,at,Vector3(s*w*.31,0,-deep*.15),minf(w*.27,7.4),trim)
            _box(d.detail,b,at,Vector3(s*w*.31,.52,deep*.20),Vector3(3.05,.16,.64),Color("#84664e"))
            for i in 2:
                _box(d.detail,b,at,Vector3(s*w*.31+(i-.5)*1.86,.31,deep*.20),Vector3(.14,.49,.48),trim)
        # Planted ends leave an open crossing through the center.
        B.add(d.turf,at+b*Vector3(0,.064,0),Vector3(w-2.0,.09,deep-1.7),Color("#687951"),b)
        return
    if mode==3:
        var roof_height := 4.0
        for s: float in [-1.,1.]:
            for t: float in [-1.,1.]:
                _box(d.detail,b,at,Vector3(s*w*.36,2.,t*deep*.255),Vector3(.22,4.,.23),trim)
        _box(d.far,b,at,Vector3(0,roof_height,.6),Vector3(w*.84,.36,deep*.76),wall)
        var screen := at+b*Vector3(0,1.85,deep*.35)
        _box(d.glass,b,at,Vector3(0,1.85,deep*.35),Vector3(w*.70,2.25,.14),GLASS)
        d.hulls.append([screen,Vector3(w*.70,2.25,.14) if absf(q.y)>.5 else Vector3(.14,2.25,w*.70)])
        _box(d.detail,b,at,Vector3(0,.64,deep*.17),Vector3(w*.58,.22,.58),trim)
        _box(d.light,b,at,Vector3(0,3.79,-deep*.23),Vector3(w*.44,.05,.12),LAMP.darkened(.28))
        return
    var bays := 4 if w>=30. else (3 if w>=23. else 2)
    var pitch := w*.94/bays
    for n in bays:
        var x := (n-(bays-1)*.5)*pitch
        var offset := float(posmod(seed+n*7,4))*.43
        var height := (6.9 if mode==4 else 5.1)+float(posmod(seed+n*13,5))*.52
        var wall_depth := deep*.51
        var z := deep*.17+(minf(offset,deep*.075-.24) if deep_form else offset)
        var face := z-wall_depth*.5
        var tone := wall.lerp(trim,float(posmod(seed+n*3,5))*.095)
        var base := Vector3(x,height*.5,z)
        var inset := 0.0
        if deep_form:
            inset=FORM.bay(d,plan,b,at,x,pitch,z,wall_depth,height,n)
        else:
            _box(d.far,b,at,base,Vector3(pitch-.42,height,wall_depth),tone)
            var collision_at := at+b*base
            var dim := Vector2(pitch-.42,wall_depth) if absf(q.y)>.5 else Vector2(wall_depth,pitch-.42)
            d.hulls.append([collision_at,Vector3(dim.x,height,dim.y)])
        _box(d.far,b,at,Vector3(x,height+.07,z),Vector3(pitch-.23,.22,wall_depth+.24),trim)
        var pane_y := minf(height-.9,4.48)
        if mode==1:
            _box(d.detail,b,at,Vector3(x,1.60,face+inset-.052),Vector3(pitch*.71,2.85,.16),trim.lightened(.09))
            for rib in 5:
                _box(d.detail,b,at,Vector3(x,.56+rib*.46,face+inset-.146),Vector3(pitch*.67,.042,.06),trim.darkened(.24))
            _box(d.detail,b,at,Vector3(x-.24,height+.56,z),Vector3(1.62,.86,1.16),tone.darkened(.16))
        else:
            _box(d.glass,b,at,Vector3(x-pitch*.17,1.79,face-.102),Vector3(pitch*.42,2.40,.12),GLASS)
            # Side reveals and a dark opaque slab make an inset read without seeing inside.
            _box(d.detail,b,at,Vector3(x+pitch*.21,1.22,face+inset-.086),Vector3(1.25 if deep_form else .90,2.40,.11),trim.darkened(.34))
            _box(d.detail,b,at,Vector3(x+pitch*.21,2.61,face-.33),Vector3(1.36,.16,.78),trim)
            _box(d.glass,b,at,Vector3(x,pane_y,face-.067),Vector3(pitch*.66,1.18,.092),GLASS.lightened(.09))
            _box(d.detail,b,at,Vector3(x,3.37,face-.61),Vector3(pitch*.89,.17,1.28 if mode==0 else .85),trim)
        _box(d.detail,b,at,Vector3(x,3.14,face-.19),Vector3(pitch*.56,.25,.11),tone.darkened(.38))
        _box(d.light,b,at,Vector3(x,3.12,face-.265),Vector3(.74,.055,.045),LAMP.darkened(.35))
    if mode==1:
        for sx: float in [-.38,.36]:
            _box(d.detail,b,at,Vector3(w*sx,.62,-deep*.29),Vector3(1.5,1.08,1.02),trim.lightened(.10))
    else:
        _planter(d,b,at,Vector3(w*.31,0,-deep*.31),minf(w*.25,5.),trim)

static func _planter(d: Dictionary,b: Basis,at: Vector3,p: Vector3,w: float,c: Color) -> void:
    _box(d.detail,b,at,p+Vector3.UP*.25,Vector3(w,.42,1.26),c)
    for j in 3:
        var g := Color("#596d49").lightened(.035*j)
        _box(d.detail,b,at,p+Vector3((j-1)*w*.27,.51,.041*j),Vector3(w*.24,.31+.08*j,.94),g,Basis(Vector3.UP,.14*j))

static func _box(items: Array,b: Basis,at: Vector3,offset: Vector3,size: Vector3,tint: Color,local := Basis.IDENTITY) -> void:
    B.add(items,at+b*offset,size,tint,b*local)
