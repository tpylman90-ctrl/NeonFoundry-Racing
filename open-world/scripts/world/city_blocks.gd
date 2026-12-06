extends RefCounted
const PLAN := preload("res://scripts/world/city_layout.gd")
const BATCH := preload("res://scripts/world/city_batch.gd")
const KIT := preload("res://scripts/world/city_street_library.gd")
const ART := preload("res://scripts/world/city_art.gd")
const ARCH := preload("res://scripts/world/city_architecture.gd")


static func profile(c: Vector2i) -> Dictionary:
    var center := PLAN.cell_center(c)
    var d := PLAN.district(center)
    var rng := RandomNumberGenerator.new()
    rng.seed = 37017+c.x*2557+c.y*7919
    var lo := Vector2(PLAN.X[c.x]+17,PLAN.Z[c.y]+17)
    var hi := Vector2(PLAN.X[c.x+1]-17,PLAN.Z[c.y+1]-17)
    var lots: Array[Rect2] = []
    if c.x==4:
        lots.append(Rect2(lo.x+3,lo.y+4,PLAN.CANAL_L-lo.x-15,hi.y-lo.y-8))
        lots.append(Rect2(PLAN.CANAL_R+12,lo.y+4,hi.x-PLAN.CANAL_R-15,hi.y-lo.y-8))
    else:
        var half := (hi-lo)*.5
        for oz in range(2):
            for ox in range(2):
                lots.append(Rect2(lo+Vector2(ox,oz)*half+Vector2(6,6),half-Vector2(12,12)))
    var far: Array = []
    var turf: Array = []
    var details: Array = []
    var lights: Array = []
    var props := {}
    var hulls: Array[Array] = []
    var glass: Array = []
    var buildings: Array = []
    var anchors := ARCH.layout_at(c)
    for i in lots.size():
        var lot := lots[i]
        var pos := lot.get_center()
        if d==1 and (i==1 or (i==2 and c.y%2==0)):
            _park(far,turf,props,pos,lot.size,c,i)
            continue
        var w := lot.size.x*rng.randf_range(.58,.90)
        var l := lot.size.y*rng.randf_range(.52,.81)
        var plan := Vector2(w,l)
        var at := Vector3(pos.x,0,pos.y)
        var hold := Rect2(pos-plan*.5-Vector2(2.6,2.6),plan+Vector2(5.2,5.2))
        if c.y==0 and c.x in [2,3] and absf(pos.x)<80.:
            continue
        if not ARCH.safe(pos,plan) or _has_overlap(hold,anchors):
            continue
        var index := posmod(c.x*3+c.y*7+i*5,8)
        var h: float=ARCH.BANK[d][index][4]*rng.randf_range(.78,1.17)
        _add_building(d,index,at,w,h,l,c.x*97+c.y*69+i*38,false,far,glass,details,lights,hulls,buildings)
    if c.x==4:
        for x in [PLAN.CANAL_L-5.5, PLAN.CANAL_R+5.5]:
            _walkway(far,details,lights,Vector2(x,center.y),Vector2(9,hi.y-lo.y),PLAN.COLORS[d],d)
        ART.waterside(details,lights,center.y,lo.y,hi.y,c.y)
    else:
        _walkway(far,details,lights,center,hi-lo,PLAN.COLORS[d],d)
        ART.block_street(c,d,center,lo,hi,far,details,lights)
    KIT.apply_cell(props,c,d)
    # Infilled buildings are inserted only after the normal plot reservation pass.
    var annex := {"far":[],"glass":[],"detail":[],"light":[],"hulls":[],"buildings":[]}
    for row in anchors:
        var p := Vector3(row[2],0.,row[3])
        var signature := ARCH.SIGNATURE.has(row)
        _add_building(row[0],row[1],p,row[4],row[6],row[5],int(row[2]+row[3]*3),signature,
            annex.far,annex.glass,annex.detail,annex.light,annex.hulls,annex.buildings)

    # Streetwall infill gives the larger blocks a lower, nearer layer along the drive.
    # The first pass puts orthogonal envelopes around both the new and existing lots.
    if c.x!=4:
        var used: Array = buildings+annex.buildings
        for side: int in [-1,1]:
            for slot in 2:
                var x: float=PLAN.X[c.x]+23.4 if side<0 else PLAN.X[c.x+1]-23.4
                var z: float=lerpf(PLAN.Z[c.y],PLAN.Z[c.y+1],.26+slot*.48)
                if c.y==0 and c.x in [2,3] and absf(x)<80.:
                    continue
                var p := Vector2(x,z)
                var seed := c.x*91+c.y*73+side*7+slot*111
                var w := 9.8+float(posmod(seed,6))*.64
                var l := 12.+float(posmod(seed+4,7))*.87
                if not ARCH.safe(p,Vector2(w,l)) or ARCH.in_landmark_forecourt(p):
                    continue
                var outside := Rect2(p-Vector2(w,l)*.5-Vector2(2.4,2.4),Vector2(w,l)+Vector2(4.8,4.8))
                if _near_another(outside,used):
                    continue
                var index := posmod(seed,8)
                var h: float=clampf(ARCH.BANK[d][index][4]*(.36+float(posmod(seed+7,4))*.052),8.8,31.)
                _add_building(d,index,Vector3(x,0,z),w,h,l,seed,false,annex.far,annex.glass,annex.detail,annex.light,annex.hulls,annex.buildings)
                used.append(annex.buildings.back())
    return {"far":far,"detail":details,"light":lights,"hulls":hulls,"turf":turf,"props":props,"glass":glass,"buildings":buildings,"annex":annex}

