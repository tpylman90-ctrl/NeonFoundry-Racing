extends Node3D
const DATA := preload("res://scripts/market/catalog.gd")
const B := preload("res://scripts/world/city_batch.gd")
const PLAN := preload("res://scripts/world/city_layout.gd")
const FACADE := preload("res://assets/interiors/exterior/opaque_storefront.gdshader")
const FACADE_NAMES := {"craft":"TalonMotors","upgrade":"ForgeDynamics","paint":"PrismFinish","decor":"BayAndBeam"}
const FACADE_TRIM := {
    "craft":Color("#7295a7"),"upgrade":Color("#64787a"),
    "paint":Color("#897096"),"decor":Color("#846e55"),
}
const FACADE_GLASS := {
    "craft":Color("#38586d"),"upgrade":Color("#334b4d"),
    "paint":Color("#54435f"),"decor":Color("#43564a"),
}
const FACADE_TAGLINES := {
    "craft":"MODEL & TRIM", "upgrade":"PARTS & SERVICE",
    "paint":"COLOUR & CLEAR COAT", "decor":"GARAGE GOODS",
}
const SIDES := {"craft":1.,"upgrade":-1.,"paint":-1.,"decor":1.}
const DOOR_INSET := .17
const DOOR_HALF_WIDTH := .78
const DARK := Color("#253640")
const STEEL := Color("#657d89")
const STONE := Color("#8c8780")
const AMBER := Color("#ffd39a")
const CYAN := Color("#8ae6e6")

static func parking_bay(id: String) -> Vector2:
    var p: Vector2 = DATA.PLACES[id].position
    return p+Vector2(SIDES[id]*12.1,5.2)

static func road_approach(id: String) -> Vector2:
    var p: Vector2=DATA.PLACES[id].position
    return Vector2(p.x,parking_bay(id).y)

static func valid_approach(id: String) -> bool:
    var p:=road_approach(id)
    for e in PLAN.edges():
        if absf(e.a.x-p.x)<.10 and absf(e.b.x-p.x)<.10:
            if p.y>minf(e.a.y,e.b.y)+PLAN.JUNCTION and p.y<maxf(e.a.y,e.b.y)-PLAN.JUNCTION:
                return true
    return false

static func front_door(id: String) -> Vector2:
    var p: Vector2 = DATA.PLACES[id].position
    return p+Vector2(SIDES[id]*16.02,1.6)

static func crossed_door(id: String, previous: Vector3, current: Vector3) -> bool:
    var door := front_door(id)
    var side: float=SIDES[id]
    var plane := door.x-side*DOOR_INSET
    var a := (previous.x-plane)*side
    var b := (current.x-plane)*side
    if a>=0. or b<0. or previous.distance_squared_to(current)>1.0:
        return false
    var at := previous.lerp(current,-a/(b-a))
    return absf(at.z-door.y)<=DOOR_HALF_WIDTH and at.y>.42 and at.y<1.65

static func footprint(id: String) -> Rect2:
    var p: Vector2 = DATA.PLACES[id].position
    return Rect2(p+Vector2(SIDES[id]*22.-7.6,-12.0),Vector2(15.2,24.0))

static func outside_shops(p: Vector3, padding_x: float = 0., padding_z: float = 0.) -> bool:
    var area := Rect2(Vector2(p.x-padding_x,p.z-padding_z),Vector2(padding_x*2.+.1,padding_z*2.+.1))
    for id in SIDES:
        if footprint(id).intersects(area):
            return false
    return true

func _ready() -> void:
    for id in SIDES:
        _site(id)
    var location: Vector2 = DATA.PLACES.courier.position
    _road_marker(Vector3(-10.75,0,location.y),Color("#f6d694"),"ION COURIER","650 CR PER RUN")
    var marker := Node3D.new()
    marker.name="GatePreview"
    add_child(marker)
    var gate: Array = []
    for s in [-1.,1.]:
        B.add(gate,Vector3(s*8.9,1.10,0),Vector3(.12,2.2,.12),Color("#efc67a"))
        B.add(gate,Vector3(s*8.9,2.25,0),Vector3(.37,.18,.27),AMBER)
    for j in 13:
        B.add(gate,Vector3((j-6)*1.25,.06,0),Vector3(.59,.025,.58),Color("#fde297"))
    B.build(marker,gate,"Courier route gate",true)
    marker.hide()

