extends Control
## Lightweight 2D cartography; no world streaming or camera movement.
signal pin_picked(id: String)
const METRO := preload("res://scripts/world/metro_plan.gd")
const REGION := preload("res://scripts/world/region_plan.gd")
const CITY := preload("res://scripts/world/city_layout.gd")
const BIOME := preload("res://scripts/world/biome_plan.gd")
const AREA := Rect2(-5720, 0, 8520, 5300)
const GOLD := Color("#ffc787")
const TEAL := Color("#80ece2")
var rows: Array[Dictionary] = []
var highways: Array[Dictionary] = []
var player := Vector2.ZERO
var heading := Vector2.DOWN
var center := AREA.get_center()
var zoom := 1.0
var picked := ""
var pinned := ""
var grab := -2
var traveled := 0.0

func _ready() -> void:
	clip_contents = true
	resized.connect(queue_redraw)
	for id: String in METRO.ROUTES:
		highways.append({"path":METRO.path(id),"major":METRO.ROUTES[id][1]=="express"})
	for id: String in REGION.ROUTES:
		highways.append({"path":REGION.path(id),"major":REGION.ROUTES[id][1]=="express"})
	for edge: Dictionary in CITY.edges():
		highways.append({"path":PackedVector2Array([edge.a,edge.b]),"major":false})

func _scale() -> float:
	return maxf(.001,minf((size.x-24.)/AREA.size.x,(size.y-24.)/AREA.size.y))*zoom

func project(at: Vector2) -> Vector2:
	return size*.5 + (at-center)*Vector2(1,-1)*_scale()

func focus_on(at: Vector2, magnification: float) -> void:
	center=at
	zoom=clampf(magnification,1.,12.)
	queue_redraw()

func zoom_by(factor: float, origin := Vector2.INF) -> void:
	var p := size*.5 if origin==Vector2.INF else origin
	var before := (p-size*.5)*Vector2(1,-1)/_scale()
	zoom=clampf(zoom*factor,1.,12.)
	center += before-(p-size*.5)*Vector2(1,-1)/_scale()
	_keep_in_map()
	queue_redraw()

func _keep_in_map() -> void:
	center=center.clamp(AREA.position,AREA.end)

func _drag(delta: Vector2) -> void:
	traveled+=delta.length()
	center-=delta*Vector2(1,-1)/_scale()
	_keep_in_map()
	queue_redraw()

func _pick(at: Vector2) -> void:
	var hit: String = ""
	var best := 19.
	for row: Dictionary in rows:
		var distance := at.distance_to(project(row.p))
		if distance<best:
			hit=row.id
			best=distance
	if not hit.is_empty(): pin_picked.emit(hit)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and grab==-2:
			grab=event.index
			traveled=0.
		elif not event.pressed and grab==event.index:
			grab=-2
			if not event.canceled and traveled<9.: _pick(event.position)
		accept_event()
	elif event is InputEventScreenDrag and grab==event.index:
		_drag(event.relative)
		accept_event()
	elif event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed and grab==-2:
				grab=-1
				traveled=0.
			elif not event.pressed and grab==-1:
				grab=-2
				if traveled<9.: _pick(event.position)
		elif event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_UP:
			zoom_by(1.3,event.position)
		elif event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
			zoom_by(1./1.3,event.position)
		accept_event()
	elif event is InputEventMouseMotion and grab==-1:
		_drag(event.relative)
		accept_event()

func _line(path: PackedVector2Array, color: Color, width: float) -> void:
	var line := PackedVector2Array()
	for p in path: line.append(project(p))
	if line.size()>1: draw_polyline(line,color,width,true)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#101a20"))
	var a := project(Vector2(AREA.position.x,AREA.end.y))
	var b := project(Vector2(AREA.end.x,AREA.position.y))
	draw_rect(Rect2(a,b-a),Color("#203030"))
	for x in range(-5000,2800,1000):
		draw_line(project(Vector2(x,0)),project(Vector2(x,METRO.NORTH)),Color("#334345"),1.)
	for z in range(0,5301,1000):
		draw_line(project(Vector2(METRO.WEST,z)),project(Vector2(METRO.EAST,z)),Color("#334345"),1.)
	for field: Rect2 in BIOME.FIELDS:
		var lo:=project(field.position)
		draw_rect(Rect2(lo,project(field.end)-lo).abs(),Color("#44503b"))
	var sea:=PackedVector2Array([project(Vector2(1320.,METRO.NORTH)),project(Vector2(METRO.EAST,METRO.NORTH))])
	for x in range(int(METRO.EAST),1310,-35):
		sea.append(project(Vector2(x,minf(METRO.NORTH,BIOME.coast_z(x)))))
	draw_colored_polygon(sea,Color("#254859"))
	var lake:=PackedVector2Array()
	for i in 40:
		var t:=TAU*float(i)/40.
		lake.append(project(Vector2(-2710.+320.*cos(t),3980.+360.*sin(t))))
	draw_colored_polygon(lake,Color("#254859"))
	var river:=PackedVector2Array()
	for z in range(2255,4940,40): river.append(Vector2(METRO.river_x(z),z))
	_line(river,Color("#356271"),clampf(60.*_scale(),2.,11.))
	for lane: Dictionary in highways:
		_line(lane.path,Color("#cfab7f") if lane.major else Color("#87968a"),2.1 if lane.major else 1.15)
	var selected: Dictionary = {}
	for row: Dictionary in rows:
		var pt := project(row.p)
		if not Rect2(Vector2.ZERO,size).grow(12.).has_point(pt): continue
		var color: Color = row.color
		draw_circle(pt,4.,Color("#12212a"),true,-1.,true)
		draw_circle(pt,3.,color,true,-1.,true)
		if zoom>=3.3 and row.id!=picked:
			draw_string(ThemeDB.fallback_font,pt+Vector2(7.,-4.),row.code,HORIZONTAL_ALIGNMENT_LEFT,-1,12,color)
		if row.id==pinned: draw_circle(pt,9.,GOLD,false,2.,true)
		if row.id==picked: selected=row
	var current:=project(player)
	var fw:=(heading*Vector2(1,-1)).normalized()
	if fw.is_zero_approx(): fw=Vector2.UP
	var side:=fw.orthogonal()
	draw_circle(current,9.,Color("#13212a"))
	draw_colored_polygon(PackedVector2Array([current+fw*9.,current-fw*6.+side*5.,current-fw*6.-side*5.]),TEAL)
	if not selected.is_empty():
		var pt := project(selected.p)
		draw_circle(pt,13.,GOLD,false,2.,true)
		var title: String = selected.name
		var font := ThemeDB.fallback_font
		var box_w := font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+20.
		var pos:=Vector2(clampf(pt.x-box_w*.5,4.,size.x-box_w-4.),clampf(pt.y-48.,4.,size.y-34.))
		draw_rect(Rect2(pos,Vector2(box_w,30.)),Color("#14212a"))
		draw_rect(Rect2(pos,Vector2(box_w,30.)),Color("#a68360"),false,1.)
		draw_string(font,pos+Vector2(10.,21.),title,HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("#f7e4c9"))
	draw_string(ThemeDB.fallback_font,Vector2(14,25),"N ↑",HORIZONTAL_ALIGNMENT_LEFT,-1,17,TEAL)
	draw_rect(Rect2(Vector2.ZERO,size),Color("#54676b"),false,1.)
