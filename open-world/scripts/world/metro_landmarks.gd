extends RefCounted
## Six original, intentionally different destinations. Only the owning near tile
## mounts the scenery. All road-facing footprints are reserved before procedural lots.
const P := preload("res://scripts/world/metro_plan.gd")
const B := preload("res://scripts/world/city_batch.gd")
const SITES := [
    ["TRINITY EXCHANGE",Vector2(1160,3030),Vector2(88,76)],
    ["STOCKYARD INTERMODAL",Vector2(-3920,1840),Vector2(116,100)],
    ["ELM LANDING",Vector2(-2390,3830),Vector2(84,62)],
    ["SKYWAY AERODROME",Vector2(2300,1755),Vector2(118,100)],
    ["NORTH BELT INSTITUTE",Vector2(1860,4470),Vector2(90,78)],
    ["PRAIRIE MARKET",Vector2(-4300,3240),Vector2(105,78)]
]
const LIMESTONE := Color("#bab19a")
const CREAM := Color("#d4c299")
const PALE := Color("#a6a392")
const COPPER := Color("#aa7960")
const RUBBER := Color("#3d4746")
const INDUSTRIAL := Color("#64716b")
const WOOD := Color("#8e7350")
const WARM := Color("#dfb577")
const INK := Color("#435b62")
const GLASS := Color("#55717a")
const BRICK := Color("#966854")
const LEAF := Color("#647450")
const CANOPY := Color("#696954")
const AMBER := Color("#d6a34f")
const WHITE := Color("#ded5bb")

static func select(region:Node3D,clearance:Callable) -> Array[Dictionary]:
    var result:Array[Dictionary]=[]
    for id in SITES.size():
        var row:Array=SITES[id]
        var target:Vector2=row[1]
        var size:Vector2=row[2]
        var found:=false
        for ring in range(8):
            if found: break
            for j in (1 if ring==0 else ring*8):
                var t:=float(j)/float(maxi(1,ring*8))*TAU
                var candidate:=target+Vector2(cos(t),sin(t))*float(ring)*24.
                # Keep the entire landmark with one owner tile, and leave the cruise lanes untouched.
                if not acceptable(region,clearance,candidate,size): continue
                var h:float=region.ground_y(candidate)
                result.append({"id":id,"name":row[0],"p":candidate,"w":size,"h":h,
                    "rect":Rect2(candidate-size*.5,size),"key":Vector2i((candidate/P.TILE).floor())})
                found=true
                break
    return result

static func acceptable(region:Node3D,clearance:Callable,p:Vector2,dim:Vector2)->bool:
    if not P.in_metro(p) or P.extension(p)<250. or p.distance_to(Vector2(925,3045))<100.: return false
    if Vector2i(((p-dim*.5)/P.TILE).floor())!=Vector2i(((p+dim*.5)/P.TILE).floor()): return false
    var top:float=region.ground_y(p)
    var nx:=ceili(dim.x/8.)
    var nz:=ceili(dim.y/8.)
    for z in range(nz+1):
        for x in range(nx+1):
            var q:=p+dim*(Vector2(float(x)/nx,float(z)/nz)-Vector2.ONE*.5)
            if P.water(q) or float(clearance.call(q))<7.: return false
            if absf(float(region.ground_y(q))-top)>2.9: return false
    return true

static func shape(site:Dictionary,region:Node3D) -> Dictionary:
    var o:=Vector3(site.p.x,site.h,site.p.y)
    var m:={"shell":[],"glass":[],"trim":[],"sign":[],"green":[],"hulls":[],"marker":[]}
    match site.id:
        0: _exchange(m,region,o)
        1: _stockyard(m,region,o)
        2: _landing(m,region,o)
        3: _aerodrome(m,region,o)
        4: _campus(m,region,o)
        5: _market(m,region,o)
    return m