func set_gate(p: Vector2, enabled: bool, y: float = 0.) -> void:
    var marker := get_node_or_null("GatePreview") as Node3D
    if marker:
        marker.visible=enabled
        if enabled:
            marker.position=Vector3(p.x,y,p.y)

func _site(id: String) -> void:
    var place: Dictionary = DATA.PLACES[id]
    var s: float = SIDES[id]
    var tint: Color = place.color
    var node := Node3D.new()
    node.name = FACADE_NAMES[id]
    node.position = Vector3(place.position.x+s*22.,0,place.position.y)
    node.rotation.y = 0.0 if s>0 else PI
    add_child(node)
    # Local -X is the shop front. The pull-off remains clear all the way to the road.
    var b: Array = []
    var lights: Array = []
    var collision := StaticBody3D.new()
    node.add_child(collision)
    B.add(b,Vector3(-.6,.04,0),Vector3(14.8,.19,23.6),STONE)
    B.add(b,Vector3(-7.3,.089,0),Vector3(.19,.094,23.3),tint)
    B.add(b,Vector3(6.6,2.78,0),Vector3(.65,5.52,20.55),DARK)
    B.solid(collision,Vector3(6.6,2.76,0),Vector3(.63,5.45,20.5))
    for z in [-10.,10.]:
        B.add(b,Vector3(.65,2.8,z),Vector3(12.55,5.60,.58),DARK)
        B.solid(collision,Vector3(.65,2.8,z),Vector3(12.55,5.45,.59))
        B.add(lights,Vector3(-5.65,2.85,z),Vector3(.14,4.66,.17),tint)
    _roof(id,b,lights,tint)
    _solid_facade(node,id,b,lights,tint)
    var finish: String={"craft":"cast","upgrade":"metal","paint":"cast","decor":"masonry"}[id]
    B.build(node,b,"Shop architecture",false,finish)
    B.build(node,lights,"Lit accents",true)
    _letters(node,str(place.name).to_upper(),Vector3(-6.81,5.37,0),tint,PI*-.5,1.0)
    _letters(node,str(place.hint),Vector3(-6.82,4.99,0),Color("#c2d4da"),PI*-.5,.43)
    _road_marker(Vector3(place.position.x+s*10.8,0,place.position.y-5.*s),tint,str(place.name).to_upper(),"PULL INTO GOLD BAY")
    _pull_off(id,tint)

