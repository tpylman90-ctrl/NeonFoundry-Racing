extends RefCounted
## Original FORGE design. Layout follows the production/visitor split at Leipzig.
## Coordinates are in metres relative to CENTER. Blocks mount only in their owner tile.
const B := preload("res://scripts/world/city_batch.gd")
const PAVILION := preload("res://assets/city/forge_factory/FORGE_Visitor_Pavilion.glb")
const CENTER := Vector2(-3660.,2240.)
const PAD := Rect2(-3718.,2140.,255.,197.)
const HALLS := [
	["R01","INBOUND LOGISTICS",Vector2(-26.,-45.),Vector3(43.,8.2,28.),0],
	["F01","BODY SYSTEMS",Vector2(47.,-49.),Vector3(86.,10.2,36.),1],
	["F02","SURFACE & FINISH",Vector2(130.,-48.),Vector3(60.,12.0,37.),2],
	["F03","FINAL ASSEMBLY",Vector2(67.,31.),Vector3(94.,11.8,45.),3],
	["F04","END-OF-LINE QA",Vector2(147.,28.),Vector3(46.,9.2,37.),4],
	["P07","PILOT SHOP",Vector2(12.,75.),Vector3(32.,6.5,18.),5],
]
const GALLERY := Vector2(-28.,39.)
const VISITOR_GATE := Vector2(-50.,0.)
const FREIGHT_GATE := Vector2(-35.,-82.)
const TRANSFER_PLANS := [
	[Vector2(89.,-47.),Vector2(101.,-47.),5.1,3.7],
	[Vector2(128.,-29.),Vector2(128.,10.),8.4,4.4],
	[Vector2(112.,28.),Vector2(126.,28.),5.5,3.9],
]
const CONCRETE := Color("#aaa496")
const PANEL := Color("#858c85")
const DARK := Color("#343c3d")
const STEEL := Color("#596a6b")
const INK := Color("#303537")
const GLASS := Color("#517076")
const OXIDE := Color("#b96a45")
const PALE := Color("#e4d3ae")
const YELLOW := Color("#dfa557")
const OLIVE := Color("#77795c")

static func point(metro:Node3D,p:Vector2)->Vector3:
	var q:=CENTER+p
	return Vector3(q.x,metro.land_source.drive_ground(q),q.y)

static func add(rows:Array,o:Vector3,p:Vector3,size:Vector3,color:Color,basis:=Basis.IDENTITY)->void:
	B.add(rows,o+p,size,color,basis)

static func tint(base:Color,index:int)->Color:
	return base.lightened(float(posmod(index*23,13))*.012).darkened(float(posmod(index*43,11))*.009)

static func lettering(host:Node3D,label:String,at:Vector3,yaw:float,m:float,color:=PALE)->Label3D:
	var n:=Label3D.new()
	n.name="Campus lettering"
	n.text=label
	n.position=at
	n.rotation.y=yaw
	n.font_size=64
	n.pixel_size=m/64.
	n.outline_size=2
	n.modulate=color
	n.visibility_range_end=245.
	host.add_child(n)
	return n

static func surface(host:Node3D,rows:Array,label:String,material:String,range_:=0.,glow:=false)->void:
	var mesh:=B.build(host,rows,label,glow,material)
	if mesh==null: return
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.visibility_range_end=range_
	if range_>0.: mesh.visibility_range_end_margin=22.

static func solid_box(host:Node3D,o:Vector3,p:Vector3,s:Vector3)->void:
	var body:=StaticBody3D.new()
	body.position=o+p
	var box:=BoxShape3D.new()
	box.size=s
	var shape:=CollisionShape3D.new()
	shape.shape=box
	body.add_child(shape)
	host.add_child(body)

