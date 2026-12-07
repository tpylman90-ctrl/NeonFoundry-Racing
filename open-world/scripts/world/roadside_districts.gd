extends RefCounted
## Small working destinations along existing road corridors. Each site follows a
## validated gravel approach and shares its main silhouettes between near and far.
const B := preload("res://scripts/world/city_batch.gd")
const A := preload("res://scripts/world/rural_access.gd")
const FOLIAGE := preload("res://scripts/world/landscape_assets.gd")
const ORCHARD := "Prairie Orchard Stand"
const QUARRY := "Quarry Hills Weigh Station"
const DUNE := "Red Dune Travel Stop"
const STOPS := {
	ORCHARD: [Vector2(-4490,3835),"Prairie Orchard Way","ORCHARD STAND  /  FRESH PRODUCE",Color("#6c8060")],
	QUARRY: [Vector2(-3354,4265),"Quarry Hills Road","QUARRY HILLS  /  COUNTY SCALE",Color("#b09a77")],
	DUNE: [Vector2(2566,3565),"Red Dune Scenic Loop","RED DUNE  /  TRAVEL STOP",Color("#a77853")]
}
const SPAN := Vector2(17.,16.)
const CONCRETE := Color("#a29b8c")
const STEEL := Color("#626866")
const DARK := Color("#363d3e")
const WHITE := Color("#e2d6b8")
const WOOD := Color("#92734e")

static func footprint(p:Vector2)->Rect2:
	return Rect2(p-Vector2.ONE*24.,Vector2.ONE*48.)

static func coord(at:Vector3) -> Vector2:
	return Vector2(at.x,at.z)

static func box(out:Array, origin:Vector3, basis:Basis, off:Vector3, size:Vector3, tint:Color)->void:
	B.add(out, origin+basis*off, size, tint, basis)

static func floor_height(metro:Node3D, p:Vector2, far:bool)->float:
	var y:float=metro.land_source.drive_ground(p)
	if not far:
		y=maxf(y,metro.visual_ground(p,Rect2(Vector2(metro._key(p))*256.,Vector2.ONE*256.)))
	return y

static func callout(host:Node3D, at:Vector3, yaw:float, caption:String,width:float=1.0)->void:
	var n:=Label3D.new()
	n.text=caption
	n.font_size=46
	n.pixel_size=.011*width
	n.outline_size=3
	n.outline_modulate=DARK
	n.modulate=WHITE
	n.position=at
	n.rotation.y=yaw
	n.visibility_range_end=104.
	host.add_child(n)

static func place_bay(details:Array, metro:Node3D, line:PackedVector2Array, b:Basis)->void:
	var end:=line[-1]
	var clear:=Vector2(b.z.x,b.z.z)
	# Existing approach stops at the forecourt. Enlarge only the terminal,
	# without introducing any undriveable curb across the entry.
	var first:=end-clear*1.9
	var second:=end+clear*2.1
	for i in 9:
		var p:=first.lerp(second,float(i)/8.)
		var p3:=Vector3(p.x,floor_height(metro,p,false)+.09,p.y)
		box(details,p3,b,Vector3.ZERO,Vector3(8.9,.035,.51),CONCRETE.lerp(WOOD,i*.018))
	for k in [-1.,1.]:
		var p:=end+Vector2(b.x.x,b.x.z)*4.1+clear*.5
		if k<0.: p-=Vector2(b.x.x,b.x.z)*8.2
		if metro.clearance(p)<3.2: continue
		var y:=floor_height(metro,p,false)
		box(details,Vector3(p.x,y,p.y),b,Vector3(0,.50,0),Vector3(.16,1.,.17),STEEL)
		box(details,Vector3(p.x,y,p.y),b,Vector3(0,.89,0),Vector3(.18,.16,.19),WHITE)