func _solid_facade(parent: Node3D,id: String,b: Array,lights: Array,c: Color) -> void:
    var side: float=SIDES[id]
    var doorway_z: float=side*1.6
    var trim: Color=FACADE_TRIM[id]
    var panes: Array=[]
    var wall := StaticBody3D.new()
    wall.name="Opaque storefront collision"
    parent.add_child(wall)
    # Run the wall around the real entrance, never across its trigger or jamb.
    # Outside panels sit in a solid masonry/metal façade, not in a 3D display box.
    var spans := [Vector2(-10.02,doorway_z-1.12),Vector2(doorway_z+1.12,10.02)]
    for span: Vector2 in spans:
        var mid := (span.x+span.y)*.5
        var extent := span.y-span.x
        B.add(b,Vector3(-5.79,2.44,mid),Vector3(.34,4.61,extent),DARK.lerp(trim,.25))
        B.solid(wall,Vector3(-5.79,2.41,mid),Vector3(.34,4.70,extent))
        B.add(b,Vector3(-5.99,.50,mid),Vector3(.21,.64,extent),trim.darkened(.36))
        B.add(b,Vector3(-5.99,4.31,mid),Vector3(.22,.59,extent),trim.darkened(.33))
        B.add(lights,Vector3(-6.12,4.00,mid),Vector3(.032,.034,extent-.26),c.darkened(.36))
        var divisions := maxi(2,roundi(extent/(2.54 if id=="craft" else 1.94)))
        var stride := extent/float(divisions)
        var glazing_y := 2.60 if id=="upgrade" else 2.40
        var glazing_h := 2.66 if id=="upgrade" else 3.06
        for i in divisions:
            var p := span.x+(float(i)+.5)*stride
            var w := stride-.18
            B.add(panes,Vector3(-6.02,glazing_y,p),Vector3(.15,glazing_h,w),Color.WHITE)
            var mullion := p-stride*.5
            B.add(b,Vector3(-6.115,2.39,mullion),Vector3(.16,3.22,.105),trim)
            if id=="upgrade":
                # Solid rolled skirts under the narrow industrial glass strip.
                for j in range(5):
                    B.add(b,Vector3(-6.10,.82+float(j)*.09,p),Vector3(.085,.044,w),trim.darkened(.26))
            elif id=="paint":
                B.add(b,Vector3(-6.111,3.38,p),Vector3(.075,.105,w-.17),trim.lightened(.18))
                var stripe: Color=[Color("#b697bc"),Color("#b084ae"),Color("#a1bacc")][i%3]
                B.add(lights,Vector3(-6.153,3.38,p),Vector3(.03,.026,w-.36),stripe.darkened(.30))
            elif id=="decor":
                B.add(b,Vector3(-6.14,1.02,p),Vector3(.20,.30,w),trim.lightened(.17))
                B.add(b,Vector3(-6.14,3.53,p),Vector3(.18,.07,w),trim.lightened(.10))
            else:
                B.add(b,Vector3(-6.121,1.02,p),Vector3(.13,.10,w),trim.lightened(.27))
        B.add(b,Vector3(-6.115,2.39,span.y),Vector3(.16,3.22,.105),trim)
    # Recessed backstop prevents sight through the doorway. It is behind
    # the crossing plane (which loads the real room), not across the path to it.
    B.add(b,Vector3(-5.10,1.43,doorway_z),Vector3(.18,2.70,2.49),DARK.darkened(.25))
    B.add(b,Vector3(-5.65,3.56,doorway_z),Vector3(1.15,.17,2.50),trim)
    B.add(b,Vector3(-5.82,4.08,doorway_z),Vector3(.45,.77,2.55),trim.darkened(.30))
    B.add(lights,Vector3(-6.11,3.44,doorway_z),Vector3(.18,.045,2.26),c)
    var badge_z: float=side*-4.77
    B.add(b,Vector3(-6.19,1.17,badge_z),Vector3(.17,.46,2.62),DARK)
    _letters(parent,FACADE_TAGLINES[id],Vector3(-6.292,1.17,badge_z),c,-PI*.5,.395)
    var surface := B.build(parent,panes,"Opaque storefront panels")
    var glass := ShaderMaterial.new()
    glass.shader=FACADE
    glass.set_shader_parameter("glass_base",FACADE_GLASS[id])
    glass.set_shader_parameter("trim_tint",c)
    glass.set_shader_parameter("finish_id",float(["craft","upgrade","paint","decor"].find(id)))
    surface.material_override=glass
    surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _pull_off(id: String, accent: Color) -> void:
    var pad := parking_bay(id)
    var entrance := front_door(id)
    var sign: float=SIDES[id]
    var b: Array=[]
    var lamps: Array=[]
    # Paint and doorstep lie above the carriageway, without a hidden curb collider.
    B.add(b,Vector3(pad.x,-.015,pad.y),Vector3(3.05,.060,6.5),Color("#4d5961"))
    for s in [-1.,1.]:
        B.add(lamps,Vector3(pad.x+float(s)*1.37,.041,pad.y),Vector3(.103,.017,6.1),Color("#f7cb8c"))
        B.add(lamps,Vector3(pad.x,.042,pad.y+float(s)*3.05),Vector3(2.78,.017,.105),Color("#f7cb8c"))
    for j in 5:
        B.add(lamps,Vector3(pad.x+sign*(1.79+j*.38),.045,pad.y-1.02-j*.47),Vector3(.29,.019,.18),accent)
    for off in [-.93,.93]:
        B.add(b,Vector3(entrance.x,1.21,entrance.y+float(off)),Vector3(.15,2.42,.17),Color("#1c2e39"))
        B.add(lamps,Vector3(entrance.x-sign*.091,1.37,entrance.y+float(off)),Vector3(.084,1.74,.105),accent)
    B.add(b,Vector3(entrance.x,2.46,entrance.y),Vector3(.27,.25,2.05),Color("#2b3d4b"))
    B.add(lamps,Vector3(entrance.x-sign*.16,2.48,entrance.y),Vector3(.059,.089,1.76),Color("#fbe2af"))
    B.add(b,Vector3(entrance.x-.27*sign,.032,entrance.y),Vector3(.88,.062,1.85),Color("#647684"))
    var trigger_x := entrance.x-sign*DOOR_INSET
    B.add(lamps,Vector3(trigger_x,.073,entrance.y),Vector3(.075,.017,1.62),accent)
    for off: float in [-.54,0.,.54]:
        for diag: float in [-1.,1.]:
            var point:=Vector3(trigger_x-sign*.28,.072,entrance.y+off+diag*.092)
            B.add(lamps,point,Vector3(.26,.015,.037),accent,Basis(Vector3.UP,sign*diag*.66))
    for off: float in [-1.10,1.10]:
        B.add(b,Vector3(entrance.x+.19*sign,1.37,entrance.y+off),Vector3(.38,2.73,.29),DARK)
    B.build(self,b,"Parking pad and entry",false,"cast")
    B.build(self,lamps,"Bay and door markers",true)
    _letters(self,"WALK IN",Vector3(entrance.x-sign*.19,2.85,entrance.y),accent,-sign*PI*.5,.64)