static func hall(host:Node3D,metro:Node3D,spec:Array,far:bool)->void:
	var origin:=point(metro,spec[2])
	var s:Vector3=spec[3]
	var kind:int=spec[4]
	var code:String=spec[0]
	var side:=s.z*.5
	var old:=kind==5
	var main:Array=[]
	var trim:Array=[]
	var pane:Array=[]
	var marks:Array=[]
	var glow:Array=[]
	var face_colors:=[Color("#727873"),Color("#92988d"),Color("#777d80"),Color("#8b928f"),Color("#687876"),Color("#817161")]
	var tone:Color=face_colors[kind]
	add(main,origin,Vector3(0,s.y*.5-.24,0),s,tone)
	add(main,origin,Vector3(0,1.18,0),Vector3(s.x+.16,2.46,s.z+.16),CONCRETE.darkened(.23))
	add(main,origin,Vector3(0,s.y+.09,0),Vector3(s.x+1.52,.48,s.z+1.35),INK)
	add(main,origin,Vector3(0,s.y+.37,0),Vector3(s.x-.55,.19,s.z-.57),PANEL.darkened(.14))
	for x:float in [-1.,1.]:
		add(trim,origin,Vector3(x*(s.x*.5+.20),s.y*.50,0),Vector3(.41,s.y,s.z+.15),DARK)
	if kind in [1,3]:
		var rows:=4 if kind==3 else 3
		for j in rows:
			var z:float=(float(j)-(rows-1)*.5)*6.83
			add(main,origin,Vector3(0,s.y+1.16,z),Vector3(s.x*.83,1.68,2.43),STEEL)
			add(pane,origin,Vector3(0,s.y+1.63,z+1.23),Vector3(s.x*.81,.69,.085),GLASS.lightened(.23))
			add(trim,origin,Vector3(0,s.y+2.08,z),Vector3(s.x*.86,.27,2.86),PANEL)
			if not far:
				for i in 14:
					add(trim,origin,Vector3((i-6.5)*s.x*.057,s.y+1.57,z+1.29),Vector3(.11,.92,.11),INK)
	elif kind==2:
		for j in 4:
			var x:=float(j-1.5)*10.2
			add(main,origin,Vector3(x,s.y+1.55,-4.),Vector3(5.4,2.58,7.6),STEEL)
			add(pane,origin,Vector3(x,s.y+1.46,-.13),Vector3(4.48,1.65,.12),INK)
			add(trim,origin,Vector3(x,s.y+2.98,-4.),Vector3(6.2,.24,8.44),PANEL)
		for j in 3:
			add(main,origin,Vector3(s.x*.31+j*3.1,s.y+3.64,7.),Vector3(1.7,6.3,1.7),STEEL)
			add(trim,origin,Vector3(s.x*.31+j*3.1,s.y+6.77,7.),Vector3(2.07,.36,2.08),DARK)
	elif kind in [0,4]:
		for j in 3:
			var x:float=(j-1)*s.x*.24
			add(main,origin,Vector3(x,s.y+.87,3.36),Vector3(5.8,1.14,4.43),STEEL)
			add(trim,origin,Vector3(x,s.y+1.44,3.36),Vector3(6.08,.17,4.71),PANEL)
	else:
		add(main,origin,Vector3(-3.9,s.y+.60,0.),Vector3(17.8,1.05,4.46),STEEL)
		add(trim,origin,Vector3(-3.9,s.y+1.2,0.),Vector3(18.9,.24,5.04),OXIDE.darkened(.32))
	if far:
		surface(host,main,"Forge far "+code,"masonry")
		surface(host,pane+trim,"Forge far roof "+code,"metal")
		return
	solid_box(host,origin,Vector3(0,s.y*.5-.24,0),s)
	for zsign:float in [-1.,1.]:
		var z:float=zsign*(side+.066)
		for j in ceili(s.x/3.5):
			var x:=(-.5+(j+.5)/ceili(s.x/3.5))*s.x
			add(trim,origin,Vector3(x,s.y*.62,z),Vector3(.09,s.y*.63,.12),tint(tone.darkened(.28),j))
		var windows:=ceili(s.x/5.2)
		for j in windows:
			var x:=(-.5+(j+.5)/windows)*s.x
			add(pane,origin,Vector3(x,s.y*.69,z+zsign*.05),Vector3(s.x/windows-.47,1.42,.11),tint(GLASS,j))
			add(trim,origin,Vector3(x,s.y*.69-.80,z+zsign*.115),Vector3(s.x/windows-.24,.12,.18),INK)
		add(trim,origin,Vector3(0,s.y-.92,z+zsign*.10),Vector3(s.x+.30,.25,.25),OXIDE if kind in [2,3,5] else DARK)
	var docks:=6 if kind==0 else (5 if kind==3 else (3 if kind in [1,4] else 2))
	for j in docks:
		var x:float=(j-(docks-1)*.5)*minf(7.1,(s.x-6.)/docks)
		var z:float=-side-.15
		var h:=4.3 if kind in [0,1,3] else 3.35
		add(trim,origin,Vector3(x,h*.52+.22,z),Vector3(4.82,h+.46,.29),INK)
		add(pane,origin,Vector3(x,h*.5+.22,z-.18),Vector3(4.15,h,.19),STEEL if kind!=5 else Color("#655b4e"))
		for row in ceili(h/.41):
			add(trim,origin,Vector3(x,.45+row*.41,z-.292),Vector3(4.13,.049,.07),tint(DARK,row))
		add(marks,origin,Vector3(x,.055,z-2.18),Vector3(4.12,.032,.11),YELLOW)
		for d:float in [-1.,1.]:
			add(trim,origin,Vector3(x+d*2.45,.58,z-1.72),Vector3(.18,1.15,.19),YELLOW)
			add(trim,origin,Vector3(x+d*2.13,1.17,z-.42),Vector3(.18,.95,.30),DARK)
		add(glow,origin,Vector3(x,h+.67,z-.42),Vector3(.76,.12,.32),Color("#e7b373") if old else Color("#ccdece"))
		if kind==0 or old:
			lettering(host,"%s / %02d"%[code,j+1],origin+Vector3(x,h+1.05,z-.28),PI,.29)
	add(trim,origin,Vector3(-s.x*.28,s.y-.43,-side-.24),Vector3(16.7,1.28,.27),DARK)
	lettering(host,"%s  /  %s"%[code,spec[1]],origin+Vector3(-s.x*.28,s.y-.43,-side-.43),PI,.57)
	if kind==3:
		var west:=-s.x*.5-.22
		add(trim,origin,Vector3(west,s.y*.56,-6.8),Vector3(.29,1.95,17.4),DARK)
		lettering(host,"F03  /  ASSEMBLY",origin+Vector3(west-.17,s.y*.56,-6.8),-PI*.5,.73)
		for j in 12:
			var z:float=(j-5.5)*s.z*.069
			add(trim,origin,Vector3(west,s.y-2.12,z),Vector3(.21,1.12,1.82),STEEL)
			add(pane,origin,Vector3(west-.117,s.y-2.12,z),Vector3(.12,.59,1.54),GLASS)
		add(trim,origin,Vector3(west,1.72,11.60),Vector3(.31,2.76,1.42),STEEL)
		add(pane,origin,Vector3(west-.168,1.69,11.60),Vector3(.13,2.55,1.23),DARK)
		add(trim,origin,Vector3(west-.315,3.16,11.60),Vector3(.82,.17,2.56),OXIDE)
		add(trim,origin,Vector3(0,s.y-1.02,side+.29),Vector3(40.2,1.72,.43),DARK)
		lettering(host,"F O R G E    /    F I N A L   A S S E M B L Y",origin+Vector3(0,s.y-1.02,side+.53),0.,.91)
		add(trim,origin,Vector3(0.,s.y+.505,-16.47),Vector3(33.8,.13,6.25),INK)
		var roof_id:=lettering(host,"F O R G E   •   0 3",origin+Vector3(0.,s.y+.59,-16.47),PI,3.18)
		roof_id.rotation.x=-PI*.5
		roof_id.visibility_range_end=520.
	if kind==5:
		add(marks,origin,Vector3(0,.038,-side-4.7),Vector3(s.x*.75,.04,.13),OXIDE)
		lettering(host,"P07  •  PROTOTYPE RETURN / ARCHIVE",origin+Vector3(0,3.18,side+.24),0.,.49)
	surface(host,main,"Forge shell "+code,"masonry")
	surface(host,trim,"Forge metallic fittings "+code,"metal",320.)
	surface(host,pane,"Forge opaque glazing "+code,"architectural_glass",355.)
	surface(host,marks,"Forge load bay markings "+code,"cast",210.)
	surface(host,glow,"Forge baked fixture strips "+code,"flat",185.,true)
	host.set_meta("forge_"+code,true)

