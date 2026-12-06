extends RefCounted
## Merchandise is laid out by department. Keep the main aisle and order counter clear.
const B := preload("res://scripts/world/city_batch.gd")
const DATA := preload("res://scripts/market/catalog.gd")
const DECOR := preload("res://scripts/market/garage_decor.gd")
const STOCK := preload("res://assets/interiors/bay_retail/Stocked_Hardware_Run.glb")
const WORKS := preload("res://assets/interiors/bay_retail/Fitted_Workbench.glb")
const ISLAND := preload("res://assets/interiors/bay_retail/Finish_Sample_Island.glb")
const CASH := preload("res://assets/interiors/bay_retail/Counter_Paperwork.glb")
const CUP := preload("res://assets/interiors/bay_retail/Beam_Cup_Trophy.glb")
const LAMP := preload("res://assets/interiors/signature/Bay_Opal_Task_Lamp.glb")
const DRAWERS := preload("res://assets/interiors/signature/Bay_Material_Drawers.glb")
const GRAPHITE := Color("#26342e")
const JUNIPER := Color("#39584b")
const PAPER := Color("#f8e7c8")
const GOLD := Color("#f1c786")
const WALNUT := Color("#ac7e56")
const LIGHT := Color("#ffd4a0")
const MAT := Color("#5b665b")

static func prop(r: Node3D, prefab: PackedScene, p: Vector3, dim: Vector3, a: float = 0.) -> void:
    var n := prefab.instantiate() as Node3D
    n.position=p
    n.rotation.y=a
    r.features.add_child(n)
    if dim!=Vector3.ZERO:
        B.solid(r.body,p+Vector3.UP*dim.y*.5,dim,Basis(Vector3.UP,a))

static func slab(batch: Array,p: Vector3,s: Vector3,c: Color,yaw: float = 0.) -> void:
    B.add(batch,p,s,c,Basis(Vector3.UP,yaw))

static func placard(r: Node3D,b: Array,p: Vector3,body_text: String,detail: String,w: float,yaw: float = 0.) -> void:
    var outward := Vector3.BACK.rotated(Vector3.UP,yaw)
    slab(b,p,Vector3(w,.45,.055),GRAPHITE,yaw)
    slab(b,p+Vector3.DOWN*.20+outward*.031,Vector3(w-.08,.016,.013),GOLD,yaw)
    r._text(body_text,p+Vector3.UP*.075+outward*.036,PAPER,.18,yaw)
    r._text(detail,p+Vector3.DOWN*.095+outward*.036,GOLD,.129,yaw)

static func price(id: String) -> String:
    return "%d CR   /   ORDER AT COUNTER"%int(DATA.ITEMS[id].price)