static func attach(host:Node3D,site:Dictionary,region:Node3D)->int:
    var o:=Vector3(site.p.x,site.h,site.p.y)
    var g:=shape(site,region)
    var scene:=Node3D.new()
    scene.name=site.name
    host.add_child(scene)
    B.build(scene,g.shell,"Landmark structure",false,"cast")
    B.build(scene,g.glass,"Opaque landmark glazing",false,"architectural_glass")
    B.build(scene,g.trim,"Fixtures and pavement",false,"metal")
    B.build(scene,g.sign,"Static navigation accents",true)
    B.build(scene,g.green,"Planted strips",false,"grass")
    var terrain_solid:=StaticBody3D.new()
    scene.add_child(terrain_solid)
    for pair in g.hulls:
        B.solid(terrain_solid,pair[0],pair[1])
    for record in g.marker:
        var label:=Label3D.new()
        label.name="Site lettering"
        label.text=site.name
        label.font_size=72
        label.pixel_size=.012
        label.outline_size=3
        label.modulate=Color("#eee3c9")
        label.position=o+record
        label.rotation.y=PI
        scene.add_child(label)
    return g.shell.size()+g.glass.size()+g.trim.size()+g.sign.size()+g.green.size()

static func _exchange(m:Dictionary,r:Node3D,o:Vector3)->void:
    _pad(m.trim,r,o,Vector2(0.,-22.),Vector2(74.,20.),PALE)
    _mass(m,o+Vector3(0,5,8),Vector3(61,10,41),LIMESTONE)
    for side:float in [-1.,1.]:
        var x:=side*(15. if side>0. else 12.4)
        var h:=77. if side>0. else 54.
        var span:=Vector3(24.1,h,23.7)
        _mass(m,o+Vector3(x,10.+h*.5,9.),span,PALE.darkened(.10 if side>0. else .16))
        _mass(m,o+Vector3(x+side*1.4,10.+h+5.0,9.),Vector3(16.4,10.,16.1),LIMESTONE)
        _mass(m,o+Vector3(x+side*1.4,10.+h+12.3,9.),Vector3(10.4,4.6,9.1),INDUSTRIAL)
        for i in 6:
            var k:float=(i-2.5)*3.68
            _add(m.glass,o+Vector3(x+k,10.+h*.51,-2.97),Vector3(2.81,h*.92,.24),GLASS.lerp(INK,.078*i))
            _add(m.glass,o+Vector3(x+k,10.+h*.51,20.98),Vector3(2.81,h*.92,.24),GLASS)
            _add(m.glass,o+Vector3(x+12.13*side,10.+h*.51,9.+k),Vector3(.23,h*.90,2.75),GLASS)
        for i in 7:
            var y:=13.+i*(h-4.)/7.
            _add(m.trim,o+Vector3(x,y,-3.13),Vector3(24.75,.31,.27),INDUSTRIAL)
        _add(m.sign,o+Vector3(x+side*1.4,10.+h+14.8,9.),Vector3(.69,.57,.69),COPPER)
    for i in 7:
        var x:float=(i-3)*7.9
        _add(m.glass,o+Vector3(x,3.58,-12.58),Vector3(5.23,6.02,.26),INK)
        _add(m.shell,o+Vector3(x+3.09,3.9,-12.82),Vector3(.48,7.4,.52),LIMESTONE)
    _add(m.trim,o+Vector3(0,7.8,-15.5),Vector3(50.,.57,6.5),INDUSTRIAL)
    for v:float in [-1.,1.]:
        _planted(m,r,o,Vector2(v*24.,-23.),Vector2(10.,3.4))
        _bench(m,r,o,Vector2(v*15.,-25.))
    _sign(m,o,Vector3(0.,8.8,-19.2),16.1)
    _pad(m.trim,r,o,Vector2(0.,-30.),Vector2(12.,4.),AMBER)