static func beam(rows:Array,a:Vector3,b:Vector3,w:float,h:float,col:Color)->void:
	var forward:=a.direction_to(b)
	var lateral:=Vector3.UP.cross(forward).normalized()
	B.add(rows,a.lerp(b,.5),Vector3(w,h,a.distance_to(b)),col,Basis(lateral,forward.cross(lateral),forward))

static func transfer(host:Node3D,metro:Node3D,plan:Array,far:bool)->void:
	var a:=point(metro,plan[0])+Vector3.UP*float(plan[2])
	var b:=point(metro,plan[1])+Vector3.UP*float(plan[2])
	var w:float=plan[3]
	var side:=Vector3.UP.cross(a.direction_to(b))
	var rows:Array=[]
	var windows:Array=[]
	beam(rows,a,b,w,2.52,STEEL)
	beam(rows,a+Vector3.UP*1.35,b+Vector3.UP*1.35,w+.38,.29,INK)
	if not far:
		for j in ceili(a.distance_to(b)/2.66):
			var q:=a.lerp(b,(j+.5)/ceili(a.distance_to(b)/2.66))+Vector3.UP*.33
			for s:float in [-1.,1.]:
				B.add(windows,q+side*s*(w*.5+.064),Vector3(2.07,.89,.14),GLASS,Basis(side,Vector3.UP,a.direction_to(b))*Basis(Vector3.UP,PI*.5))
		var body:=StaticBody3D.new()
		body.position=a.lerp(b,.5)
		body.basis=Basis(side,Vector3.UP,a.direction_to(b))
		var box:=BoxShape3D.new()
		box.size=Vector3(w,2.72,a.distance_to(b))
		var collision:=CollisionShape3D.new()
		collision.shape=box
		body.add_child(collision)
		host.add_child(body)
	surface(host,rows,"Forge overhead transfer bridge","metal")
	surface(host,windows,"Forge transfer glazing","architectural_glass",290.)

