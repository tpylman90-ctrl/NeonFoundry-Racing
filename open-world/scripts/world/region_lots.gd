extends RefCounted
const B := preload("res://scripts/world/city_batch.gd")
const ART := preload("res://scripts/world/city_art.gd")
const P := preload("res://scripts/world/region_plan.gd")
const DARK := Color("#263340")
const STEEL := Color("#687583")
const STONE := Color("#a8a69b")
const CYAN := Color("#86e6ec")
const GOLD := Color("#ffcf8f")
const FOLIAGE := Color("#587456")
const HOUSES := [Color("#be927a"),Color("#c4bca7"),Color("#acb8a4"),Color("#a5abbc"),Color("#896c66"),Color("#ccb593")]
const RETAIL := ["SUNBIRD DINER","VOLT GROCER","MOTOR SUPPLY","CEDAR PHARMACY","LANTERN ARCADE","JUNIPER COFFEE","BLUE LINE MARKET","CROWN HOTEL","PETROL SOCIAL","LATE SHIFT","GROOVE RECORDS","FARADAY CAFE"]
const FACTORIES := ["VANTAGE GLASS","CASTLINE FOUNDRY","DELTA TURBINE","ION RECYCLING","TWINSTACK ENERGY","BRASSLINE MILL","NORTHORE CERAMICS","FREIGHT EXCHANGE"]

static func layout() -> Array[Dictionary]:
    var all: Array[Dictionary] = []
    for z in [264.,318.,395.,465.,507.,635.,666.]:
        for side in [-1.,1.]:
            for i in 3:
                var x: float = (-715.-i*26.) if side<0 else (-656.+i*27.)
                if x>-574. or (x>-622. and z<348.):
                    continue
                var id := all.size()
                all.append(lot("house",Vector2(x,z),18.+id%4,17.+id%3,0. if int(z)%2==0 else PI,id))
    all.append(lot("school",Vector2(-820,414),54.,38.,0.,0))
    all.append(lot("school",Vector2(-240,1335),54.,40.,PI,1))
    for i in RETAIL.size():
        var p := Vector2(-864.+(i%5)*34.,567.+floorf(i/5.)*28.)
        if i>=8:
            p=Vector2(-283.+(i-8)*34.,1235.)
        all.append(lot("store",p,27.,19.,PI,i))
    for i in FACTORIES.size():
        var p := Vector2(-1040.+(i%4)*89.,785.+floorf(i/4.)*105.)
        all.append(lot("factory",p,52.+(i%3)*9.,48.+(i%2)*10.,PI,i))
    for i in range(18):
        var x: float=[-308.,-172.,-53.,142.,227.,345.][i%6]
        var z: float=[1333.,1463.,1557.][i/6]
        all.append(lot("tower",Vector2(x,z),32.+(i%5)*3.,28.+i%4*4.,0.,i))
    all.append(lot("circuit",Vector2(-1527,422),126.,43.,0.,0))
    all.append(lot("overlook",Vector2(-719,1525),26.,17.,PI,0))
    return all

static func lot(kind: String,p: Vector2,w: float,d: float,yaw: float,id: int) -> Dictionary:
    return {"kind":kind,"p":p,"w":w,"d":d,"yaw":yaw,"id":id}

static func at(a: Array,o: Vector3, x: float,y: float,z: float, w: float,h: float,d: float,c: Color, basis := Basis.IDENTITY) -> void:
    B.add(a,o+Vector3(x,y,z),Vector3(w,h,d),c,basis)

static func label(parent: Node3D,t: String,p: Vector3,yaw: float,meters: float,color := GOLD) -> void:
    var n := Label3D.new()
    n.text=t
    n.font_size=64
    n.pixel_size=meters/64.
    n.outline_size=5
    n.modulate=color
    n.position=p
    n.rotation.y=yaw
    parent.add_child(n)

static func tree(parts: Array,p: Vector3,s: float) -> void:
    at(parts,p,0,s*.41,0,s*.12,s*.83,s*.12,Color("#625341"))
    at(parts,p,0,s*.93,0,s*.61,s*.61,s*.58,FOLIAGE,Basis(Vector3.UP,.55))
    at(parts,p,.22*s,s*.76,.04*s,s*.56,s*.47,s*.55,FOLIAGE.lightened(.12),Basis(Vector3.UP,.81))