static func _stockyard(m:Dictionary,r:Node3D,o:Vector3)->void:
    _pad(m.trim,r,o,Vector2(0,-4),Vector2(100,69),RUBBER)
    _mass(m,o+Vector3(0,6.6,24),Vector3(90,13.2,34),INDUSTRIAL)
    _add(m.shell,o+Vector3(0,13.4,24),Vector3(91,.6,36),PALE)
    for i in 6:
        var x:float=(i-2.5)*13.6
        _add(m.trim,o+Vector3(x,3.25,6.84),Vector3(9.2,6.2,.27),RUBBER)
        for j in 8:
            _add(m.trim,o+Vector3(x,.67+.69*j,6.61),Vector3(8.7,.10,.15),INDUSTRIAL.lightened(.15))
        _add(m.sign,o+Vector3(x,6.92,6.35),Vector3(1.2,.22,.12),AMBER)
        _add(m.trim,o+Vector3(x,8.14,4.39),Vector3(10.9,.38,5.1),COPPER)
    var freight_tints:=[Color("#955544"),Color("#63766e"),Color("#7b7950"),Color("#5f6878")]
    for lane in 3:
        for j in 4:
            var stack_at:=Vector2((j-1.5)*12.2,-12.-lane*8.4)
            if lane==1 and j in [1,2]: continue
            var h:float=r.ground_y(Vector2(o.x,o.z)+stack_at)-o.y
            var tier:=mini(3,1+posmod(j+lane*3,3))
            for level in tier:
                var a:=o+Vector3(stack_at.x,h+1.39+level*2.68,stack_at.y)
                var color:Color=freight_tints[posmod(j*3+lane+level*3,4)]
                _mass(m,a,Vector3(9.85,2.63,3.82),color)
                for bar in 7:
                    _add(m.trim,a+Vector3((bar-3)*1.34,0,-1.95),Vector3(.079,2.31,.079),color.darkened(.21))
    for s:float in [-1.,1.]:
        _mass(m,o+Vector3(s*45.,11.7,-25.),Vector3(1.6,23.4,2.1),AMBER)
        _add(m.trim,o+Vector3(s*45.,20.,-19.),Vector3(1.3,1.45,14.9),AMBER)
    _mass(m,o+Vector3(0,23.,-25.),Vector3(94.,2.1,2.3),AMBER)
    _add(m.trim,o+Vector3(9.3,21.6,-25.),Vector3(5.1,1.8,4.4),INDUSTRIAL)
    _add(m.trim,o+Vector3(9.3,17.5,-25.),Vector3(.19,6.7,.19),RUBBER)
    _sign(m,o,Vector3(0.,10.8,6.28),23.)

static func _landing(m:Dictionary,r:Node3D,o:Vector3)->void:
    _pad(m.trim,r,o,Vector2(0,-8),Vector2(70,27),WOOD)
    for i in 13:
        _pad(m.trim,r,o,Vector2((i-6)*4.9,-8.),Vector2(.095,24.3),WOOD.darkened(.31))
    _mass(m,o+Vector3(-19,3.4,10),Vector3(27.,6.8,19.),LIMESTONE)
    _add(m.shell,o+Vector3(-19,7.15,9.5),Vector3(30.4,.69,22.3),CANOPY)
    for i in 5:
        _add(m.glass,o+Vector3(-19+(i-2)*4.31,2.7,.4),Vector3(3.91,3.6,.32),GLASS.lightened(.08))
    for i in 3:
        var x:float=4.+i*10.4
        for side:float in [-1.,1.]:
            _add(m.trim,o+Vector3(x+side*3.4,2.1,12.),Vector3(.23,4.0,.29),WOOD)
        _add(m.shell,o+Vector3(x,4.15,12.),Vector3(8.4,.31,9.6),CANOPY, Basis(Vector3.RIGHT,.18))
        _bench(m,r,o,Vector2(x,10.2))
        _bench(m,r,o,Vector2(x,-14.5))
        _planted(m,r,o,Vector2(x,-20.),Vector2(4.3,2.3))
    for i in 9:
        _add(m.trim,o+Vector3((i-4)*7.6,1.05,-21.2),Vector3(.18,1.8,.19),WOOD)
    _add(m.trim,o+Vector3(0,1.75,-21.2),Vector3(61.3,.16,.20),WOOD)
    _sign(m,o,Vector3(-19,5.75,.04),12.7)

