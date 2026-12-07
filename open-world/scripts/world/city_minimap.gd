extends Control

const HOME := preload("res://scripts/housing/home_catalog.gd")
const SHOPS := preload("res://scripts/market/street_shops.gd")
const CATALOG := preload("res://scripts/market/catalog.gd")
const GEO := preload("res://scripts/world/biome_plan.gd")
const METRO := preload("res://scripts/world/metro_plan.gd")
const REGION := preload("res://scripts/world/region_plan.gd")
const PLAN := preload("res://scripts/world/city_layout.gd")
const W := 224.0
const H := 180.0
const PAD := 18.0
const TOWN_PINS := {"WH":Vector2(-10,3),"WE":Vector2(-12,-5),"PF":Vector2(9,1),
    "CW":Vector2(-12,-5),"RS":Vector2(9,-8),"MS":Vector2(-6,-12),"MC":Vector2(8,7)}
var roads: Array[Dictionary] = []
var regional_roads: Array[Dictionary] = []
var regional_view := false
var metro_view := false
var map_override := 0
var metro_roads: Array[Dictionary]=[]
var metro_destinations:Array[Dictionary]=[]
var car := Vector2.ZERO
var road_heading := Vector2(0,1)
var waypoint_active := false
var waypoint_position := Vector2.ZERO
var gate_active := false
var gate_position := Vector2.ZERO

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    custom_minimum_size = Vector2(W,H)
    roads = PLAN.edges()
    for key: String in REGION.ROUTES:
        var points := REGION.path(key)
        for i in range(1,points.size()):
            regional_roads.append({"a":points[i-1],"b":points[i],"kind":REGION.ROUTES[key][1]})

    for id in METRO.ROUTES:
        var line := METRO.path(id)
        metro_roads.append({"line":line,"express":METRO.ROUTES[id][1]=="express"})

func _zoom() -> void:
    metro_view=map_override==2 or (map_override==0 and METRO.in_metro(car))
    regional_view=metro_view or map_override==1 or REGION.outside(car)

func set_vehicle(p: Vector3, forward: Vector3) -> void:
    car = Vector2(p.x,p.z)
    _zoom()
    road_heading = Vector2(forward.x,forward.z).normalized()
    queue_redraw()

func toggle_region() -> void:
    map_override=(map_override+1)%3
    _zoom()
    queue_redraw()

func show_gate(p: Vector2, active: bool) -> void:
    gate_position=p
    gate_active=active
    queue_redraw()

func _project(p: Vector2) -> Vector2:
    var pos := Vector2(inverse_lerp(-560,555,p.x),inverse_lerp(5,1125,p.y))
    if regional_view:
        pos=Vector2(inverse_lerp(-1900.,575.,p.x),inverse_lerp(0.,1720.,p.y))
    if metro_view:
        pos=Vector2(inverse_lerp(METRO.WEST,METRO.EAST,p.x),inverse_lerp(METRO.NORTH,0.,p.y))
    return Vector2(PAD+pos.x*(size.x-PAD*2),PAD+9.0+pos.y*(size.y-PAD*2-9))

static func pin_world(id: String) -> Vector2:
    if id=="courier":
        return CATALOG.PLACES[id].position
    return SHOPS.parking_bay(id)

static func pin_offset(id: String) -> Vector2:
    if id=="courier":
        return Vector2(-9,-1)
    # The Canal Road pull-off is narrow on the map: move the badge along the bank
    # rather than drawing its center in the water. The leader remains at the bay.
    if id=="decor":
        return Vector2(3.,9.)
    return Vector2(8.*float(SHOPS.SIDES[id]),0.)