static func freight_props(host:Node3D,metro:Node3D)->void:
	var rows:Array=[]
	var paint:Array=[]
	var lights:Array=[]
	for j in 3:
		var o:=point(metro,Vector2(-36.+j*13.0,-66.0))
		var color:Color=[Color("#85948b"),Color("#9b715c"),Color("#8d9182")][j]
		add(rows,o,Vector3(0,.77,0),Vector3(2.36,.37,10.9),INK)
		add(rows,o,Vector3(0,2.01,1.04),Vector3(2.37,2.35,8.3),color)
		add(rows,o,Vector3(0,1.72,-4.38),Vector3(2.31,2.08,2.23),color.darkened(.22))
		add(rows,o,Vector3(0,2.22,-5.53),Vector3(1.96,.63,.06),GLASS.darkened(.39))
		for side:float in [-1.,1.]:
			for i in 3:
				add(rows,o,Vector3(side*1.09,.50,1.54+i*1.26),Vector3(.36,.98,.89),INK)
			for i in 8:
				add(rows,o,Vector3(side*1.204,2.07,-2.28+i*.94),Vector3(.07,2.02,.072),tint(color.darkened(.14),i))
			add(lights,o,Vector3(side*.84,.93,-5.58),Vector3(.35,.19,.065),PALE)
		add(paint,o,Vector3(0,.06,-.53),Vector3(3.64,.025,12.18),YELLOW.darkened(.28))
		solid_box(host,o,Vector3(0,1.52,0.),Vector3(2.38,3.17,11.0))
	for j in 7:
		var o:=point(metro,Vector2(-47.+j*3.07,-57.1))
		var color:=Tints(j)
		add(rows,o,Vector3(0,.13,0),Vector3(1.85,.24,1.28),DARK)
		add(rows,o,Vector3(0,.75,0),Vector3(1.64,1.06,1.17),color)
		for k in 4:
			add(rows,o,Vector3(0,.36+k*.25,-.61),Vector3(1.69,.066,.06),color.darkened(.28))
		for s:float in [-.51,.51]:
			add(rows,o,Vector3(s,.77,-.642),Vector3(.14,1.09,.074),STEEL.darkened(.27))
	var offset:=point(metro,Vector2(-51.,-65.))
	add(rows,offset,Vector3(0,.56,0),Vector3(1.19,.82,2.18),OXIDE)
	add(rows,offset,Vector3(0,1.61,.04),Vector3(1.23,.14,1.17),DARK)
	for x:float in [-.52,.52]:
		add(rows,offset,Vector3(x,.95,-.54),Vector3(.085,1.67,.12),STEEL)
		add(rows,offset,Vector3(x,.22,-1.52),Vector3(.21,.09,1.55),STEEL)
	add(rows,offset,Vector3(0,.92,-.92),Vector3(1.04,1.75,.16),INK)
	surface(host,rows,"Forge parked delivery fleet and cargo racks","metal",245.)
	surface(host,paint,"Forge logistics yard safety striping","cast",195.)
	surface(host,lights,"Forge parked vehicle lenses","flat",160.,true)
	host.set_meta("forge_receiving_props",rows.size())

