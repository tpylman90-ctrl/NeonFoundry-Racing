extends RefCounted
## Art layers only: the lobby, marked parking bays and purchase triggers are owned by the market.
const B := preload("res://scripts/world/city_batch.gd")
const FLOOR := preload("res://assets/interiors/shop_floor.gdshader")
const ART := preload("res://scripts/world/city_art.gd")
const BLACK := Color("#21303b")
const WHITE := Color("#eee8d8")
const STEEL := Color("#6d8796")
const GOLD := Color("#ecc178")
const OAK := Color("#ac7955")
const COOL := Color("#caeff4")
const PATCHES := {
    "upgrade":preload("res://assets/interiors/signature/Flux_Bench_Dyno.glb"),
    "paint":preload("res://assets/interiors/signature/Prism_Mixing_Pump.glb"),
    "molds":preload("res://assets/interiors/signature/Prism_Painted_Door_Molds.glb"),
}
const EXT_COLORS := [Color("#b8d2ce"),Color("#b9b0dd"),Color("#c07b99"),Color("#eab6a5"),Color("#e8d7ad")]

static func prop(room: Node3D, id: String, p: Vector3, yaw: float, block: Vector3) -> void:
    var n := PATCHES[id].instantiate() as Node3D
    n.position=p
    n.rotation.y=yaw
    room.features.add_child(n)
    B.solid(room.body,p+Vector3.UP*block.y*.5,block,Basis(Vector3.UP,yaw))

static func box(a: Array, x: float,y: float,z: float,w: float,h: float,d: float,c: Color) -> void:
    B.add(a,Vector3(x,y,z),Vector3(w,h,d),c)

# Floor treatments remain paper-thin and never change step height.
static func tiles(b: Array, id: String) -> void:
    match id:
        "craft":
            for x in range(8):
                for z in range(10):
                    var tile := Color("#7c929e").lerp(Color("#a0aeb2"),float(posmod(x*13+z*9,5))*.13)
                    box(b,(x-3.5)*1.625,.006,(z-4.5)*1.575,1.606,.010,1.554,tile)
        "upgrade":
            box(b,2.52,.013,-.59,3.42,.011,5.69,Color("#364e55"))
            for side: float in [-1.,1.]:
                for i in 10:
                    B.add(b,Vector3(2.52+side*1.72,.020,-3.07+i*.55),Vector3(.22,.013,.39),
                        GOLD if i%2==0 else BLACK,Basis(Vector3.UP,side*.36))
            for i in range(7):
                box(b,-.5,.009,-3.2+i*.89,.12,.012,.54,Color("#c29762"))
        "paint":
            for i in range(9):
                box(b,-1.73,.013,-2.94+i*.57,4.29,.015,.52,Color("#657080").lightened(.030*(i%3)))
            for x: float in [-3.80,.34]:
                for i in range(15):
                    box(b,x,.026,-3.05+i*.32,.22,.010,.072,Color("#bcc8d5"))
        "decor":
            for i in range(22):
                for j in range(6):
                    var seam := .20 if i%2==0 else -.20
                    var c := OAK.lerp(Color("#c79867"),float(posmod(i*7+j*17,11))/15.)
                    box(b,(i-10.5)*.593,.006,(j-2.5)*2.50+seam,.577,.011,2.47,c)

