extends RefCounted
## Authored in metres, Y up. Templates are compiled once then baked into one opaque draw per cell.
const INK := Color("#34454b")
const IRON := Color("#697476")
const ZINC := Color("#a7ac9d")
const RUBBER := Color("#292d30")
const CREAM := Color("#d7d0b9")
const WOOD := Color("#99704b")
const RED := Color("#ae4b3b")
const BLUE := Color("#457c8c")
const GOLD := Color("#c5a252")
const MOSS := Color("#536b44")
const TRIANGLE_CAP := 12000
const MODEL_RADIUS := {
    "rack":1.65,"cycle":1.09,"shelter":2.38,"transit_pole":.44,"parcel_locker":1.09,
    "parking_meter":.42,"bench":1.03,"litter_bin":.43,"hydrant":.43,"planter":.68,
    "cafe_table":.72,"a_frame":.41,"news_box":.56,"utility_box":.74,"garden_cart":.84,
    "stacked_pallets":1.06,"cargo_trolley":1.12,"drums":.84,"hose_reel":.67,"warehouse_cage":1.0,
    "cones":.73,"dock_bumper":.83,"mailbox":.51,"fence_end":1.33,"address_post":.38,
    "water_trough":.97,"irrigation_valve":.59,"trail_marker":.48,"culvert":.78,"tackle_chest":.71
}
static var bank:Dictionary={}
static var primitives:Dictionary={}
static var finish:StandardMaterial3D

static func box(parts:Array,p:Vector3,s:Vector3,c:Color,yaw:=0.) -> void:
    parts.append(["box",Transform3D(Basis(Vector3.UP,yaw).scaled_local(s),p),c])

static func drum(parts:Array,p:Vector3,s:Vector3,c:Color,axis:=Vector3.UP) -> void:
    var spin:=Quaternion(Vector3.UP,axis.normalized())
    parts.append(["drum",Transform3D(Basis(spin).scaled_local(s),p),c])

static func tube(parts:Array,a:Vector3,b:Vector3,r:float,c:Color)->void:
    if a.is_equal_approx(b): return
    var spin:=Quaternion(Vector3.UP,(b-a).normalized())
    parts.append(["tube",Transform3D(Basis(spin).scaled_local(Vector3(r*2.,a.distance_to(b),r*2.)),(a+b)*.5),c])

static func hoop(parts:Array,center:Vector3,r:float,t:float,c:Color,wheel:=true)->void:
    # Open centre, unlike a textured disk. Opaque geometry with a small flat-set tread.
    for j in 10:
        var a:=float(j)*TAU/10.
        var b:=float(j+1)*TAU/10.
        var o:=center+Vector3(cos(a),sin(a),0.)*r
        var p:=center+Vector3(cos(b),sin(b),0.)*r
        tube(parts,o,p,t,c)
        if wheel and j%2==0: tube(parts,center,o,.009,IRON)