func _roof(id: String,b: Array,l: Array,c: Color) -> void:
    var edge: Color=FACADE_TRIM[id]
    match id:
        "craft":
            B.add(b,Vector3(0,5.98,0),Vector3(13.4,.59,21.6),Color("#607986"),Basis(Vector3.BACK,.104))
            B.add(b,Vector3(-6.45,5.24,0),Vector3(.37,1.12,20.0),DARK)
            B.add(l,Vector3(-6.68,5.93,0),Vector3(.21,.096,20.4),c)
            B.add(b,Vector3(-6.18,4.64,0),Vector3(1.62,.16,19.82),edge)
        "upgrade":
            B.add(b,Vector3(0,5.87,0),Vector3(14.25,.64,21.45),STEEL)
            B.add(b,Vector3(-6.47,5.32,0),Vector3(.54,1.07,20.9),DARK)
            B.add(l,Vector3(-6.78,5.84,0),Vector3(.10,.11,20.0),c)
            for z in [-8.30,8.30]:
                B.add(b,Vector3(-6.22,3.11,z),Vector3(.21,2.75,.21),Color("#9c6350"))
        "paint":
            B.add(b,Vector3(.5,5.99,0),Vector3(13.7,.75,21.8),Color("#534b67"))
            B.add(b,Vector3(-6.42,5.35,0),Vector3(.60,1.14,21.0),DARK)
            B.add(l,Vector3(-6.76,5.86,0),Vector3(.13,.14,20.25),c)
            for i in range(5):
                var swatch: Color=[Color("#9b8cbb"),Color("#a6c3c6"),Color("#c392ac"),Color("#916a8a"),Color("#bd98bd")][i]
                B.add(b,Vector3(-6.37,4.48,5.8+i*.57),Vector3(.13,.52,.50),swatch.darkened(.13))
        "decor":
            B.add(b,Vector3(.05,5.71,0),Vector3(13.8,.62,21.4),Color("#789285"))
            B.add(b,Vector3(-6.38,5.34,0),Vector3(.55,1.05,21.05),DARK)
            B.add(l,Vector3(-6.72,5.84,0),Vector3(.13,.115,20.22),c)
            for z: float in [-6.55,6.55]:
                B.add(b,Vector3(-6.24,4.46,z),Vector3(1.75,.20,5.20),Color("#35594d"))
                for i in range(11):
                    B.add(b,Vector3(-6.53,4.34,z+float(i-5)*.44),Vector3(1.11,.16,.11),edge)
                B.add(b,Vector3(-6.49,.40,z),Vector3(.74,.71,2.78),edge.darkened(.22))
                for i in range(7):
                    var green:=Color("#648069").lightened(float(i%3)*.09)
                    B.add(b,Vector3(-6.48,.85+float(i%3)*.065,z+float(i-3)*.31),Vector3(.38,.29,.27),green)

func _road_marker(at: Vector3,tint: Color,title: String,subtitle: String) -> void:
    var sign := Node3D.new()
    sign.position=at
    add_child(sign)
    var b: Array=[]
    B.add(b,Vector3(0,1.45,0),Vector3(.27,2.90,.26),DARK)
    B.add(b,Vector3(0,3.08,0),Vector3(5.55,1.06,.23),Color("#172331"))
    B.build(sign,b,"Wayfinding pole")
    for d in [-1.,1.]:
        var yaw := 0. if d>0 else PI
        _letters(sign,title,Vector3(0,3.27,d*.13),tint,yaw,.71)
        _letters(sign,subtitle,Vector3(0,2.94,d*.131),Color("#cad8dd"),yaw,.40)

static func _letters(parent: Node3D,value: String,at: Vector3,tint: Color,yaw: float,scale_factor: float) -> void:
    var l := Label3D.new()
    l.text=value
    l.font_size=76
    l.pixel_size=.0079*scale_factor
    l.modulate=tint
    l.outline_size=1
    l.position=at
    l.rotation.y=yaw
    l.visibility_range_end=142.
    parent.add_child(l)