static func _aerodrome(m:Dictionary,r:Node3D,o:Vector3)->void:
    _pad(m.trim,r,o,Vector2(0,-22),Vector2(108.,38.),RUBBER)
    for i in 11:
        _pad(m.sign,r,o,Vector2((i-5)*8.6,-18.),Vector2(3.7,.31),WHITE,.157)
    for s:float in [-1.,1.]:
        _pad(m.sign,r,o,Vector2(49.*s,-18.),Vector2(.36,29.),WHITE,.157)
        for i in 5:
            _pad(m.sign,r,o,Vector2(45.4*s,-30.+i*5.0),Vector2(4.6,.30),WHITE,.157)
        for i in 8:
            var q:=Vector2((i-3.5)*13.2,-18.+s*17.2)
            _pad(m.sign,r,o,q,Vector2(.51,.51),WARM,.157)
    for i in 3:
        var x:float=(i-1)*34.5
        _mass(m,o+Vector3(x,6.2,21),Vector3(30.8,12.4,31.),PALE)
        for s:float in [-1.,1.]:
            _add(m.shell,o+Vector3(x,12.9,21.+s*8.),Vector3(32.6,.66,17.1),INDUSTRIAL,Basis(Vector3.RIGHT,s*.17))
        _add(m.trim,o+Vector3(x,4.8,5.25),Vector3(24.9,8.9,.60),INK)
        for j in 9:
            _add(m.trim,o+Vector3(x+(j-4)*2.58,4.81,4.88),Vector3(.105,8.16,.13),INDUSTRIAL.lightened(.14))
        _add(m.glass,o+Vector3(x,10.2,5.15),Vector3(24.3,1.36,.49),GLASS)
    _mass(m,o+Vector3(47.6,13.,30.),Vector3(6.1,26.,6.0),CREAM)
    _mass(m,o+Vector3(47.6,26.1,30.),Vector3(10.9,3.5,9.6),INK)
    _add(m.glass,o+Vector3(47.6,26.3,25.09),Vector3(9.8,2.06,.37),GLASS)
    _add(m.sign,o+Vector3(47.6,29.0,30.),Vector3(.67,.52,.67),WARM)
    _sign(m,o,Vector3(0.,11.74,4.77),16.0)

static func _campus(m:Dictionary,r:Node3D,o:Vector3)->void:
    _planted(m,r,o,Vector2(0,-18.),Vector2(66,27))
    _pad(m.trim,r,o,Vector2(0,-17.5),Vector2(5.4,29.),PALE)
    _pad(m.trim,r,o,Vector2(0,-11.),Vector2(71.,6.1),PALE)
    _mass(m,o+Vector3(0,8.2,15.5),Vector3(74.,16.4,32.),BRICK)
    _add(m.shell,o+Vector3(0,16.64,15.5),Vector3(76.,.51,34.),CREAM)
    for s:float in [-1.,1.]:
        _mass(m,o+Vector3(s*26.,17.1,22.),Vector3(13.4,6.6,15.6),BRICK.darkened(.14))
        _add(m.shell,o+Vector3(s*26.,20.69,22.),Vector3(15.7,.88,17.5),CANOPY)
        _bench(m,r,o,Vector2(s*20.,-21.))
        _planted(m,r,o,Vector2(s*26.,-28.),Vector2(8.6,2.9))
    for j in 10:
        var x:float=(j-4.5)*6.65
        _add(m.shell,o+Vector3(x,2.55,-3.6),Vector3(.61,5.1,1.01),CREAM)
        _add(m.glass,o+Vector3(x,8.25,-.72),Vector3(3.29,3.77,.49),GLASS)
        _add(m.glass,o+Vector3(x,13.25,-.72),Vector3(3.01,3.51,.42),GLASS)
    _add(m.shell,o+Vector3(0,4.91,-3.4),Vector3(66.,.59,7.3),CREAM)
    _sign(m,o,Vector3(0,6.42,-7.16),18.9)

static func _market(m:Dictionary,r:Node3D,o:Vector3)->void:
    _pad(m.trim,r,o,Vector2(0,-14),Vector2(96,28),PALE)
    var colors:=[CREAM,BRICK,INDUSTRIAL,COPPER,LIMESTONE]
    for j in 5:
        var x:float=(j-2)*17.9
        var height:=5.9+posmod(j*7,4)*.54
        var c:Color=colors[j]
        _mass(m,o+Vector3(x,height*.5,12.),Vector3(16.7,height,23.),c)
        _add(m.shell,o+Vector3(x,height+.28,12.),Vector3(17.5,.55,24.1),CANOPY)
        _add(m.glass,o+Vector3(x-2.2,2.63,.43),Vector3(8.19,3.4,.23),INK)
        _add(m.trim,o+Vector3(x+4.7,1.74,.43),Vector3(2.18,3.32,.38),c.darkened(.27))
        for n in 9:
            var tone:=c if n%2==0 else CREAM
            _add(m.trim,o+Vector3(x+(n-4)*1.56,4.39,-1.54),Vector3(1.56,.18,4.13),tone,Basis(Vector3.RIGHT,-.17))
        _bench(m,r,o,Vector2(x,-5.5))
        _planted(m,r,o,Vector2(x-5.,-11.4),Vector2(5.,2.1))
    for j in 11:
        _pad(m.sign,r,o,Vector2((j-5)*7.6,-19.),Vector2(.14,7.1),WHITE,.157)
    _sign(m,o,Vector3(0.,7.50,0.16),18.1)