static func model(id:String,variant:int=0)->Array:
    var parts:Array=[]
    var brand:Color=[BLUE,RED,MOSS,GOLD][posmod(variant,4)]
    match id:
        "rack":
            for x:float in [-1.03,0.,1.03]:
                var a:=Vector3(x,.04,-.33)
                var b:=Vector3(x,.71,-.33)
                var c:=Vector3(x,.84,-.21)
                var d:=Vector3(x,.84,.21)
                var e:=Vector3(x,.71,.33)
                var f:=Vector3(x,.04,.33)
                for pair in [[a,b],[b,c],[c,d],[d,e],[e,f]]: tube(parts,pair[0],pair[1],.039,IRON)
                box(parts,a,Vector3(.21,.073,.17),INK)
                box(parts,f,Vector3(.21,.073,.17),INK)
        "cycle":
            var f:=Vector3(.56,.32,0.)
            var r:=Vector3(-.56,.32,0.)
            var fork:=Vector3(.42,.96,0.)
            var saddle:=Vector3(-.26,.92,0.)
            var crank:=Vector3(-.06,.40,0.)
            hoop(parts,r,.30,.028,RUBBER)
            hoop(parts,f,.30,.028,RUBBER)
            for pair in [[r,saddle],[r,crank],[saddle,crank],[saddle,fork],[crank,fork],[f,fork]]:
                tube(parts,pair[0],pair[1],.028,brand)
            tube(parts,fork,fork+Vector3(0,.10,.01),.017,ZINC)
            tube(parts,fork+Vector3(0,.10,-.24),fork+Vector3(0,.10,.24),.024,RUBBER)
            box(parts,saddle+Vector3(-.035,.045,0),Vector3(.22,.065,.15),INK)
            drum(parts,crank,Vector3(.15,.055,.15),ZINC,Vector3.FORWARD)
            box(parts,r+Vector3(-.21,.29,0),Vector3(.07,.07,.08),RED)
        "shelter":
            for x:float in [-1.83,1.83]:
                for z:float in [-.64,.64]:
                    box(parts,Vector3(x,1.21,z),Vector3(.10,2.42,.10),INK)
                box(parts,Vector3(x,1.10,0),Vector3(.055,.98,1.18),BLUE.darkened(.18))
            box(parts,Vector3(0,2.43,0),Vector3(4.04,.19,1.73),INK)
            box(parts,Vector3(0,2.49,0),Vector3(3.96,.13,1.61),brand)
            box(parts,Vector3(0,1.28,-.64),Vector3(3.52,.79,.071),BLUE.darkened(.23))
            box(parts,Vector3(0,2.34,.883),Vector3(3.91,.085,.035),CREAM)
            parts.append_array(model("bench",variant))
            box(parts,Vector3(1.42,1.56,.728),Vector3(.46,.61,.069),CREAM)
            for j in 5: box(parts,Vector3(1.42,1.37+j*.085,.768),Vector3(.32,.027,.012),brand.darkened(j*.09))
        "transit_pole":
            drum(parts,Vector3(0,1.34,0),Vector3(.11,2.68,.11),IRON)
            box(parts,Vector3(0,2.57,0),Vector3(.55,.54,.125),brand)
            box(parts,Vector3(0,2.61,.068),Vector3(.32,.18,.022),CREAM)
            for x:float in [-.10,.10]: box(parts,Vector3(x,2.488,.077),Vector3(.067,.062,.024),INK)
            box(parts,Vector3(0,1.46,.038),Vector3(.34,.49,.09),CREAM)
            for j in 5: box(parts,Vector3(0,1.3+j*.067,.09),Vector3(.24,.019,.01),BLUE)
        "parcel_locker":
            box(parts,Vector3(0,.99,0),Vector3(1.73,1.93,.53),INK)
            for col in 3:
                for row in 5:
                    var p:=Vector3((col-1)*.537,.27+row*.326,.281)
                    box(parts,p,Vector3(.513,.301,.064),brand.lightened(.017*(col+row)))
                    box(parts,p+Vector3(.13,-.02,.034),Vector3(.076,.035,.027),INK)
            box(parts,Vector3(0,1.98,.02),Vector3(1.82,.10,.62),CREAM)
        "parking_meter":
            drum(parts,Vector3(0,.67,0),Vector3(.075,1.34,.075),IRON)
            box(parts,Vector3(0,1.34,0),Vector3(.22,.31,.19),INK)
            box(parts,Vector3(0,1.40,.101),Vector3(.13,.112,.033),BLUE)
            box(parts,Vector3(0,1.274,.106),Vector3(.063,.014,.035),CREAM)
        "bench":
            for x:float in [-.65,.65]:
                box(parts,Vector3(x,.22,0),Vector3(.09,.43,.33),IRON)
                tube(parts,Vector3(x,.39,-.16),Vector3(x,.89,-.24),.037,IRON)
            for s in 4: box(parts,Vector3(0,.45,(s-1.5)*.108),Vector3(1.84,.061,.094),WOOD.lightened(s*.03))
            for s in 3: box(parts,Vector3(0,.61+s*.113,-.224),Vector3(1.84,.091,.046),WOOD.darkened(s*.04))
        "litter_bin":
            drum(parts,Vector3(0,.385,0),Vector3(.53,.74,.53),INK)
            drum(parts,Vector3(0,.785,0),Vector3(.55,.095,.55),brand)
            for j in 8:
                var a:=float(j)*TAU/8.
                box(parts,Vector3(sin(a)*.251,.39,cos(a)*.251),Vector3(.036,.64,.029),IRON,a)
            box(parts,Vector3(0,.728,.249),Vector3(.26,.13,.071),RUBBER)
        "hydrant":
            drum(parts,Vector3(0,.39,0),Vector3(.29,.70,.29),RED)
            drum(parts,Vector3(0,.734,0),Vector3(.34,.115,.34),RED.lightened(.11))
            drum(parts,Vector3(0,.805,0),Vector3(.15,.09,.15),IRON)
            for side:float in [-1.,1.]:
                drum(parts,Vector3(side*.176,.42,0),Vector3(.19,.16,.19),RED,Vector3.RIGHT)
                drum(parts,Vector3(side*.272,.42,0),Vector3(.22,.044,.22),ZINC,Vector3.RIGHT)
            drum(parts,Vector3(0,.47,.163),Vector3(.113,.13,.113),RED,Vector3.FORWARD)
        "planter":
            drum(parts,Vector3(0,.24,0),Vector3(1.03,.48,1.03),IRON)
            drum(parts,Vector3(0,.493,0),Vector3(1.12,.075,1.12),CREAM)
            drum(parts,Vector3(0,.541,0),Vector3(.91,.047,.91),WOOD.darkened(.40))
            for j in 7:
                var a:=float(j)*2.399
                var pos:=Vector3(cos(a)*.34,.73+float(j%3)*.13,sin(a)*.34)
                drum(parts,pos,Vector3(.29,.34,.30),MOSS.lightened(float(j%4)*.09),Vector3(sin(a)*.5,1.,cos(a)*.5))
        "cafe_table":
            drum(parts,Vector3(0,.36,0),Vector3(.075,.72,.075),INK)
            drum(parts,Vector3(0,.74,0),Vector3(1.23,.071,1.23),WOOD)
            for yaw:float in [0.,PI*.5]:
                box(parts,Vector3(0,.05,0),Vector3(.95,.084,.076),INK,yaw)
            box(parts,Vector3(.17,.795,.15),Vector3(.27,.03,.19),CREAM,.3)
        "a_frame":
            for s:float in [-1.,1.]:
                for x:float in [-.23,.23]:
                    tube(parts,Vector3(x,.02,s*.26),Vector3(x,.93,s*.04),.026,WOOD)
                box(parts,Vector3(0,.57,s*.126),Vector3(.48,.59,.10),INK)
                for j in 3: box(parts,Vector3(0,.50+j*.101,s*.183),Vector3(.30-j*.047,.023,.016),CREAM)
        "news_box":
            box(parts,Vector3(0,.53,0),Vector3(.66,1.05,.61),brand)
            box(parts,Vector3(0,.69,.313),Vector3(.49,.42,.06),INK)
            box(parts,Vector3(0,.70,.352),Vector3(.39,.30,.013),CREAM)
            for j in 4: box(parts,Vector3(0,.60+j*.057,.364),Vector3(.29,.02,.01),IRON)
            box(parts,Vector3(.247,.47,.361),Vector3(.083,.066,.022),ZINC)
        "utility_box":
            box(parts,Vector3(0,.095,0),Vector3(1.19,.18,.67),CREAM)
            box(parts,Vector3(0,.68,0),Vector3(1.01,1.12,.52),MOSS.darkened(.12))
            box(parts,Vector3(0,1.25,0),Vector3(1.07,.098,.58),MOSS)
            for x:float in [-.25,.25]:
                box(parts,Vector3(x,.66,.276),Vector3(.47,.91,.024),MOSS)
                box(parts,Vector3(x-.11,.68,.30),Vector3(.03,.09,.05),IRON)
                for j in 4: box(parts,Vector3(x,.40+j*.056,.299),Vector3(.26,.018,.026),INK)
        "garden_cart","cargo_trolley":
            var base_y:=.20
            box(parts,Vector3(0,base_y,0),Vector3(1.33,.12,.86),brand)
            for x:float in [-.50,.50]:
                for z:float in [-.34,.34]:
                    drum(parts,Vector3(x,.105,z),Vector3(.21,.11,.21),RUBBER,Vector3.FORWARD)
            for z:float in [-.34,.34]:
                tube(parts,Vector3(-.56,.22,z),Vector3(-.69,1.13,z),.037,IRON)
            tube(parts,Vector3(-.69,1.13,-.34),Vector3(-.69,1.13,.34),.038,IRON)
            for n in (2 if id=="cargo_trolley" else 1):
                var w:=.61-n*.067
                box(parts,Vector3(.18,.44+n*.37,0),Vector3(w,.39,.62),WOOD.lightened(n*.10))
                box(parts,Vector3(.17,.62+n*.37,.31),Vector3(.11,.053,.015),CREAM)
        "stacked_pallets":
            for level in (2+variant%3):
                var h:=float(level)*.155
                for k in 3:
                    box(parts,Vector3(-.49+k*.49,h+.045,0),Vector3(.12,.085,.93),WOOD.darkened(.21))
                for k in 6:
                    box(parts,Vector3(0,h+.122,(k-2.5)*.162),Vector3(1.20,.066,.139),WOOD.lightened((k%3)*.065))
        "drums":
            for x:float in [-.38,.38]:
                drum(parts,Vector3(x,.46,0),Vector3(.60,.91,.60),brand)
                for y:float in [.14,.31,.69,.88]: drum(parts,Vector3(x,y,0),Vector3(.633,.049,.633),brand.darkened(.28))
                drum(parts,Vector3(x,.924,0),Vector3(.57,.047,.57),IRON)
                drum(parts,Vector3(x+.13,.954,.07),Vector3(.093,.036,.093),INK)
                box(parts,Vector3(x,.54,.293),Vector3(.31,.145,.03),CREAM)
        "hose_reel":
            box(parts,Vector3(0,.36,0),Vector3(.92,.68,.51),RED.darkened(.21))
            drum(parts,Vector3(0,.73,.317),Vector3(.74,.28,.74),IRON,Vector3.FORWARD)
            for j in range(3): hoop(parts,Vector3(0,.73,.48+j*.045),.29-j*.033,.022,RUBBER,false)
            tube(parts,Vector3(.20,.59,.55),Vector3(.42,.33,.37),.026,RUBBER)
            box(parts,Vector3(.46,.315,.35),Vector3(.23,.067,.092),GOLD)
        "warehouse_cage":
            box(parts,Vector3(0,.18,0),Vector3(1.41,.15,.94),IRON)
            for x:float in [-.65,.65]:
                for z:float in [-.40,.40]:
                    box(parts,Vector3(x,.85,z),Vector3(.058,1.37,.058),ZINC)
                    drum(parts,Vector3(x,.077,z),Vector3(.15,.08,.15),RUBBER,Vector3.FORWARD)
            for z:float in [-.40,.40]:
                for y:float in [.50,.84,1.18,1.52]: tube(parts,Vector3(-.65,y,z),Vector3(.65,y,z),.018,IRON)
            for x:float in [-.20,.25]:
                tube(parts,Vector3(x,.25,-.40),Vector3(x,1.52,-.40),.017,IRON)
            box(parts,Vector3(.07,.42,0),Vector3(.92,.49,.61),WOOD)
        "cones":
            for j in 2:
                var x:=float(j)*.72-.36
                box(parts,Vector3(x,.035,0),Vector3(.38,.072,.38),RUBBER)
                for i in 5:
                    var w:=.29-.046*i
                    drum(parts,Vector3(x,.13+i*.111,0),Vector3(w,.112,w),CREAM if i==2 else Color("#df743c"))
        "dock_bumper":
            box(parts,Vector3(0,.47,0),Vector3(1.42,.93,.22),RUBBER)
            for sign_:float in [-1.,1.]:
                for i in 5: box(parts,Vector3(sign_*.60,.16+i*.152,.124),Vector3(.19,.087,.040),GOLD)
            for x:float in [-.47,.47]: drum(parts,Vector3(x,.48,.133),Vector3(.11,.025,.11),ZINC,Vector3.FORWARD)
        "mailbox":
            box(parts,Vector3(0,.55,0),Vector3(.13,1.10,.13),WOOD)
            box(parts,Vector3(0,1.18,0),Vector3(.34,.27,.57),brand)
            drum(parts,Vector3(0,1.30,0),Vector3(.339,.58,.339),brand,Vector3.FORWARD)
            box(parts,Vector3(0,1.21,.307),Vector3(.315,.245,.042),brand.lightened(.14))
            box(parts,Vector3(0,1.29,.336),Vector3(.14,.035,.029),INK)
            box(parts,Vector3(.188,1.34,.137),Vector3(.03,.263,.045),RED)
            box(parts,Vector3(.188,1.46,.185),Vector3(.04,.094,.142),RED)
        "fence_end":
            for x:float in [-.94,.94]:
                box(parts,Vector3(x,.61,0),Vector3(.175,1.22,.18),WOOD.darkened(.14))
                box(parts,Vector3(x,1.23,0),Vector3(.22,.08,.23),WOOD)
            for y:float in [.48,.89]: box(parts,Vector3(0,y,0),Vector3(1.96,.145,.111),WOOD)
        "address_post","trail_marker":
            box(parts,Vector3(0,.63,0),Vector3(.13,1.26,.13),WOOD)
            box(parts,Vector3(0,1.24,.078),Vector3(.45,.21,.051),MOSS if id=="trail_marker" else INK)
            for j in 4: box(parts,Vector3((j-1.5)*.064,1.24,.109),Vector3(.031,.088,.011),CREAM)
        "water_trough":
            box(parts,Vector3(0,.23,0),Vector3(1.63,.43,.66),IRON)
            box(parts,Vector3(0,.453,0),Vector3(1.47,.019,.47),BLUE.darkened(.33))
            for z:float in [-.32,.32]: box(parts,Vector3(0,.47,z),Vector3(1.68,.084,.071),ZINC)
            for x:float in [-.81,.81]: box(parts,Vector3(x,.47,0),Vector3(.07,.084,.64),ZINC)
        "irrigation_valve":
            for x:float in [-.29,.29]:
                tube(parts,Vector3(x,.03,0),Vector3(x,.60,0),.059,IRON)
            tube(parts,Vector3(-.30,.60,0),Vector3(.30,.60,0),.059,IRON)
            drum(parts,Vector3(0,.60,0),Vector3(.29,.17,.29),ZINC,Vector3.RIGHT)
            tube(parts,Vector3(0,.67,0),Vector3(0,.98,0),.031,IRON)
            drum(parts,Vector3(0,.98,0),Vector3(.29,.063,.29),RED)
        "culvert":
            box(parts,Vector3(0,.20,0),Vector3(1.33,.42,.32),CREAM)
            drum(parts,Vector3(0,.22,.175),Vector3(.38,.029,.38),RUBBER,Vector3.FORWARD)
            for x:float in [-.57,.57]: box(parts,Vector3(x,.29,.15),Vector3(.19,.58,.24),CREAM)
        "tackle_chest":
            box(parts,Vector3(0,.27,0),Vector3(1.13,.52,.61),brand)
            box(parts,Vector3(0,.563,0),Vector3(1.22,.13,.69),CREAM)
            box(parts,Vector3(.24,.382,.32),Vector3(.111,.13,.053),INK)
            box(parts,Vector3(-.24,.382,.32),Vector3(.111,.13,.053),INK)
    return parts