static func Tints(i:int)->Color:
	return [CONCRETE.darkened(.15),OXIDE.darkened(.22),STEEL,OLIVE][i%4]

static func visitor(host:Node3D,metro:Node3D,far:bool)->void:
	var o:=point(metro,GALLERY)
	if far:
		var profile:Array=[]
		add(profile,o,Vector3(0,2.29,0),Vector3(30.,4.56,18.),DARK)
		add(profile,o,Vector3(0,4.72,-1.10),Vector3(36.5,.55,23.2),PANEL)
		add(profile,o,Vector3(0,5.65,0),Vector3(23.8,1.50,8.6),GLASS)
		surface(host,profile,"FORGE Pavilion far silhouette","metal")
		return
	var scene:=PAVILION.instantiate() as Node3D
	scene.name="FORGE Visitor Pavilion"
	scene.position=o
	host.add_child(scene)
	for mesh in scene.find_children("*","MeshInstance3D",true,false):
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	solid_box(host,o,Vector3(0,2.31,0),Vector3(30.,4.60,17.92))
	var rows:Array=[]
	var trim:Array=[]
	var parking:Array=[]
	var emission:Array=[]
	lettering(host,"F O R G E    /    W O R K S",o+Vector3(0.,4.70,-13.29),PI,1.06)
	lettering(host,"VISITOR GALLERY  /  RESEARCH & HERITAGE",o+Vector3(0,2.85,-9.60),PI,.31)
	for j in 9:
		var p:=point(metro,Vector2(-44.+j*4.4,15.8))
		add(rows,p,Vector3(0,.081,0),Vector3(4.46,.105,8.7),tint(CONCRETE.darkened(.33),j))
		add(parking,p,Vector3(1.98,.15,0),Vector3(.11,.03,7.82),PALE)
		add(parking,p,Vector3(0,.15,3.73),Vector3(3.38,.032,.125),PALE)
		add(trim,p,Vector3(0,.45,4.35),Vector3(.18,.89,.18),STEEL)
	for j in 3:
		var p:=point(metro,Vector2(-42.+j*14.,23.7))
		add(rows,p,Vector3(0,.20,0),Vector3(6.45,.43,1.76),DARK)
		add(trim,p,Vector3(0,.42,0),Vector3(6.35,.16,1.55),OLIVE)
		add(trim,p,Vector3(0,.60,-.81),Vector3(3.28,.136,.39),tint(CONCRETE,j))
		var m:=point(metro,Vector2(-42.+j*14.,22.65))
		add(trim,m,Vector3(0,.62,0),Vector3(.19,1.25,.21),DARK)
		add(emission,m,Vector3(0,1.18,.11),Vector3(.12,.17,.15),PALE)
	for j in 6:
		var p:=point(metro,Vector2(-35.+j*2.25,22.15))
		add(parking,p,Vector3(0,.15,0),Vector3(1.18,.03,3.27),PALE.darkened(.18))
	var exhibit:=point(metro,Vector2(-8.6,35.4))
	add(rows,exhibit,Vector3(0,.33,0),Vector3(10.1,.69,5.94),INK)
	add(trim,exhibit,Vector3(0,.77,0),Vector3(8.6,.22,4.81),OXIDE)
	# An original bare chassis study, not the player's inventory craft.
	add(trim,exhibit,Vector3(0,1.22,0),Vector3(6.2,.31,1.96),STEEL)
	for side:float in [-1.,1.]:
		add(trim,exhibit,Vector3(.32,1.26,side*1.48),Vector3(5.55,.54,.58),PANEL,Basis(Vector3.UP,side*.071))
		add(trim,exhibit,Vector3(1.93,1.56,side*1.40),Vector3(1.15,.46,.74),INK)
		add(trim,exhibit,Vector3(-1.90,1.18,side*1.37),Vector3(1.55,.44,.82),INK)
	for x:float in [-1.58,0.,1.58]:
		add(trim,exhibit,Vector3(x,1.37,0.),Vector3(.12,.17,3.18),DARK)
	var info:=exhibit+Vector3(0,.65,-3.12)
	add(rows,exhibit,Vector3(0,.61,-3.08),Vector3(5.8,.82,.27),DARK)
	lettering(host,"P07  /  PRE-SERIES LIFT FRAME",info+Vector3(0,.13,-.16),PI,.32)
	lettering(host,"HOLLOW CREEK SURPLUS PROGRAM",info+Vector3(0,-.12,-.16),PI,.22)
	surface(host,rows,"Forge visitor plaza and heritage plinth","masonry")
	surface(host,trim,"Forge visitor close fittings","metal",285.)
	surface(host,parking,"Forge visitor parking and walk markings","cast",205.)
	surface(host,emission,"Forge visitor marker lights","flat",185.,true)
	host.set_meta("forge_public_gallery",true)