static func _sign(m:Dictionary,o:Vector3,v:Vector3,width:float) -> void:
    _add(m.trim,o+v,Vector3(width,1.69,.41),RUBBER)
    m.marker.append(v+Vector3(0,0,-.25))

static func _bench(m:Dictionary,r:Node3D,o:Vector3,q:Vector2)->void:
    var y:float=r.ground_y(Vector2(o.x,o.z)+q)
    var p:=Vector3(o.x+q.x,y,o.z+q.y)
    for z in 3: _add(m.trim,p+Vector3(0,.61,z*.14),Vector3(2.82,.10,.093),WOOD)
    for j:float in [-1.,1.]:
        _add(m.trim,p+Vector3(j*.97,.34,.13),Vector3(.13,.56,.50),RUBBER)
    _add(m.trim,p+Vector3(0,.94,.39),Vector3(2.78,.33,.10),WOOD)

static func _planted(m:Dictionary,r:Node3D,o:Vector3,q:Vector2,s:Vector2)->void:
    _pad(m.trim,r,o,q,s,LIMESTONE,.24)
    _pad(m.green,r,o,q,s*.85,LEAF,.37)

static func _pad(rows:Array,r:Node3D,o:Vector3,q:Vector2,s:Vector2,c:Color,rise:float=.10)->void:
    # Sample each tile with local pitch to hug the gentle terrain.
    var nx:=maxi(1,ceili(s.x/7.8))
    var nz:=maxi(1,ceili(s.y/7.8))
    for x in nx:
        for z in nz:
            var p:=Vector2(o.x,o.z)+q+s*(Vector2((x+.5)/nx,(z+.5)/nz)-Vector2.ONE*.5)
            var y:float=r.ground_y(p)
            var dx:float=r.ground_y(p+Vector2(1.,0.))-r.ground_y(p-Vector2(1.,0.))
            var dz:float=r.ground_y(p+Vector2(0.,1.))-r.ground_y(p-Vector2(0.,1.))
            var local:=Basis(Quaternion(Vector3.UP,Vector3(-dx,2.,-dz).normalized()))
            _add(rows,Vector3(p.x,y+rise,p.y),Vector3(s.x/nx+.014,.065,s.y/nz+.014),c,local)

static func _mass(m:Dictionary,p:Vector3,s:Vector3,c:Color)->void:
    _add(m.shell,p,s,c)
    m.hulls.append([p,s])

static func _add(a:Array,p:Vector3,s:Vector3,c:Color,basis:=Basis.IDENTITY)->void:
    B.add(a,p,s,c,basis)