static func raw_mesh(id:String)->Array:
    if not primitives.has(id):
        var mesh:PrimitiveMesh
        if id=="box":
            var cube:=BoxMesh.new()
            cube.size=Vector3.ONE
            mesh=cube
        else:
            var cyl:=CylinderMesh.new()
            cyl.radial_segments=6 if id=="tube" else 8
            cyl.cap_top=id!="tube"
            cyl.cap_bottom=id!="tube"
            cyl.rings=0
            cyl.top_radius=.5
            cyl.bottom_radius=.5
            cyl.height=1.
            mesh=cyl
        primitives[id]=mesh.get_mesh_arrays()
    return primitives[id]

static func compile(id:String,variant:int)->Array:
    var key:=id+str(variant)
    if bank.has(key): return bank[key]
    var v:=PackedVector3Array()
    var n:=PackedVector3Array()
    var c:=PackedColorArray()
    var ix:=PackedInt32Array()
    for part in model(id,variant):
        var src:=raw_mesh(part[0])
        var t:Transform3D=part[1]
        var normal:=t.basis.inverse().transposed()
        var base:=v.size()
        for j in src[Mesh.ARRAY_VERTEX].size():
            v.append(t*src[Mesh.ARRAY_VERTEX][j])
            n.append((normal*src[Mesh.ARRAY_NORMAL][j]).normalized())
            c.append(part[2])
        for j in src[Mesh.ARRAY_INDEX]: ix.append(base+j)
    var data:=[v,n,c,ix]
    bank[key]=data
    return data