static func mount(host:Node3D, metro:Node3D, lane:Dictionary, far:=false)->void:
	var title:String=lane.name
	var row:Array=STOPS[title]
	var center:Vector2=row[0]
	var line:PackedVector2Array=lane.line
	var front:=center.direction_to(line[-1])
	var yaw:=atan2(front.x,front.y)
	var b:=Basis(Vector3.UP,yaw)
	var tint:Color=row[3]
	var origin:=Vector3(center.x,floor_height(metro,center,far),center.y)
	var frame:Array=[]
	var detail:Array=[]
	var palette:Array=[]
	var dimensions:=Vector3(12.5,4.5,7.4)
	if title==QUARRY: dimensions=Vector3(9.4,4.05,7.7)
	if title==DUNE: dimensions=Vector3(13.,3.9,7.2)
	var w:=dimensions.x
	var h:=dimensions.y
	var d:=dimensions.z
	box(frame,origin,b,Vector3(0,h*.5-.62,0),Vector3(w,h+1.24,d),tint.lightened(.18))
	box(frame,origin,b,Vector3(0,h+.13,0),Vector3(w+.7,.38,d+.64),DARK)
	if not far:
		var shape:=StaticBody3D.new()
		shape.name=title+" structural collision"
		host.add_child(shape)
		B.solid(shape,origin+Vector3.UP*(h*.5-.5),dimensions+Vector3.UP,b)
		place_bay(detail,metro,line,b)
		for x in [-w*.31,w*.31]:
			box(detail,origin,b,Vector3(x,1.97,d*.5+.07),Vector3(2.22,1.24,.15),Color("#425f63"))
			box(detail,origin,b,Vector3(x,1.29,d*.5+.13),Vector3(2.40,.12,.20),WHITE)
		box(detail,origin,b,Vector3(0,1.18,d*.5+.11),Vector3(1.15,2.3,.16),DARK)
		for side in [-1.,1.]:
			for z in [-d*.29,d*.21]:
				box(detail,origin,b,Vector3(side*(w*.5+.066),2.03,z),Vector3(.14,.90,1.32),Color("#52696a"))
			box(detail,origin,b,Vector3(side*(w*.5+.072),.42,0),Vector3(.16,.48,d),STEEL)
		box(detail,origin,b,Vector3(w*.24,1.16,-d*.5-.074),Vector3(2.55,2.4,.16),STEEL)
		for i in 8:
			box(detail,origin,b,Vector3(w*.24,.38+i*.248,-d*.5-.17),Vector3(2.56,.051,.09),STEEL.lightened(.19))
		box(detail,origin,b,Vector3(-w*.27,.65,-d*.5-.35),Vector3(1.04,1.32,.57),STEEL)
		callout(host,origin+b*Vector3(0,h-.64,d*.5+.104),yaw,row[2],.94)
	if title==ORCHARD:
		for side in [-1.,1.]:
			var slope:=Basis(b.z,-side*.26)*b
			B.add(frame,origin+b*Vector3(side*3.30,h+.87,0),Vector3(6.88,.25,8.45),tint.darkened(.38),slope)
		box(frame,origin,b,Vector3(0,2.82,5.12),Vector3(10.2,.19,3.22),tint.darkened(.22))
		if not far:
			for x in [-4.66,4.66]:
				box(detail,origin,b,Vector3(x,1.38,6.59),Vector3(.14,2.9,.13),WOOD)
			for i in 6:
				var x:float=-3.7+i*1.40
				var g:=Vector3(x,.43,5.16)
				box(detail,origin,b,g,Vector3(.82,.55,.65),WOOD.lightened((i%3)*.10))
				box(detail,origin,b,g+Vector3.UP*.24,Vector3(.85,.08,.68),WOOD)
				for j in 4:
					box(palette,origin,b,g+Vector3(-.29+j*.184,.32,sin(i+j)*.12),Vector3(.14,.13,.15),[Color("#ae6539"),Color("#b99447"),Color("#899358")][i%3])
		_orchard(host,metro,center,b,far)
	elif title==QUARRY:
		box(frame,origin,b,Vector3(-.6,h+.39,-.6),Vector3(8.2,.34,5.5),tint.darkened(.24))
		var post:=Vector3(5.5,2.75,-2.8)
		box(frame,origin,b,post,Vector3(.58,5.5,.59),STEEL)
		box(frame,origin,b,post+Vector3.UP*2.8,Vector3(2.2,.72,1.25),DARK)
		_aggregate(host,metro,origin,b,frame,detail,far)
		if not far:
			box(detail,origin,b,Vector3(0,.25,5.9),Vector3(7.9,.26,3.57),STEEL)
			for i in 10:
				box(detail,origin,b,Vector3(-3.6+i*.80,.40,5.9),Vector3(.20,.027,2.94),STEEL.lightened(.26))
			for side in [-1.,1.]:
				box(detail,origin,b,Vector3(side*4.24,.90,5.92),Vector3(.08,.08,4.1),Color("#d8a962"))
				for z in [4.07,7.4]:
					box(detail,origin,b,Vector3(side*4.24,.46,z),Vector3(.16,1.1,.16),Color("#c18d46"))
	else:
		box(frame,origin,b,Vector3(0,3.5,5.8),Vector3(13.9,.29,4.6),Color("#87634b"))
		box(frame,origin,b,Vector3(0,3.47,8.02),Vector3(14.05,.49,.18),Color("#c48b57"))
		for x in [-5.98,5.98]:
			box(frame,origin,b,Vector3(x,1.67,6.66),Vector3(.22,3.4,.22),STEEL)
		if not far:
			for i in 8:
				box(detail,origin,b,Vector3(-5.95+i*1.68,h+.34,-.43),Vector3(.10,.15,5.86),tint.darkened(.26))
			box(detail,origin,b,Vector3(-3.50,h+.56,-1.95),Vector3(2.34,.87,1.32),STEEL)
			for x in [-4.12,4.12]:
				box(detail,origin,b,Vector3(x,.79,6.72),Vector3(.71,1.58,.63),WHITE)
				box(detail,origin,b,Vector3(x,1.22,7.05),Vector3(.54,.51,.12),DARK)
				box(detail,origin,b,Vector3(x,.23,6.72),Vector3(1.1,.17,1.20),STEEL)
			for i in 5:
				box(palette,origin,b,Vector3(-5.6+i*2.8,3.43,8.14),Vector3(1.79,.093,.06),Color("#f5c485"))
			for x in [-6.27,6.27]:
				box(detail,origin,b,Vector3(x,.41,8.11),Vector3(.16,.83,.16),Color("#b47d46"))
	var shell:=B.build(host,frame,"Roadside landmark silhouette - "+title,false,"metal")
	if not far:
		B.build(host,detail,"Roadside close furnishings - "+title,false,"metal")
		B.build(host,palette,"Roadside small accents: "+title)
		host.set_meta("roadside_district",title)
		host.set_meta("roadside_detail_count",detail.size()+palette.size())
	shell.set_meta("approach_entry",lane.entry)