static func ordinary(at:Vector3,span:Vector2,h:float,kind:String,seed:int,tone:Color,shell:Array,glass:Array,near:Array)->void:
    if kind=="TRINITY CENTER":
        var variant:=posmod(seed,4)
        var h2:=3.0+variant*2.9
        var crown_w:=span.x*(.41+variant*.067)
        var crown_d:=span.y*(.55-variant*.054)
        var ox:=span.x*(variant-1.5)*.08
        _add(shell,at+Vector3(ox,h+h2*.5,span.y*.13),Vector3(crown_w,h2,crown_d),tone.darkened(.27))
        _add(shell,at+Vector3(ox,h+h2+.16,span.y*.13),Vector3(crown_w+.38,.32,crown_d+.41),CREAM.darkened(.23))
        var band:=h*(.18+variant*.12)
        _add(shell,at+Vector3(0,band,0),Vector3(span.x+.91,.59,span.y+.81),tone.darkened(.33))
        for x:float in [-.37,.37]:
            _add(near,at+Vector3(x*span.x,h*.44,-span.y*.517),Vector3(.28,h*.81,.26),INDUSTRIAL)
        _add(near,at+Vector3(0,4.6,-span.y*.524),Vector3(span.x*.87,.28,1.68),GRADIENT(variant))
        for i in 4:
            var u:float=(i-1.5)*span.x*.21
            _add(glass,at+Vector3(u,2.46,span.y*.52),Vector3(span.x*.18,3.41,.45),GLASS)
            _add(near,at+Vector3(u,3.71,span.y*.543),Vector3(span.x*.18,.22,.16),LIMESTONE.darkened(.14))
    elif kind in ["STOCKYARD FREIGHT","AVIATION COMMONS"]:
        var side:=span.y*.547
        _add(shell,at+Vector3(-span.x*.14,h+.63,.62),Vector3(span.x*.38,1.12,span.y*.51),INDUSTRIAL)
        _add(shell,at+Vector3(-span.x*.14,h+1.21,.62),Vector3(span.x*.42,.13,span.y*.60),PALE)
        for i in 5:
            _add(near,at+Vector3(0,.75+i*.63,side),Vector3(span.x*.68,.08,.085),INDUSTRIAL.lightened(.15))
        _add(near,at+Vector3(0,4.63,side+.56),Vector3(span.x*.85,.24,1.28),GRADIENT(posmod(seed,4)))
        for x:float in [-.40,.40]:
            _add(near,at+Vector3(x*span.x,.57,side+.25),Vector3(.24,1.08,.24),AMBER)
    else:
        var y:=h+.66+posmod(seed,3)*.18
        _add(shell,at+Vector3(-span.x*.30,y,span.y*.18),Vector3(.81,1.53,.99),tone.darkened(.33))
        _add(shell,at+Vector3(-span.x*.30,y+.83,span.y*.18),Vector3(.92,.16,1.14),tone.darkened(.29))
        var z:float=-span.y*.52
        _add(near,at+Vector3(span.x*.27,2.05,z),Vector3(1.31,3.10,.25),GRADIENT(posmod(seed,4)))
        _add(near,at+Vector3(span.x*.27,3.72,z-.55),Vector3(2.90,.19,1.42),WOOD)
        for q:float in [-.11,.11]:
            _add(near,at+Vector3(span.x*.27+q*span.x,1.83,z-.97),Vector3(.11,3.35,.14),CREAM)
        _add(near,at+Vector3(span.x*.27,.24,z-.69),Vector3(3.21,.19,1.23),LIMESTONE)
        _add(near,at+Vector3(-span.x*.21,.58,z-.51),Vector3(2.0,.51,.61),WOOD)
        _add(near,at+Vector3(-span.x*.21,.91,z-.51),Vector3(1.86,.23,.56),LEAF)

static func GRADIENT(i:int)->Color:
    return [COPPER,INDUSTRIAL,WOOD,CANOPY][i]

static func shore_pier(host:Node3D,r:Node3D,clearance:Callable)->void:
    # Physical, trimmed shoreline boardwalk. The road remains untouched.
    var center:=Vector2(-2440.,3895.)
    for x in range(-5,6):
        if float(clearance.call(center+Vector2(x*5.,0.)))<7.: return
    var planks:Array=[]
    var rails:Array=[]
    var trim:Array=[]
    for i in 30:
        var q:=center+Vector2((i-14.5)*1.77,0.)
        var y:=lerpf(.76,1.86,(i/29.0))
        _add(planks,Vector3(q.x,y,q.y),Vector3(1.735,.18,5.71),WOOD.lerp(PALE,.069*posmod(i*7,5)))
        if i%3==0:
            for s:float in [-1.,1.]:
                var ground:float=r.ground_y(q+Vector2(0,s*2.30))
                var end:=maxf(y+.79,ground+.10)
                _add(rails,Vector3(q.x,(ground+end)*.5,q.y+s*2.30),Vector3(.16,end-ground,.18),WOOD.darkened(.13))
        if i not in [0,29]:
            for s:float in [-1.,1.]:
                _add(rails,Vector3(q.x,y+.70,q.y+s*2.30),Vector3(1.81,.09,.11),CREAM)
    var west:=Vector3(center.x-22.8,.85,center.y)
    for q:float in [-1.,1.]:
        _add(trim,west+Vector3(0,.17,q*1.69),Vector3(6.8,.56,.20),INK)
        _add(trim,west+Vector3(0,.63,q*1.69),Vector3(.45,.48,.43),CREAM)
    B.build(host,planks,"Elm Shore timber pier",false,"masonry")
    B.build(host,rails,"Pier posts and deck rails",false,"metal")
    B.build(host,trim,"Pier equipment",false,"cast")