static func gate(host:Node3D,metro:Node3D,far:bool,freight:bool)->void:
	var rows:Array=[]
	var marks:Array=[]
	var center:=FREIGHT_GATE if freight else VISITOR_GATE
	var o:=point(metro,center)
	var direction:=Vector3(1.,0.,0.)
	if freight: direction=Vector3(.88,0.,-.475).normalized()
	var b:=Basis(Vector3.UP.cross(direction),Vector3.UP,direction)
	var side:=b.x
	if freight:
		# The pylon is set back from the delivery bend and trailer sweep.
		B.add(rows,o+side*10.8+Vector3.UP*2.10,Vector3(3.97,4.16,.43),INK,b)
		B.add(marks,o+side*10.8+Vector3.UP*3.74,Vector3(4.07,.28,.54),OXIDE,b)
		if not far:
			lettering(host,"GATE 2",o+side*10.8+Vector3.UP*2.93-direction*.23,atan2(-direction.x,-direction.z),.62)
			lettering(host,"INBOUND FREIGHT",o+side*10.8+Vector3.UP*2.14-direction*.23,atan2(-direction.x,-direction.z),.37)
	else:
		for d:float in [-1.,1.]:
			B.add(rows,o+side*d*8.42+Vector3.UP*3.42,Vector3(.75,6.92,.79),DARK,b)
			if not far: solid_box(host,o,side*d*8.42+Vector3.UP*3.42,Vector3(.82,6.92,.82))
		B.add(rows,o+Vector3.UP*6.93,Vector3(17.80,1.03,.98),DARK,b)
		B.add(marks,o+Vector3.UP*7.47,Vector3(18.08,.19,1.04),OXIDE,b)
		if not far:
			lettering(host,"F O R G E   W O R K S   /   G A T E  1",o+Vector3.UP*6.95-direction*.52,-PI*.5,.66)
			var marker:=o-direction*8.0+side*11.65
			for x:float in [-2.68,2.68]:
				B.add(rows,marker+side*x+Vector3.UP*.88,Vector3(.12,1.79,.12),STEEL,b)
			B.add(rows,marker+Vector3.UP*1.63,Vector3(6.35,1.05,.18),DARK,b)
			B.add(marks,marker+Vector3.UP*2.18,Vector3(6.51,.15,.25),OXIDE,b)
			lettering(host,"VISITOR PARKING  ←",marker+Vector3.UP*1.86-direction*.102,-PI*.5,.38)
			lettering(host,"DELIVERIES VIA GATE 2",marker+Vector3.UP*1.51-direction*.102,-PI*.5,.25)
	surface(host,rows,"Forge freight gate" if freight else "Forge visitor gate gantry","metal")
	surface(host,marks,"Forge gate trim","cast")
	host.set_meta("forge_gate_2" if freight else "forge_gate_1",true)