static func build(host: Node3D,lots: Array) -> void:
    var masonry: Array=[]
    var hard: Array=[]
    var glass: Array=[]
    var trim: Array=[]
    var lit: Array=[]
    var signs := Node3D.new()
    host.add_child(signs)
    var body := StaticBody3D.new()
    host.add_child(body)
    for v in lots:
        var p: Vector2=v.p
        var position := Vector3(p.x,P.altitude(p)+.03,p.y)
        var w: float=v.w
        var d: float=v.d
        var id: int=v.id
        var front: float=cos(v.yaw)
        var h := 4.8
        var pad := STONE
        match v.kind:
            "house":
                h=4.8+float(id%3)*1.3
                pad=Color("#63745f")
            "school": h=8.7+float(id)*3.
            "store": h=6.4+float(id%3)
            "factory":
                h=10.+float(id%4)*2.3
                pad=Color("#727578")
            "tower": h=47.+float(posmod(id*41,91))
            "circuit": h=6.2
            "overlook": h=2.9
        var wall: Color=HOUSES[id%HOUSES.size()]
        if v.kind=="factory":
            wall=Color("#8d9290").lerp(Color("#a66c58"),float(id%4)*.23)
        if v.kind=="tower":
            wall=Color("#9fb0bc").lerp(Color("#756e87"),float(id%5)*.19)
        at(hard,position,0,-.04,0,w+5.,.24,d+6.,pad)
        var facade := front*(d*.5+.035)
        at(masonry,position,0,h*.5,0,w,h,d,wall)
        B.solid(body,position+Vector3.UP*h*.5,Vector3(w,h,d))
        match v.kind:
            "house":
                var color: Color=HOUSES[(id+3)%HOUSES.size()].darkened(.28)
                match id%4:
                    0,1:
                        for s: float in [-1.,1.]:
                            at(hard,position,s*w*.253,h+w*.10,0,w*.564,.39,d+1.28,color,Basis(Vector3.BACK,-s*.36))
                        at(hard,position,0,h+w*.197,0,.38,.31,d+1.33,color.lightened(.15))
                        at(masonry,position,-w*.30,h+.8,-d*.22,1.15,3.5,1.65,wall.darkened(.22))
                    2:
                        at(hard,position,0,h+.26,0,w+1.12,.54,d+1.0,color)
                        at(masonry,position,w*.23,h+1.05,-d*.2,w*.47,2.10,d*.57,wall.lightened(.16))
                    3:
                        at(hard,position,0,h+1.03,0,w+1.2,.4,d+1.0,color,Basis(Vector3.FORWARD,.12))
                        at(trim,position,-w*.26,h-1.15,facade,4.4,1.12,.14,GOLD.darkened(.35))
                at(hard,position,0,.26,facade+front*1.0,6.,.5,2.4,STONE)
                at(trim,position,0,3.0,facade+front*1.12,5.8,.21,2.48,wall.darkened(.4))
                at(trim,position,0,1.27,facade,1.42,2.48,.14,DARK)
                for x: float in [-.34,.31]:
                    at(glass,position,x*w,h*.49,facade,3.3,1.92,.12,Color("#76909e"))
                    at(hard,position,x*w,h*.34,facade,3.63,.18,.46,STONE)
                if id%2==0:
                    at(lit,position,1.27,2.48,facade+front*.20,.17,.31,.14,GOLD)
                tree(trim,position+Vector3(w*.47,0,front*(d*.50+1.7)),2.4+float(id%4)*.4)
                for s: float in [-1.,1.]:
                    at(trim,position,s*(w*.5+1.15),.57,0,.18,1.0,d*.93,Color("#a49d85"))
            "school":
                at(masonry,position,0,h+1.4,-front*d*.17,w*.48,2.8,d*.61,wall.lightened(.12))
                at(hard,position,0,3.22,facade+front*1.2,w*.67,.42,2.62,STEEL)
                for j in range(8):
                    var x := (float(j)-3.5)*w/8.8
                    at(glass,position,x,h*.67,facade,w/11.,h*.24,.12,Color("#7eaaa9"))
                    at(hard,position,x,h*.49,facade,w/9.8,.22,.45,STONE)
                at(glass,position,0,1.43,facade,w*.26,2.75,.18,Color("#6a8a98"))
                var yard := position+Vector3(w*.5+15.,0,0)
                at(hard,yard,0,.04,0,23.,.14,d,Color("#727f78"))
                for z: float in [-.47,0.,.47]:
                    at(trim,yard,0,.12,z*d,21.8,.014,.16,Color("#d3caaa"))
                for s: float in [-1.,1.]:
                    at(trim,yard,s*10.8,.13,0,.14,.015,d*.94,Color("#d3caaa"))
                    at(trim,position,s*w*.39,4.0,facade+front*.92,.15,7.9,.15,STEEL)
                label(signs,["CEDAR TECH ACADEMY","CROWN PREPARATORY"][id],position+Vector3(0,4.45,facade+front*.08),v.yaw,.82)
            "store":
                var brand := [GOLD,CYAN,Color("#e8a3c3"),Color("#acc47e")][id%4] as Color
                at(hard,position,0,h+.24,0,w+1.05,.48,d+.53,wall.darkened(.38))
                at(trim,position,0,3.7,facade+front*1.13,w*.94,.36,2.68,brand.darkened(.39))
                for j in range(5):
                    var x := (float(j)-2)*w*.18
                    at(glass,position,x,1.9,facade,w*.166,2.8,.13,Color("#617e8d"))
                    at(trim,position,x+w*.087,1.9,facade+front*.09,.12,2.8,.14,DARK)
                    at(lit,position,x,2.9,facade+front*.11,w*.13,.11,.08,brand.darkened(.33))
                at(trim,position,0,4.8,facade,w*.88,1.13,.24,DARK)
                label(signs,RETAIL[id],position+Vector3(0,4.8,facade+front*.15),v.yaw,.65,brand)
                at(trim,position,-w*.42,1.0,facade+front*2.3,.68,1.97,.63,Color("#6b896f"))
            "factory":
                for j in range(4):
                    var x := (float(j)-1.5)*w*.23
                    at(hard,position,x,h+1.2,0,w*.238,.40,d*.98,STEEL.darkened(.55),Basis(Vector3.BACK,.19))
                    at(trim,position,x,h*.42,facade,w*.17,h*.69,.23,DARK)
                    for k in 7:
                        at(hard,position,x,1.4+k*.64,facade+front*.14,w*.155,.08,.10,wall.darkened(.3))
                match id%4:
                    0:
                        for row in 3:
                            at(glass,position,0,h+2.35+row*.26,-d*.27+row*9.,w*.78,.34,1.87,Color("#90a8a5"))
                    1:
                        at(masonry,position,-w*.23,h+4.25,0,w*.51,8.50,d*.39,wall.darkened(.14))
                        at(hard,position,-w*.23,h+8.62,0,w*.53,.36,d*.40,DARK)
                    2:
                        for j in 3:
                            at(hard,position,(j-1)*w*.24,h+3.6,-d*.11,8.4,7.2,11.,wall.darkened(.28),Basis(Vector3.UP,PI*.25))
                            at(lit,position,(j-1)*w*.24,h+7.31,-d*.11,.23,.22,.23,GOLD)
                    3:
                        at(hard,position,0,4.5,facade+front*1.8,w*.89,.42,3.8,STEEL)
                        for j in range(8):
                            at(trim,position,(j-3.5)*w*.113,2.2,facade+front*3.45,.18,4.42,.19,STEEL)
                for j in (2+id%3):
                    var x := w*(float(j)*.15-.30)
                    var stack := 9.+float((id+j*2)%6)*2.7
                    at(hard,position,x,h+stack*.5,-front*d*.30,3.2,stack,3.2,Color("#584e4e"))
                    at(trim,position,x,h+stack-.47,-front*d*.30,3.55,.65,3.55,Color("#ad7a62"))
                    at(lit,position,x,h+stack+.24,-front*d*.30,.22,.36,.29,Color("#ec885d"))
                for j in 4:
                    at(trim,position,w*.53,1.,(j-1.5)*7.,2.45,1.93,6.1,HOUSES[(j+id)%6].darkened(.36))
                label(signs,FACTORIES[id],position+Vector3(0,h*.82,facade+front*.09),v.yaw,1.14)
            "tower":
                at(hard,position,0,3.5,0,w+4.,7.,d+3.,wall.darkened(.45))
                at(hard,position,0,h+.53,0,w+1.8,1.06,d+1.8,DARK)
                var crown := 6.+float((id*7)%10)
                match id%4:
                    0: at(masonry,position,w*.12,h+crown*.5,0,w*.61,crown,d*.66,wall.darkened(.20))
                    1:
                        for tier in 3:
                            at(hard,position,0,h+(tier+.5)*crown/3.,0,w*(.93-tier*.19),crown/3.,d*(.91-tier*.19),wall.darkened(.09*tier))
                    2:
                        for side: float in [-1.,1.]:
                            at(glass,position,w*.27*side,h+crown*.58,0,w*.28,crown*1.17,d*.83,Color("#89a0bc"))
                    3:
                        at(masonry,position,0,h+crown*.38,0,w*.71,crown*.76,d*.82,wall.darkened(.10),Basis(Vector3.UP,.28))
                if id%3==0:
                    at(hard,position,0,h+crown+5.,0,.60,10.,.62,STEEL)
                    at(lit,position,0,h+crown+10.,0,1.08,.59,1.10,GOLD)
                for side: float in [-1.,1.]:
                    for col in 6:
                        var x := (float(col)-2.5)*w*.148
                        at(glass,position,x,7.+(h-9.)*.5,side*(d*.5+.08),w*.125,h-9.,.20,Color("#7c97ac"))
                        at(glass,position,side*(w*.5+.08),7.+(h-9.)*.5,x*d/w,.20,h-9.,d*.125,Color("#7f96a8"))
                    for row in range(2,int(h/3.9)):
                        at(hard,position,0,row*3.9,side*(d*.5+.27),w,.19,.43,wall.darkened(.35))
                        at(hard,position,side*(w*.5+.27),row*3.9,0,.43,.19,d,wall.darkened(.35))
                        if (row+id)%4==0:
                            at(lit,position,((row+id)%5-2)*w*.148,row*3.9+.65,side*(d*.5+.20),w*.099,.28,.11,[GOLD,CYAN][id%2])
                if id%3==0:
                    label(signs,["CROWN EXCHANGE","HELIX CENTER","LUMEN HOTEL"][id%9/3],position+Vector3(0,4.2,facade+2.3),0.,.88,CYAN)
            "circuit":
                for j in 9:
                    var x := (j-4)*w*.103
                    at(trim,position,x,2.03,facade,w*.091,4.04,.22,DARK)
                    at(lit,position,x,4.53,facade,w*.085,.14,.16,Color("#f68d5f"))
                    for rail in 7:
                        at(hard,position,x,.6+rail*.51,facade+.14,w*.088,.09,.11,STEEL)
                at(hard,position,0,h+.37,0,w+2.1,.60,d+.8,DARK)
                for row in 6:
                    at(trim,position,0,1.2+row*.78,-d*.5-5.-row*1.7,w*.72,1.4,2.12,STEEL.lightened(row*.07))
                label(signs,"REDLINE PARK  /  PIT AND PADDOCK",position+Vector3(0,5.26,facade+.2),0.,1.43)
            "overlook":
                at(hard,position,0,h+.45,0,w+2.,.4,d+2.,STEEL)
                at(glass,position,0,1.8,facade,w*.88,1.9,.12,Color("#88aecc"))
                label(signs,"JUNIPER LOOKOUT",position+Vector3(0,h+.25,facade+.37),PI,.72)
    B.build(host,masonry,"Walls and architecture",false,"masonry")
    B.build(host,hard,"Roof, pavement and structural trim",false,"cast")
    B.build(host,trim,"Street furniture, doors and planting",false,"metal")
    B.build(host,glass,"Opaque architectural glazing",false,"architectural_glass")
    B.build(host,lit,"Baked-sign accents",true)