static func _near_another(test: Rect2, fits: Array) -> bool:
    for record in fits:
        var p: Vector3=record.position
        var dim: Vector2=record.bounds
        if test.intersects(Rect2(Vector2(p.x,p.z)-dim*.5,dim)):
            return true
    return false

static func _has_overlap(held: Rect2, anchors: Array) -> bool:
    for row in anchors:
        var dim := Vector2(row[4],row[5])+Vector2(3.0,3.0)
        var box := Rect2(Vector2(row[2],row[3])-dim*.5,dim)
        if box.intersects(held):
            return true
    return false

static func _add_building(d: int, v: int, p: Vector3, w: float, h: float, l: float, seed: int,
        signature: bool, far: Array, glass: Array, detail: Array, light: Array, hulls: Array, buildings: Array) -> void:
    var kit := ARCH.skin(d,v,p,w,h,l,seed)
    far.append_array(kit.shell)
    detail.append_array(kit.trim)
    glass.append_array(kit.glass)
    light.append_array(kit.glow)
    hulls.append_array(kit.hulls)
    buildings.append({"name":ARCH.describe(d,v),"district":d,"preset":v,"position":p,
        "bounds":Vector2(w,l),"height":h,"signature":signature})

static func _walkway(far: Array, details: Array, lights: Array, p: Vector2, size: Vector2, color: Color, d: int) -> void:
    var at := Vector3(p.x,0,p.y)
    BATCH.add(far,at+Vector3.DOWN*.035,Vector3(size.x,.13,size.y),KIT.CURB_TONES[d])
    for s in [-1.,1.]:
        for f in [-.38,.0,.38]:
            var post := at+Vector3(s*(size.x*.5-1.6),0,f*size.y)
            BATCH.add(details,post+Vector3.UP*2.3,Vector3(.15,4.6,.15),Color("#242e36"))
            BATCH.add(lights,post+Vector3.UP*4.6,Vector3(1.2,.13,.27),color.lightened(.46))

static func _park(far: Array, turf: Array, props: Dictionary, p: Vector2, size: Vector2, c: Vector2i, lot: int) -> void:
    var at := Vector3(p.x,.055,p.y)
    BATCH.add(turf,at,Vector3(size.x*.91,.2,size.y*.84),Color("#58724c"))
    BATCH.add(far,at+Vector3.UP*.12,Vector3(4.4,.1,size.y*.73),Color("#a89b7d"))
    BATCH.add(far,at+Vector3.UP*.12,Vector3(size.x*.75,.1,4.4),Color("#a89b7d"))
    # Keep a clear cross path; the landscape kit supplies the canopy.
    for sx in [-1.,1.]:
        KIT.place(props,"bench",at+Vector3(sx*5.8,.109,3.28),PI if sx<0. else 0.,1.)
        KIT.place(props,"planter",at+Vector3(sx*5.8,.108,-2.68),.15*sx,1.)
        KIT.place(props,"shrub",at+Vector3(sx*5.8,.46,-2.68),.21*sx,.72)
