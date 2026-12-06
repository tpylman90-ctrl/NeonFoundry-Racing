extends Node3D
const B := preload("res://scripts/world/city_batch.gd")
const H := preload("res://scripts/housing/home_catalog.gd")
const OFFSET := Vector3(0,-186,0)
const EXIT := Vector3(0,.91,5.72)
const SPAWN := Vector3(0,.91,4.48)
const FEED := Vector3(-3.7,.91,1.10)
const CASE := Vector3(3.7,.91,.65)
const TRIM := Vector3(-3.7,.91,-2.72)
const PAD := Vector3(2.8,0.,-3.23)
const DISPLAY := Vector3(.45,.91,-.92)
const INK := Color("#445158")
const WOOD := Color("#9f754e")
const PEARL := Color("#cfbea1")

var style_parts: Node3D
var trophy_parts: Node3D
var display_craft: Node3D
var home_id:=""
var desk_parts:Array=[]

func build(key:String,profile:RefCounted)->void:
    home_id=key
    name="HomeInterior_"+key
    position=OFFSET
    var country:=key=="prairie_house"
    var wall:=Color("#b5a68d") if country else Color("#98a5a2")
    var shell:Array=[]
    var furniture:Array=[]
    var textiles:Array=[]
    var slabs:=StaticBody3D.new()
    add_child(slabs)
    _solid(slabs,shell,Vector3(0,-.16,0),Vector3(11.1,.32,13.2),Color("#858683"))
    _solid(slabs,shell,Vector3(0,3.95,0),Vector3(11.1,.3,13.2),wall.lightened(.25))
    for x:float in [-5.55,5.55]:
        _solid(slabs,shell,Vector3(x,1.82,0),Vector3(.22,3.64,13.14),wall)
    for z:float in [-6.55,6.55]:
        _solid(slabs,shell,Vector3(0,1.82,z),Vector3(11.2,3.64,.23),wall.darkened(.10))
    B.add(shell,Vector3(0,1.18,6.405),Vector3(1.78,2.36,.16),INK)
    B.add(shell,Vector3(0,2.58,6.37),Vector3(2.29,.15,.13),WOOD)
    for s:float in [-1.,1.]:
        B.add(shell,Vector3(s*5.36,.16,0.),Vector3(.13,.31,12.69),INK)
    # Feed workstation and physical trophy display on opposite sides of a clear central walkway.
    _solid(slabs,furniture,Vector3(-4.49,.47,1.12),Vector3(1.08,.94,2.34),WOOD)
    B.add(furniture,Vector3(-4.49,.968,1.12),Vector3(1.16,.08,2.52),INK)
    B.add(furniture,Vector3(-4.84,1.37,1.08),Vector3(.13,.72,1.21),Color("#627977"))
    B.add(furniture,Vector3(-4.69,1.39,1.08),Vector3(.045,.52,1.03),Color("#88aba0"))
    for j in 4:
        B.add(furniture,Vector3(-4.661,1.21+j*.085,1.08),Vector3(.013,.031,.73),INK)
    _solid(slabs,furniture,Vector3(4.64,.52,.58),Vector3(.90,1.04,2.64),WOOD)
    B.add(furniture,Vector3(4.62,1.07,.58),Vector3(1.03,.065,2.72),INK)
    _solid(slabs,furniture,Vector3(-4.60,.57,-2.60),Vector3(1.0,1.14,2.20),WOOD)
    for s:float in [-1.,1.]:
        B.add(furniture,Vector3(-4.07,.67,-2.60+s*.51),Vector3(.044,.13,.24),INK)
    for i in 3:
        B.add(furniture,Vector3(-4.97,1.46,-3.32+i*.67),Vector3(.12,.53,.47),[Color("#849b92"),WOOD,PEARL][i])
    if country:
        _solid(slabs,furniture,Vector3(2.8,.09,-3.23),Vector3(3.02,.18,4.4),INK)
        B.add(textiles,Vector3(1.34,.19,-3.23),Vector3(.12,.023,4.42),Color("#c6a354"))
        B.add(textiles,Vector3(4.25,.19,-3.23),Vector3(.12,.023,4.42),Color("#c6a354"))
        for i in 4:
            B.add(furniture,Vector3(4.79,.66+i*.64,-3.42),Vector3(.84,.085,2.49),WOOD)
            B.add(furniture,Vector3(4.90,.75+i*.64,-3.42+(i-1.5)*.25),Vector3(.50,.27,.61),Color("#617470"))
    else:
        _solid(slabs,textiles,Vector3(3.75,.33,-3.18),Vector3(2.56,.66,1.18),Color("#8b6857"))
        B.add(textiles,Vector3(4.85,.79,-3.18),Vector3(.36,.55,1.18),Color("#8b6857"))
        for j in 3:
            B.add(textiles,Vector3(3.85,.68,-3.66+j*.47),Vector3(.72,.26,.43),PEARL.lightened(.08*j))
        _solid(slabs,furniture,Vector3(2.33,.28,-3.55),Vector3(.69,.56,1.57),WOOD)
        B.add(textiles,Vector3(2.53,.021,-3.43),Vector3(3.96,.044,3.61),Color("#736f66"))
    for j in 4:
        B.add(shell,Vector3(-3.5+j*2.3,2.45,-6.39),Vector3(1.64,1.20,.13),Color("#718b91"))
        B.add(shell,Vector3(-3.5+j*2.3,2.41,-6.31),Vector3(1.51,.12,.075),Color("#a6afb0"))
    for z in [-3.7,0.,3.7]:
        B.add(furniture,Vector3(0,3.77,z),Vector3(2.76,.13,.35),Color("#e8d7ad"))
    B.build(self,shell,"Walls, floors and opaque glass")
    B.build(self,furniture,"Built-in home furnishings")
    B.build(self,textiles,"Soft furnishing and workshop markings")
    room_label("RACE FEED",Vector3(-4.63,2.04,1.11),PI*.5)
    room_label("TROPHY SHELF",Vector3(4.86,1.89,.52),-PI*.5)
    room_label("FINISHES",Vector3(-4.54,2.18,-2.53),PI*.5)
    room_label("EXIT",Vector3(0,2.71,6.22),PI)
    if country: room_label("SECOND CRAFT BAY",Vector3(2.79,2.21,-6.32),0.)
    apply(profile)