static func set_dressing(r: Node3D,desk: Vector3) -> void:
    var d: Array=[]
    var lamps: Array=[]
    var floor_stock := DECOR.new()
    floor_stock.name="Fitted merchandise samples"
    r.features.add_child(floor_stock)

    # Entrance: shallow runner, low material island, hardware stocked against the left wall.
    slab(d,Vector3(-.85,.014,4.99),Vector3(2.28,.015,3.75),MAT)
    for z: float in [3.18,6.81]:
        slab(d,Vector3(-.85,.025,z),Vector3(2.12,.010,.036),WALNUT)
    prop(r,ISLAND,Vector3(1.66,0,1.48),Vector3(2.28,1.16,1.28),-.12)
    prop(r,STOCK,Vector3(-6.11,0,2.50),Vector3(2.80,2.46,.72),PI*.5)
    prop(r,STOCK,Vector3(-6.11,0,-.54),Vector3(2.80,2.46,.72),PI*.5)
    placard(r,d,Vector3(-6.34,2.84,2.5),"01    WORKSHOP GOODS","HARDWARE & FINISH SAMPLES",2.92,PI*.5)
    placard(r,d,Vector3(-6.34,2.84,-.56),"02    MATERIAL LIBRARY","HAND FINISHES / FIELD CATALOGUES",2.92,PI*.5)
    slab(d,Vector3(1.64,.505,2.012),Vector3(1.50,.105,.034),GRAPHITE,-.12)
    r._text("BAY & BEAM / FINISH SAMPLES",Vector3(1.64,.505,2.060),GOLD,.103,-.12)
    for i in range(5):
        var off := Vector3(.0,0,(i-2)*.478)
        var at := Vector3(-5.71,1.228,2.5)+off
        slab(d,at,Vector3(.118,.072,.018),PAPER,PI*.5)
    r._frame("plant",Vector3(-5.35,0,5.83))

    # Installed garage vignette: exact working garage add-ons, not dummy approximations.
    prop(r,WORKS,Vector3(5.97,0,-.95),Vector3(2.68,1.74,.88),-PI*.5)
    floor_stock.display_sample("toolwall",Vector3(6.26,1.92,-.96))
    placard(r,d,Vector3(6.36,2.85,-.96),"COPPER TOOL WALL",price("toolwall"),2.67,-PI*.5)
    floor_stock.display_sample("banner",Vector3(6.31,2.09,2.27))
    placard(r,d,Vector3(6.32,2.97,2.27),"NEON FOUNDRY SIGN",price("banner"),2.65,-PI*.5)
    slab(d,Vector3(4.66,.024,-4.80),Vector3(3.23,.028,3.28),GRAPHITE)
    for x: float in [3.10,6.22]:
        slab(d,Vector3(x,.048,-4.80),Vector3(.033,.014,3.12),WALNUT)
    floor_stock.display_sample("pad",Vector3(4.67,.048,-4.78))
    placard(r,d,Vector3(4.61,2.51,-7.41),"ION PARKING LIGHTS",price("pad"),2.63)
    # Numbered tags on the illuminated demo platform; inset so nobody trips.
    for j in range(4):
        slab(d,Vector3(4.67+(j-1.5)*.28,.053,-3.28),Vector3(.070,.011,.109),PAPER)

    # Furnished listening nook and the actual purchasable display plinth next to the cup.
    slab(d,Vector3(4.54,.029,4.15),Vector3(3.53,.036,2.60),Color("#847463"))
    for j in range(8):
        slab(d,Vector3(3.03+.42*j,.053,5.407),Vector3(.27,.012,.038),WALNUT)
    prop(r,LAMP,Vector3(5.91,0,4.66),Vector3(.73,1.70,.69),-.35)
    prop(r,DRAWERS,Vector3(3.00,0,4.52),Vector3(1.15,.99,.79),-.16)
    prop(r,CUP,Vector3(.51,0,-5.88),Vector3(1.02,1.52,1.02))
    floor_stock.display_sample("plinth",Vector3(2.04,0,-6.15))
    B.solid(r.body,Vector3(2.04,.50,-6.15),Vector3(.80,1.,.66))
    placard(r,d,Vector3(1.38,2.08,-7.42),"WORKSHOP DISPLAY PLINTH",price("plinth"),3.12)
    placard(r,d,Vector3(6.30,2.70,4.84),"AFTER HOURS","A LOUNGE SETUP FOR YOUR GARAGE",2.94,-PI*.5)

    # Checkout: receipt printer and catalogues on top, stock cart and packing behind.
    prop(r,CASH,desk+Vector3(-.48,1.112,.06),Vector3.ZERO,-.08)
    placard(r,d,Vector3(-4.04,2.39,-7.42),"ORDERS & COLLECTION","CANAL ROAD    /    UNIT 04",3.95)
    for j in 4:
        slab(d,Vector3(-4.86+j*.54,1.24,-7.45),Vector3(.44,.62,.027),[JUNIPER,WALNUT,PAPER,MAT][j])
        slab(d,Vector3(-4.86+j*.54,1.35,-7.421),Vector3(.31,.035,.013),GRAPHITE)
    slab(d,Vector3(0,2.61,5.78),Vector3(3.72,.43,.14),JUNIPER)
    r._text("BAY & BEAM   /   GARAGE GOODS",Vector3(0,2.64,5.86),PAPER,.217)
    for x: float in [-1.38,1.38]:
        slab(d,Vector3(x,3.37,5.78),Vector3(.037,1.13,.042),GRAPHITE)
    # Two warm ceiling rafts and under-shelf lights frame the departments.
    for p: Vector3 in [Vector3(-5.08,3.79,1.20),Vector3(4.81,3.82,2.55)]:
        slab(d,p,Vector3(2.10,.205,4.56),JUNIPER)
        for i in 10:
            slab(d,p+Vector3((i-4.5)*.202,-.124,0),Vector3(.085,.143,4.48),WALNUT)
        for i in 3:
            slab(lamps,p+Vector3(0,-.218,(i-1)*1.39),Vector3(1.35,.038,.092),LIGHT)
    for z: float in [-.54,2.50]:
        for y: float in [.634,1.174,1.738]:
            slab(lamps,Vector3(-5.765,y,z),Vector3(.035,.024,2.46),LIGHT)
    B.build(r,d,"Bay and Beam display fittings")
    B.build(r,lamps,"Bay and Beam shelf and ceiling lights",true)