static func _aggregate(host:Node3D,metro:Node3D,origin:Vector3,b:Basis,frame:Array,detail:Array,far:bool)->void:
	var stone:Dictionary={"rock":[]}
	for i in 3:
		var at:=origin+b*Vector3(-5.6+i*5.60,0.,-10.1)
		var p:=coord(at)
		if metro.clearance(p)<6.: continue
		at.y=floor_height(metro,p,far)-.24
		var tint:Color=[Color("#968d7b"),Color("#9d785e"),Color("#666762")][i]
		for j in 5:
			var scale:=1.05+float(posmod(i*8+j*11,6))*.31
			var q:=at+b*Vector3(-1.80+j*.86,0.,sin(i+j*2)*.96)
			stone.rock.append([Transform3D(Basis(Vector3.UP,i+j*.65).scaled_local(Vector3(scale,scale*.66,scale)),q),tint])
		box(frame,at,b,Vector3(-2.67,.66,0),Vector3(.24,1.55,4.45),CONCRETE)
		box(frame,at,b,Vector3(0,.66,-2.18),Vector3(5.4,1.55,.26),CONCRETE)
		if not far:
			for j in 5:
				box(detail,at,b,Vector3(-2.78,.15,-1.60+j*.81),Vector3(.35,.7,.14),CONCRETE.darkened(.21))
	FOLIAGE.mount(host,stone)

static func _orchard(host:Node3D,metro:Node3D,center:Vector2,b:Basis,far:bool)->void:
	var group:Dictionary={"oak_split":[]}
	var trunks:Array=[]
	var furrows:Array=[]
	for row in 3:
		for col in 6:
			var off:=b*Vector3(-16.0+col*6.4,0,-10.8-row*5.6)
			var p:=center+coord(off)
			if metro.clearance(p)<4.2: continue
			var base:=Vector3(p.x,floor_height(metro,p,far)-.10,p.y)
			var s:=.42+float(posmod(row*17+col*7,11))*.016
			if not far:
				group.oak_split.append([Transform3D(Basis(Vector3.UP,row+col*.73).scaled_local(Vector3(s,s,s)),base),Color("#aeb67e").lerp(Color.WHITE,(col%3)*.17)])
				var next:=p+Vector2(b.x.x,b.x.z)*3.2
				# Short textured strips, buried at the edge of each planted row.
				if col<5 and metro.clearance(next)>4.2:
					var mid:=Vector3(next.x,floor_height(metro,next,false)+.045,next.y)
					B.add(furrows,mid,Vector3(5.5,.15,1.35),Color("#78694d"),b)
			else:
				B.add(trunks,base+Vector3.UP*1.67,Vector3(2.65,1.48,2.52),Color("#596848"),b)
	if far:
		B.build(host,trunks,"Orchard distant canopy")
	else:
		FOLIAGE.mount(host,group,true)
		B.build(host,furrows,"Orchard planted earth",false,"ground")