func _solid(parent:Node3D,parts:Array,p:Vector3,s:Vector3,c:Color)->void:
    B.add(parts,p,s,c)
    B.solid(parent,p,s)
func room_label(t:String,p:Vector3,yaw:float)->void:
    var n:=Label3D.new()
    n.text=t
    n.position=p
    n.rotation.y=yaw
    n.pixel_size=.005
    n.font_size=44
    n.modulate=Color("#e9dabd")
    n.outline_size=1
    add_child(n)
func camera_environment()->Environment:
    var fog:=Environment.new()
    fog.background_mode=Environment.BG_COLOR
    fog.background_color=Color("#293239")
    fog.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    fog.ambient_light_color=Color("#eee4d0")
    fog.ambient_light_energy=1.02
    return fog
func apply(profile:RefCounted)->void:
    for n in [style_parts,trophy_parts]:
        if is_instance_valid(n): remove_child(n);n.queue_free()
    style_parts=Node3D.new()
    add_child(style_parts)
    trophy_parts=Node3D.new()
    add_child(trophy_parts)
    var opts:Dictionary=profile.homes.get(home_id,{})
    var panel:Array=[]
    var upgraded:bool=opts.get("upgrade",false)
    var color:=Color("#a27b56") if upgraded else Color("#898c83")
    for j in 10:
        B.add(panel,Vector3(-4.9+j*1.089,.006,0.),Vector3(1.072,.017,12.66),color.darkened((j%3)*.035))
    if upgraded:
        for j in 6: B.add(panel,Vector3(-4.65+j*1.84,1.23,-6.39),Vector3(1.79,2.39,.083),WOOD.lightened((j%3)*.046))
    B.build(style_parts,panel,"Saved home finish")
    var cup:String=opts.get("trophy","")
    if H.RACES.has(cup):
        var gold:=Color("#d8ae59")
        var base_point:=Vector3(4.46,1.10,.58)
        var body:Array=[]
        B.add(body,base_point+Vector3.UP*.048,Vector3(.44,.096,.53),INK)
        B.add(body,base_point+Vector3.UP*.17,Vector3(.18,.18,.18),gold)
        B.add(body,base_point+Vector3.UP*.352,Vector3(.37,.21,.38),gold)
        for s:float in [-1.,1.]: B.add(body,base_point+Vector3(0.,.36,s*.237),Vector3(.21,.075,.15),gold.lightened(.15))
        B.build(trophy_parts,body,"Earned street cup")
        var plate:=Label3D.new()
        plate.text=H.RACES[cup].trophy
        plate.position=base_point+Vector3(-.33,.21,0)
        plate.rotation.y=-PI*.5
        plate.font_size=34
        plate.pixel_size=.004
        trophy_parts.add_child(plate)
func target(p:Vector3)->String:
    var q:=p-position
    q.y=.91
    if q.distance_to(EXIT)<1.39: return "exit"
    if q.distance_to(FEED)<1.68: return "feed"
    if q.distance_to(CASE)<1.68: return "trophy"
    if q.distance_to(TRIM)<1.68: return "finish"
    if home_id=="prairie_house" and q.distance_to(DISPLAY)<1.62: return "display"
    return ""