static func interior(r: Node3D, id: String, accent: Color) -> void:
    var b: Array=[]
    var lit: Array=[]
    var floor: Array=[]
    tiles(floor,id)
    var fitted_floor := B.build(r,floor,"District floor finish")
    if id in ["craft","decor"]:
        var surface := ShaderMaterial.new()
        surface.shader=FLOOR
        surface.set_shader_parameter("grain_atlas",B.SURFACE)
        surface.set_shader_parameter("finish_mode",int(id=="decor"))
        fitted_floor.material_override=surface
    match id:
        "craft":
            r._text("DELIVERY LOUNGE",Vector3(6.36,2.13,1.46),WHITE,.27,-PI*.5)
            for k in 3:
                box(b,6.47,1.58,.25+k*1.24,.16,2.72,1.12,Color("#324e5b"))
                box(lit,6.36,2.66,.25+k*1.24,.04,.043,.94,COOL)
            for i in 3:
                var w := 4.54-.64*i
                var z := 5.20-1.79*i
                box(b,0,4.09,z,w,.12,.47,BLACK)
                box(lit,0,4.01,z,w-.24,.040,.21,COOL)
            # Spec card, set at the viewing side rather than in the aisle.
            box(b,-.72,.49,1.40,.09,.98,.10,STEEL)
            B.add(b,Vector3(-.72,.98,1.40),Vector3(.70,.31,.085),BLACK,Basis(Vector3.RIGHT,-.44))
            r._text("FEATURED CRAFT",Vector3(-.72,.998,1.46),WHITE,.12)
        "upgrade":
            prop(r,"upgrade",Vector3(5.83,0,-2.02),-PI*.55,Vector3(1.33,1.14,1.0))
            r._text("LOAD TEST  /  FLUX BENCH",Vector3(6.45,1.62,-2.12),GOLD,.24,-PI*.5)
            for z: float in [-5.80,-2.60,.60,3.80,6.30]:
                box(b,4.92,4.11,z,2.35,.17,.28,STEEL)
                box(lit,4.92,4.00,z,2.11,.042,.115,GOLD)
            for y: float in [2.0,2.21,2.49]:
                ART.bar(b,Vector3(6.41,y,-6.93),Vector3(6.41,y,4.7),.091,Color("#975b47"))
                ART.bar(b,Vector3(6.41,y,4.7),Vector3(6.41,y-.26,4.96),.091,STEEL)
            for i in 8:
                box(b,6.40,2.30,-6.33+i*1.50,.155,.69,.105,BLACK)
            box(b,2.17,2.15,-7.51,3.21,1.33,.12,BLACK)
            r._text("DYNO 02   •   HOLD AT 65%",Vector3(2.16,2.51,-7.42),COOL,.22)
            for j in 12:
                var h := .12+sin(float(j)*.213)*.52
                box(lit,1.00+j*.204,1.60+h*.5,-7.42,.121,h,.025,accent.darkened(.16))
        "paint":
            prop(r,"paint",Vector3(5.45,0,-6.13),-.36,Vector3(.95,1.0,.87))
            prop(r,"molds",Vector3(4.91,0,1.74),-PI*.5,Vector3(1.54,1.39,.80))
            r._text("MIX ROOM  /  BATCH P-16",Vector3(4.79,1.54,-7.50),COOL,.22)
            r._text("TURN TO THE LIGHT",Vector3(6.40,1.99,1.70),WHITE,.27,-PI*.5)
            for i in 6:
                box(b,6.49,1.55,1.72+(i-2.5)*.78,.18,2.78,.68,Color("#38334e"))
                box(lit,6.38,1.55,1.72+(i-2.5)*.78,.049,2.30,.092,EXT_COLORS[i%5].lightened(.49))
            for i in 11:
                box(b,-1.78,3.55,-3.4+.40*i,4.04,.041,.12,STEEL)
            r._text("01  /  NEUTRAL WHITE",Vector3(-1.71,3.56,1.06),COOL,.18)
    B.build(r,b,"District shop art and finish")
    B.build(r,lit,"Fitted task lighting",true)

static func exterior(b: Array, l: Array, id: String, c: Color) -> void:
    # Building-local -X is streetward. Keep the door at z=±1.6 and the pad outside this envelope.
    match id:
        "craft":
            for z: float in [-8.1,-7.34,-6.58,5.5,6.26,7.02,7.78,8.54]:
                B.add(b,Vector3(-5.32,3.22,z),Vector3(.19,3.19,.49),Color("#9eafb7"),Basis(Vector3.UP,-.48))
            box(b,-5.94,4.29,0.,2.23,.16,8.08,Color("#6d8997"))
            for i in 8:
                box(l,-6.36,4.19,-3.35+i*.96,.66,.038,.083,COOL)
            box(b,-5.21,1.37,-5.61,.50,2.56,1.12,BLACK)
            box(l,-5.48,1.82,-5.61,.040,.99,.86,c.darkened(.18))
        "upgrade":
            for z: float in [-7.32,-5.83,5.83,7.32]:
                box(b,-5.49,1.58,z,.41,2.98,1.21,BLACK)
                for i in 9:
                    box(b,-5.75,.39+i*.29,z,.19,.081,.97,STEEL.darkened(.16))
            for z: float in [-8.4,8.4]:
                ART.bar(b,Vector3(-5.10,2.85,z),Vector3(-5.1,5.15,z),.18,Color("#a46b4e"))
                box(l,-5.17,3.77,z,.12,.12,.27,GOLD)
        "paint":
            for i in 5:
                var z := 4.02+i*1.02
                var tint: Color=EXT_COLORS[i]
                B.add(b,Vector3(-5.48,2.46,z),Vector3(.16,3.07,.87),tint.darkened(.28),
                    Basis(Vector3.BACK,-.12)*Basis(Vector3.UP,.24))
                box(l,-5.68,3.89,z,.066,.086,.66,tint)
            box(b,-5.45,2.52,-5.98,.47,3.36,3.08,Color("#373345"))
            for i in 5:
                box(l,-5.72,2.29,-7.21+i*.61,.036,1.31,.13,EXT_COLORS[i])
        "decor":
            for z: float in [-6.55,6.55]:
                box(b,-5.59,4.17,z,2.25,.21,5.15,Color("#35594d"))
                for i in 11:
                    box(b,-6.06,4.13,z+(i-5)*.44,1.39,.20,.082,OAK)
                box(l,-5.74,4.00,z,.073,.038,4.65,GOLD)
                box(b,-5.45,.34,z,.99,.56,2.75,OAK.darkened(.29))
                for i in 8:
                    box(b,-5.45,.65+(i%3)*.082,z+(i-3.5)*.32,.59,.28,.29,
                        Color("#6b8c6d").lightened(.055*(i%3)))