static func hardstand(host:Node3D,metro:Node3D,bounds:Rect2,far:bool)->void:
	var pads: Array[Rect2]=[
		Rect2(-53.,-83.,221.,17.5),
		Rect2(-53.,-67.,50.,8.),
		Rect2(-49.,8.,43.,19.),
		Rect2(19.,49.,101.,11.),
		Rect2(-5.,58.,34.,8.7),
		Rect2(118.,46.8,53.,15.4),
	]
	var slab:Array=[]
	var fittings:Array=[]
	var paint:Array=[]
	var vents:Array=[]
	for i in pads.size():
		var rect:=pads[i]
		rect.position+=CENTER
		rect=rect.intersection(bounds)
		if not rect.has_area(): continue
		var q:=rect.get_center()
		var at:=point(metro,q-CENTER)
		add(slab,at,Vector3(0.,.022,0.),Vector3(rect.size.x,.025,rect.size.y),CONCRETE.darkened(.22 if i in [0,2] else .05))
		if far: continue
		var nx:=ceili(rect.size.x/7.)
		for j in range(1,nx):
			var p:=Vector2(rect.position.x+rect.size.x*j/nx,q.y)
			add(paint,point(metro,p-CENTER),Vector3(0,.040,0),Vector3(.027,.017,rect.size.y-.10),INK.lightened(.09))
		if rect.size.x>18. and rect.size.y>6.:
			var a:=Vector2(q.x,rect.position.y+2.7)
			for n in 7:
				var u:=a+Vector2((n-3.)*1.35,0.)
				add(paint,point(metro,u-CENTER),Vector3(0.,.047,0),Vector3(.37,.018,.12),YELLOW.darkened(.22))
			for n:int in [-1,1]:
				var u:=Vector2(q.x+n*rect.size.x*.28,rect.end.y-1.05)
				add(fittings,point(metro,u-CENTER),Vector3(0,.046,0),Vector3(.92,.035,.36),INK)
				for j in 6:
					add(fittings,point(metro,u-CENTER),Vector3((j-2.5)*.13,.065,0),Vector3(.045,.026,.38),STEEL)
	for j in 15:
		var p:=Vector2(-30.+j*13.5,92.)
		if not bounds.has_point(CENTER+p): continue
		var at:=point(metro,p)
		add(fittings,at,Vector3(0,1.08,0),Vector3(.16,2.18,.18),DARK)
		if j<14:
			add(fittings,at,Vector3(6.75,1.88,0),Vector3(13.54,.088,.10),STEEL)
			add(fittings,at,Vector3(6.75,.67,0),Vector3(13.54,.065,.072),STEEL)
			if not far:
				for k in 9:
					add(fittings,at,Vector3(.75+1.50*k,1.28,0),Vector3(.044,1.23,.040),STEEL)
	if bounds.has_point(CENTER+Vector2(147.,55.)):
		for j in 5:
			var o:=point(metro,Vector2(131.+8.2*j,55.))
			add(paint,o,Vector3(0.,.095,0.),Vector3(5.23,.04,7.64),INK)
			add(paint,o,Vector3(0.,.115,-3.44),Vector3(4.57,.03,.19),YELLOW)
			for s:float in [-1.,1.]:
				add(paint,o,Vector3(s*2.37,.12,0),Vector3(.13,.034,6.83),YELLOW)
			if not far:
				for n in 4:
					add(fittings,o,Vector3((n-1.5)*.89,.14,3.49),Vector3(.35,.058,.22),STEEL)
		if not far: lettering(host,"F04  /  CALIBRATION & ROLL-OUT",point(metro,Vector2(147.,59.5))+Vector3.UP*.97,PI,.38)
	for p:Vector2 in [Vector2(-48.,-77.),Vector2(-1.9,-77.),Vector2(88.,-77.),Vector2(166.,-76.),Vector2(173.,6.5)]:
		if not bounds.has_point(CENTER+p) or far: continue
		var o:=point(metro,p)
		add(fittings,o,Vector3(0,3.3,0),Vector3(.19,6.62,.20),DARK)
		add(fittings,o,Vector3(0,6.65,-.79),Vector3(.14,.16,1.72),STEEL)
		add(fittings,o,Vector3(0,6.61,-1.58),Vector3(.43,.17,.73),DARK)
		add(vents,o,Vector3(0,6.514,-1.58),Vector3(.39,.046,.66),PALE)
	surface(host,slab,"Forge concrete operating yards","masonry")
	surface(host,paint,"Forge hardstand seams, safety markings, and QA pads","cast",285.)
	surface(host,fittings,"Forge service details and perimeter","metal",318.)
	surface(host,vents,"Forge passive yard fixture lenses","flat",195.,true)

static func mount(host:Node3D,bounds:Rect2,metro:Node3D,far:=false)->void:
	if not PAD.grow(5.).intersects(bounds): return
	hardstand(host,metro,bounds,far)
	for spec:Array in HALLS:
		if bounds.has_point(CENTER+Vector2(spec[2])):
			hall(host,metro,spec,far)
			if spec[0]=="R01" and not far: freight_props(host,metro)
	if bounds.has_point(CENTER+GALLERY): visitor(host,metro,far)
	if bounds.has_point(CENTER+VISITOR_GATE): gate(host,metro,far,false)
	if bounds.has_point(CENTER+FREIGHT_GATE): gate(host,metro,far,true)
	for plan:Array in TRANSFER_PLANS:
		if bounds.has_point(CENTER+Vector2(plan[0]).lerp(plan[1],.5)): transfer(host,metro,plan,far)
