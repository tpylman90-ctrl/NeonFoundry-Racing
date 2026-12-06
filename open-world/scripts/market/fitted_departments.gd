extends RefCounted
const B := preload("res://scripts/world/city_batch.gd")
const DATA := preload("res://scripts/market/catalog.gd")
const LAYOUT := preload("res://scripts/market/bay_showroom.gd")
const MODS := preload("res://assets/interiors/fitted_market/Talon_Hover_Module_Display.glb")
const TABLET := preload("res://assets/interiors/fitted_market/Talon_Handover_Tablet.glb")
const TRIMS := preload("res://assets/interiors/fitted_market/Talon_Trim_Desk.glb")
const RACK := preload("res://assets/interiors/fitted_market/Forge_Spare_Drive_Rack.glb")
const PRESSURE := preload("res://assets/interiors/fitted_market/Forge_Pressure_Trolley.glb")
const TERM := preload("res://assets/interiors/fitted_market/Forge_Test_Terminal.glb")
const CANS := preload("res://assets/interiors/fitted_market/Prism_Tint_Can_Library.glb")
const COUPONS := preload("res://assets/interiors/fitted_market/Prism_Test_Coupon_Stand.glb")
const WEIGH := preload("res://assets/interiors/fitted_market/Prism_Batch_Weigh_Bench.glb")
const CASH := preload("res://assets/interiors/bay_retail/Counter_Paperwork.glb")
const GRAPHITE := Color("#273741")
const ANODIZED := Color("#78949f")
const COPPER := Color("#ba795d")
const WARM := Color("#ffe1b8")
const NEUTRAL := Color("#ecf5f2")

static func quote(id: String) -> String:
    return "%d CR"%int(DATA.ITEMS[id].price)

static func box(batch: Array, p: Vector3, size: Vector3, color: Color, spin: float = 0.) -> void:
    B.add(batch,p,size,color,Basis(Vector3.UP,spin))

static func board(r: Node3D, b: Array, p: Vector3, title: String, sub: String, width: float, color: Color, yaw: float = 0.) -> void:
    var front := Vector3.BACK.rotated(Vector3.UP,yaw)
    box(b,p,Vector3(width,.46,.071),GRAPHITE,yaw)
    box(b,p+Vector3.DOWN*.187+front*.044,Vector3(width-.12,.023,.015),color,yaw)
    r._text(title,p+Vector3.UP*.081+front*.047,color,.191,yaw)
    r._text(sub,p+Vector3.DOWN*.091+front*.047,WARM,.116,yaw)

static func display(r: Node3D, id: String, desk: Vector3, accent: Color) -> void:
    if id=="decor":
        return
    var b: Array=[]
    var e: Array=[]
    LAYOUT.prop(r,CASH,desk+Vector3(-.52,1.112,.033),Vector3.ZERO,-.13)
    match id:
        "craft":
            LAYOUT.prop(r,MODS,Vector3(-5.62,0,1.52),Vector3(2.60,1.17,.96),PI*.5)
            LAYOUT.prop(r,TRIMS,Vector3(5.94,0,-.41),Vector3(1.74,.96,.92),-PI*.5)
            LAYOUT.prop(r,TABLET,Vector3(.66,0,2.36),Vector3(.76,1.38,.64),-.18)
            board(r,b,Vector3(-6.31,1.84,1.53),"HOVER MODULES","CUTAWAY / TRIM / BUILT TO ORDER",2.9,accent,PI*.5)
            board(r,b,Vector3(6.29,1.77,-.40),"TRIM CONSULTATION","IVORY / COPPER / PETROL",2.48,accent,-PI*.5)
            board(r,b,Vector3(-2.81,2.36,-7.45),"TALON COLLECTION","RACERS • UTILITY • EXOTIC",3.15,accent)
            board(r,b,Vector3(1.08,2.36,-7.45),"E-CLASS TO EXOTIC","CHOOSE SHOW ON PAD AT SALES",3.15,WARM)
            # Showroom wall panel behind discrete service points.
            for j in 5:
                box(b,Vector3(6.48,1.68,-2.05+j*.68),Vector3(.12,2.70,.49),ANODIZED.darkened(.13*(j%2)))
            for z: float in [-2.06,1.18]:
                box(e,Vector3(6.38,2.6,z),Vector3(.047,.045,.74),NEUTRAL)
            for x: float in [-3.82,-.37]:
                box(b,Vector3(x,.027,-.81),Vector3(.052,.018,4.11),ANODIZED)
        "upgrade":
            LAYOUT.prop(r,RACK,Vector3(-6.02,0,2.20),Vector3(2.82,2.50,.85),PI*.5)
            LAYOUT.prop(r,PRESSURE,Vector3(5.71,0,5.07),Vector3(1.23,1.32,.89),-.30)
            LAYOUT.prop(r,TERM,Vector3(1.73,0,3.37),Vector3(1.33,1.42,.93),.11)
            board(r,b,Vector3(-6.32,2.86,2.17),"FIELD SPARES","MOTOR CORES / STABILIZER HOUSINGS",3.20,accent,PI*.5)
            board(r,b,Vector3(6.31,1.86,5.03),"SUPPORT TROLLEY","SERVICE STOCK / CLOSED SYSTEM",2.39,WARM,-PI*.5)
            board(r,b,Vector3(-3.91,2.30,-7.48),"UPGRADE MENU","FLUX "+quote("drive")+"  /  VECTOR "+quote("stability"),3.51,accent)
            for i in 7:
                box(b,Vector3(2.42,4.13,-4.80+i*1.16),Vector3(3.7,.076,.151),ANODIZED)
                box(e,Vector3(2.42,4.068,-4.80+i*1.16),Vector3(1.82,.032,.080),WARM)
            for j in 4:
                box(b,Vector3(-6.41,.34,4.61+j*.52),Vector3(.106,.46,.14),COPPER)
        "paint":
            LAYOUT.prop(r,CANS,Vector3(-6.11,0,-.33),Vector3(2.58,2.32,.69),PI*.5)
            LAYOUT.prop(r,COUPONS,Vector3(5.45,0,4.57),Vector3(2.03,1.38,.90),-PI*.5)
            LAYOUT.prop(r,WEIGH,Vector3(5.88,0,-4.82),Vector3(1.54,1.31,.95),-PI*.5)
            board(r,b,Vector3(-6.32,2.72,-.36),"MIXING STOCK","BASE / PIGMENT / CLEAR COAT",2.84,accent,PI*.5)
            board(r,b,Vector3(6.33,2.13,4.61),"CURVED FINISH SAMPLES","PETROL "+quote("petrol")+"  /  IVORY "+quote("ivory")+"  /  ORCHID "+quote("orchid"),3.35,accent,-PI*.5)
            board(r,b,Vector3(6.32,2.12,-4.80),"BATCH WEIGH STATION","MIX • MATCH • RECORD",2.72,NEUTRAL,-PI*.5)
            # Filter housing above the checking cell, so the light array has a purpose.
            box(b,Vector3(-1.72,3.36,-4.53),Vector3(4.08,.45,.43),ANODIZED)
            for i in 15:
                box(b,Vector3(-3.51+i*.252,3.35,-4.301),Vector3(.136,.23,.046),GRAPHITE)
            for x: float in [-3.61,.16]:
                box(e,Vector3(x,3.61,-4.286),Vector3(.09,.041,.033),NEUTRAL)
    B.build(r,b,"Department signs and fittings")
    B.build(r,e,"Department trim and task bars",true)