static func mount(host:Node3D,sites:Array)->Array:
    var placed:Array=[]
    if sites.is_empty(): return placed
    var v:=PackedVector3Array()
    var n:=PackedVector3Array()
    var c:=PackedColorArray()
    var ix:=PackedInt32Array()
    var counts:={}
    for site:Dictionary in sites:
        var id:String=site.id
        var src:=compile(id,posmod(int(site.variant),4))
        if ix.size()+src[3].size()>TRIANGLE_CAP*3: continue
        placed.append(site)
        var basis:=Basis(Vector3.UP,float(site.yaw))
        var p:Vector3=site.p
        var base:=v.size()
        for j in src[0].size():
            v.append(p+basis*src[0][j])
            n.append(basis*src[1][j])
        c.append_array(src[2])
        for j in src[3]: ix.append(base+j)
        counts[id]=int(counts.get(id,0))+1
    var d:=[]
    d.resize(Mesh.ARRAY_MAX)
    d[Mesh.ARRAY_VERTEX]=v
    d[Mesh.ARRAY_NORMAL]=n
    d[Mesh.ARRAY_COLOR]=c
    d[Mesh.ARRAY_INDEX]=ix
    var mesh:=ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,d)
    if finish==null:
        finish=StandardMaterial3D.new()
        finish.vertex_color_use_as_albedo=true
        finish.roughness=.82
    mesh.surface_set_material(0,finish)
    var prop:=MeshInstance3D.new()
    prop.name="Neighborhood props"
    prop.mesh=mesh
    prop.visibility_range_end=355.
    prop.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    prop.set_meta("kit_counts",counts)
    prop.set_meta("kit_triangles",ix.size()/3)
    host.add_child(prop)
    return placed