func _draw() -> void:
    var panel := Rect2(Vector2.ZERO,size)
    draw_rect(panel,Color("#12202be8"))
    draw_rect(panel,Color("#526579"),false,1)
    var top := _project(Vector2(PLAN.CANAL_L,PLAN.Z[0]))
    var bottom := _project(Vector2(PLAN.CANAL_R,PLAN.Z[-1]))
    draw_rect(Rect2(top,bottom-top).abs(),Color("#286376"))
    if metro_view:
        var sea:=PackedVector2Array([_project(Vector2(1320.,METRO.NORTH)),_project(Vector2(METRO.EAST,METRO.NORTH))])
        for x in range(int(METRO.EAST),1310,-40):
            sea.append(_project(Vector2(x,minf(METRO.NORTH,GEO.coast_z(x)))))
        draw_colored_polygon(sea,Color("#306d88"))
        var lake:=PackedVector2Array()
        for x in range(-895,1883,28):
            lake.append(_project(Vector2(x,GEO.upper_z(x))))
        draw_polyline(lake,Color("#387a88"),2.05,true)
        draw_circle(_project(Vector2(420.,GEO.upper_z(420.))),4.0,Color("#387a88"))
        draw_circle(_project(Vector2(2580.,3750.)),9.,Color("#987455"))
        for field:Rect2 in GEO.FIELDS:
            var start:=_project(field.position)
            draw_rect(Rect2(start,_project(field.end)-start).abs(),Color("#70854e"))
    for e in roads:
        var a: Vector2 = _project(e.a)
        var b: Vector2 = _project(e.b)
        var c := Color("#778da0")
        if e.kind=="boulevard":
            c = Color("#d9ae73")
        elif e.kind=="canal":
            c = Color("#7ac6c6")
        elif e.kind=="skyway":
            c = Color("#c6ace5")
        draw_line(a,b,c,2.1 if e.kind!="street" else 1.25,true)
    for edge in regional_roads:
        var a := _project(edge.a)
        var b := _project(edge.b)
        if not regional_view and (not panel.grow(-5.).has_point(a) or not panel.grow(-5.).has_point(b)):
            continue
        var c := Color("#bd997a")
        match edge.kind:
            "express": c=Color("#e4c49b")
            "ridge": c=Color("#abc2de")
            "race": c=Color("#ffc66b")
        draw_line(a,b,c,1.7,true)
    if metro_view:
        var river:=PackedVector2Array()
        for z in range(2255,4940,110):
            river.append(_project(Vector2(METRO.river_x(z),z)))
        draw_polyline(river,Color("#387a88"),2.15,true)
        for route in metro_roads:
            var scaled:=PackedVector2Array()
            for p:Vector2 in route.line:
                scaled.append(_project(p))
            draw_polyline(scaled,Color("#e7c292") if route.express else Color("#79978d"),1.43 if route.express else .83,true)
        var codes:=["TR","ST","EL","AV","UN","PC"]
        for id in METRO.PINS:
            var actual:Vector2=METRO.PINS[id][0]
            for stop in metro_destinations:
                if codes[stop.id]==id:
                    actual=stop.p
                    break
            var pin:=_project(actual)
            var pt:=pin+Vector2(TOWN_PINS.get(id,Vector2.ZERO))
            var color:Color=METRO.PINS[id][1]
            if pt!=pin: draw_line(pin,pt,color,.68,true)
            draw_circle(pt,4.5,Color("#1c303a"))
            draw_circle(pt,4.3,color,false,1.1,true)
            draw_string(ThemeDB.fallback_font,pt+Vector2(-4.8,2.9),id,HORIZONTAL_ALIGNMENT_LEFT,-1,7,color)
        for park in METRO.TRAILER_PARKS:
            var dot:=_project(park.center)
            draw_circle(dot,4.4,Color("#18272c"))
            draw_circle(dot,4.3,Color("#daba86"),false,1.1,true)
            draw_string(ThemeDB.fallback_font,dot+Vector2(-4.6,2.7),park.code,HORIZONTAL_ALIGNMENT_LEFT,-1,7,Color("#eed5aa"))
        for key in HOME.HOMES:
            var h:Dictionary=HOME.HOMES[key]
            var dot:=_project(h.bay)
            dot+=Vector2(-5.,6.) if key=="trinity_flat" else Vector2(9.,-7.)
            draw_circle(dot,4.4,Color("#18272c"))
            draw_circle(dot,4.3,h.color,false,1.1,true)
            draw_string(ThemeDB.fallback_font,dot+Vector2(-4.6,2.7),h.code,HORIZONTAL_ALIGNMENT_LEFT,-1,7,Color("#ede0c0"))
    elif regional_view:
        for key in REGION.PINS:
            var at := _project(REGION.PINS[key][0])
            var c: Color=REGION.PINS[key][1]
            draw_circle(at,5.5,Color("#1d2633"))
            draw_circle(at,5.5,c,false,1.)
            draw_string(ThemeDB.fallback_font,at+Vector2(-4.9,2.8),key,HORIZONTAL_ALIGNMENT_LEFT,-1,7,c)
    for id in CATALOG.PLACES:
        if regional_view:
            continue
        var place: Dictionary = CATALOG.PLACES[id]
        var q := _project(pin_world(id))
        var h := q + pin_offset(id)
        draw_line(q,h,place.color,1.,true)
        draw_circle(q,1.45,place.color)
        draw_circle(h,5.7,Color("#1d2633"))
        draw_circle(h,5.1,place.color,false,1.)
        draw_string(ThemeDB.fallback_font,h+Vector2(-3.2,3.45),place.short,HORIZONTAL_ALIGNMENT_LEFT,-1,8,place.color)
    if gate_active:
        var g := _project(gate_position)
        draw_circle(g,7.2,Color("#fff0a4"),false,1.9,true)
    var home := _project(PLAN.GARAGE)
    draw_rect(Rect2(home-Vector2(4,4),Vector2(8,8)),Color("#f8d08b"))
    if waypoint_active:
        var raw := _project(waypoint_position)
        var pin := raw.clamp(Vector2(9.,27.),size-Vector2(9.,9.))
        var amber := Color("#ffc07c")
        var off := pin.direction_to(raw)
        if off.is_zero_approx():
            draw_circle(pin,7.0,amber,false,2.,true)
            draw_circle(pin,2.2,amber)
        else:
            var across := off.orthogonal()*4.0
            draw_colored_polygon(PackedVector2Array([pin+off*4.,pin-off*4.+across,pin-off*4.-across]),amber)
    var p := _project(car)
    var f := (Vector2(road_heading.x,-road_heading.y) if metro_view else road_heading).normalized()
    var side := Vector2(-f.y,f.x)
    draw_circle(p,8.4,Color("#132430"))
    draw_colored_polygon(PackedVector2Array([p+f*8.4,p-f*5.5+side*5,p-f*5.5-side*5]),Color("#77f0ef"))
    draw_string(ThemeDB.fallback_font,Vector2(11,16),"WORLD MAP   /   TAP TO OPEN",HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("#deebf3"))
