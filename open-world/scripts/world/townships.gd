extends RefCounted
## Original neighborhood scenes. The published plans inform land use, not copied meshes.
const B := preload("res://scripts/world/city_batch.gd")
const TREE := preload("res://scripts/world/landscape_assets.gd")

const SITES := {
	"West Hollow Cottages": [Vector2(-4246,2474),"West Hollow County Lane","cottages",Vector2(27,26),"WH"],
	"West Hollow Elementary": [Vector2(-4265,2694),"West Hollow County Lane","school",Vector2(38,34),"WE"],
	"Prairie Ridge Farm": [Vector2(-3847,3489),"Prairie Market Road","farm",Vector2(32,28),"PF"],
	"Stockyard Cable Works": [Vector2(-4025,1918),"South Yard Service Loop","factory",Vector2(39,34),"CW"],
	"Rail Belt Stores": [Vector2(-4055,2369),"Rail Belt Arterial","shops",Vector2(34,24),"RS"],
	"Mill Creek Square": [Vector2(124,4044),"Mill Creek Village Lane","square",Vector2(30,28),"MS"],
	"Mill Creek School": [Vector2(307,4042),"Mill Creek Village Lane","campus",Vector2(36,30),"MC"],
}
const STONE := Color("#b0a396")
const ASPHALT := Color("#615f59")
const MORTAR := Color("#b9a996")
const DARK := Color("#3b4546")
const WINDOW := Color("#466267")
const LIGHT := Color("#e0d1b0")
const WOOD := Color("#8e7257")
const GRASS := Color("#859061")
const BRICK := Color("#986952")
const BLUE := Color("#527b86")
const RED := Color("#ae7054")
const YELLOW := Color("#c3a15b")

static func reserve(center: Vector2)->Rect2:
	return Rect2(center-Vector2.ONE*49,Vector2.ONE*98)

static func flat(v: Vector3)->Vector2:
	return Vector2(v.x,v.z)

static func height(c: Dictionary, q:Vector2)->float:
	var h:float=c.metro.land_source.ground_y(q)-.12
	if c.far: return h
	return c.metro.visual_ground(q,Rect2(Vector2(c.metro._key(q))*256.,Vector2.ONE*256.))

static func point(c:Dictionary,x:float,z:float)->Vector3:
	var q:=flat(c.b*Vector3(x,0,z))+Vector2(c.at)
	return Vector3(q.x,height(c,q),q.y)

static func box(c:Dictionary, buffer:String,p:Vector3, offset:Vector3, dims:Vector3,color:Color,roll:=0.)->void:
	var basis:Basis=c.b
	B.add(c[buffer],p+basis*offset,dims,color,basis*Basis(Vector3.BACK,roll))


static func beam(c:Dictionary,buffer:String,a:Vector3,b:Vector3,w:float,h:float,tint:Color)->void:
	var axis:=a.direction_to(b)
	var side:=Vector3.UP.cross(axis).normalized()
	if side.length_squared()<.5: side=Vector3.RIGHT
	B.add(c[buffer],a.lerp(b,.5),Vector3(w,h,a.distance_to(b)),tint,Basis(side,axis.cross(side),axis))

static func line(c:Dictionary, a:Vector2, b:Vector2, width:float, tint:Color, buffer:="ground")->void:
	var length:=a.distance_to(b)
	var n:=maxi(1,ceili(length/(5. if c.far else 2.4)))
	for j in n:
		var q:=a.lerp(b,float(j)/n)
		var r:=a.lerp(b,float(j+1)/n)
		var from:=point(c,q.x,q.y)
		var end:=point(c,r.x,r.y)
		if c.metro.clearance(flat(from))<.2 or c.metro.clearance(flat(end))<.2: continue
		beam(c,buffer,from+Vector3.UP*.12,end+Vector3.UP*.12,width,.20,tint)

static func label(c:Dictionary,p:Vector3,value:String,scale_:float=.011)->void:
	if c.far: return
	var n:=Label3D.new()
	n.text=value
	n.position=p
	n.rotation.y=(c.b as Basis).get_euler().y
	n.font_size=48
	n.pixel_size=scale_
	n.modulate=LIGHT
	n.outline_size=4
	n.outline_modulate=DARK
	n.visibility_range_end=94.
	c.host.add_child(n)

static func tree(c:Dictionary,p:Vector3,kind:String,scale_:float,angle:float,tint:Color=Color.WHITE)->void:
	if c.metro.clearance(flat(p)) < 2.3: return
	if c.far:
		if kind.begins_with("oak") or kind.begins_with("pine"):
			box(c,"plants_proxy",p,Vector3.UP*(scale_*3.7),Vector3(3.8,3.9,3.4)*scale_,Color("#667347"))
		return
	if not c.plants.has(kind): c.plants[kind]=[]
	c.plants[kind].append([Transform3D(Basis(Vector3.UP,angle).scaled_local(Vector3.ONE*scale_),p),tint])

static func building(c:Dictionary,x:float,z:float,w:float,d:float,h:float,skin:Color,roof:Color,style:String)->Vector3:
	var p:=point(c,x,z)
	var base:=p.y
	var under:=p.y
	for side in [-1.,1.]:
		for end in [-1.,1.]:
			var corner:=point(c,x+side*w*.50,z+end*d*.50)
			under=minf(under,corner.y)
			base=maxf(base,corner.y)
	var foundation:=base-under+.41
	p.y=base+.08
	box(c,"walls",p,Vector3(0,-foundation*.5,0),Vector3(w+.22,foundation,d+.22),STONE.darkened(.10))
	box(c,"walls",p,Vector3(0,h*.50,0),Vector3(w,h,d),skin)
	if style=="gable" or style=="saw":
		var angle:=.34 if style=="gable" else .24
		for s in [-1.,1.]:
			box(c,"roof",p,Vector3(s*w*.263,h+w*.087,0),Vector3(w*.56/cos(angle),.25,d+.86),roof,-s*angle)
		box(c,"roof",p,Vector3(0,h+w*.163,0),Vector3(.26,.21,d+.9),roof.lightened(.17))
		# Close both triangular ends so they read as solid buildings on a low flyby.
		for s in [-1.,1.]:
			for i in range(1,9):
				var row_w:=w*(1.-i/9.)
				box(c,"walls",p,Vector3(0,h+w*.170*(i-.51)/9.,s*(d*.5-.055)),Vector3(row_w,w*.0225,.21),skin.darkened(.11))
	else:
		box(c,"roof",p,Vector3(0,h+.12,0),Vector3(w+.34,.26,d+.32),roof)
		for side in [-1.,1.]:
			box(c,"walls",p,Vector3(0,h+.31,side*d*.487),Vector3(w+.37,.62,.22),skin.darkened(.13))
			box(c,"walls",p,Vector3(side*w*.49,h+.31,0),Vector3(.23,.62,d),skin.darkened(.13))
	if not c.far:
		B.solid(c.body,p+Vector3.UP*(h*.5-foundation*.5),Vector3(w,h+foundation,d),c.b)
		for s in [-1.,1.]:
			var ns:=maxi(2,floori(w/3.7))
			for i in ns:
				var X:float=(float(i)+.5)*w/ns-w*.5
				if style=="shop" and s>0.: continue
				if s>0. and absf(X)<1.3 and (style=="school" or style=="gable"): continue
				var sill:=h*.37+(.58 if s<0. else 0.)
				var span:=minf(1.63,w/ns*.64)
				box(c,"glass",p,Vector3(X,sill+.56,s*(d*.5+.028)),Vector3(span,1.11,.088),WINDOW.lightened(i%3*.077))
				box(c,"trim",p,Vector3(X,sill,s*(d*.5+.10)),Vector3(span+.19,.105,.21),LIGHT)
				box(c,"trim",p,Vector3(X,sill+.56,s*(d*.5+.087)),Vector3(.06,1.10,.067),DARK)
			for i in range(1,4):
				var Z:=d*(i/4.-.5)
				box(c,"glass",p,Vector3(s*(w*.5+.054),h*.58,Z),Vector3(.10,1.15,1.24),WINDOW)
		box(c,"trim",p,Vector3(-w*.22,.52,-d*.50-.35),Vector3(.86,.92,.60),DARK.lightened(.23))
		box(c,"trim",p,Vector3(w*.34,h-.12,-d*.50-.14),Vector3(.098,h*.45,.095),DARK)
	return p

static func bench(c:Dictionary,x:float,z:float,tint:=WOOD)->void:
	if c.far: return
	var p:=point(c,x,z)
	for i in 4:
		box(c,"trim",p,Vector3(0,.45,-.22+i*.14),Vector3(2.06,.067,.111),tint)
	for side in [-1.,1.]:
		box(c,"trim",p,Vector3(side*.78,.23,0),Vector3(.12,.5,.58),DARK)
		box(c,"trim",p,Vector3(side*.78,.71,-.24),Vector3(.096,.74,.092),DARK)
	for i in 3:
		box(c,"trim",p,Vector3(0,.66+i*.122,-.245),Vector3(2.06,.10,.08),tint)

static func fence(c:Dictionary,a:Vector2,b:Vector2,follow:=true,tint:=WOOD)->void:
	var n:=maxi(2,ceili(a.distance_to(b)/2.95))
	var previous:=point(c,a.x,a.y)
	for i in range(n+1):
		var q:=a.lerp(b,float(i)/n)
		var p:=point(c,q.x,q.y)
		if c.metro.clearance(flat(p))<2.2: continue
		if not c.far: box(c,"trim",p,Vector3(0,.52,0),Vector3(.14,1.05,.14),tint.darkened(.12))
		if i>0 and previous.distance_to(p)<4.5:
			beam(c,"trim",previous+Vector3.UP*.78,p+Vector3.UP*.78,.093,.12,tint)
			if follow and not c.far: beam(c,"trim",previous+Vector3.UP*.43,p+Vector3.UP*.43,.076,.082,tint)
		previous=p

static func cottage(c:Dictionary,x:float,z:float,i:int)->void:
	var roof_palette:=[Color("#68706d"),Color("#635752"),Color("#735445"),Color("#547079")]
	var siding:=[Color("#d0bca0"),Color("#8f9f95"),Color("#bf9f7d"),Color("#a5b1ae")]
	var w:=8.1+(i%3)*.87
	var d:=7.8+(i%2)*1.32
	var h:=3.12+(i%3)*.31
	var p:=building(c,x,z,w,d,h,siding[i%4],roof_palette[i%4],"gable")
	var deck_z:=d*.50+1.12
	box(c,"roof",p,Vector3(0,h*.84,deck_z),Vector3(w*.68,.18,2.39),roof_palette[i%4])
	var step:=point(c,x,z+deck_z+1.54)
	var porch_rise:=maxf(.22,p.y-step.y+.14)
	box(c,"walls",p,Vector3(0,.01,deck_z),Vector3(w*.59,.30,2.22),WOOD)
	for j in 3:
		var lift:float=porch_rise*(j+1)/3.
		box(c,"trim",step,Vector3(0,lift*.5,j*-.30),Vector3(1.89,lift,.36),STONE)
	if not c.far:
		box(c,"trim",p,Vector3(0,1.09,d*.50+.11),Vector3(1.01,2.19,.15),roof_palette[i%4])
		for j in [-1.,1.]:
			box(c,"trim",p,Vector3(j*w*.28,h*.408,deck_z+.95),Vector3(.14,h*.81,.14),LIGHT)
		box(c,"trim",p,Vector3(-w*.27,h+.53,-1.64),Vector3(.58,1.46,.48),BRICK.darkened(.18))
	line(c,Vector2(x+3.0,z+d*.5+2.0),Vector2(x+3.0,z+13.),2.85,STONE)
	fence(c,Vector2(x-w*.51,z-d*.5),Vector2(x-w*.51,z+4.),true,WOOD.lightened(i*.06))
	tree(c,point(c,x+w*.66,z+3.5),"oak_split",.64+i*.03,i+.27)
	tree(c,point(c,x-w*.57,z+5.8),"juniper",.49+i*.025,i*1.16)

static func shops(c:Dictionary,z:float,compact:=false)->void:
	var signs:=["CO-OP GROCER","BICYCLE & MEND","BAKERY","POST & PARCEL"] if not compact else ["SHIFT COFFEE","RAIL BELT SUPPLY","WORKWEAR"]
	var palette:=[Color("#995e4d"),Color("#bf9b70"),Color("#927869"),Color("#b38b71")]
	for i in signs.size():
		var x:=(i-(signs.size()-1)*.5)*9.7
		var h:=5.18+(i%3)*.61
		var d:=9.5+(i%2)*.88
		var p:=building(c,x,z,9.38,d,h,palette[i],DARK,"shop")
		box(c,"roof",p,Vector3(0,2.81,d*.5+1.05),Vector3(9.02,.20,2.21),[BLUE,RED,DARK,YELLOW][i])
		if c.far: continue
		for b in 10:
			box(c,"trim",p,Vector3(-3.95+b*.875,2.70,d*.5+2.08),Vector3(.38,.19,.11),LIGHT.darkened(i*.08))
		for X in [-2.70,2.37]:
			box(c,"glass",p,Vector3(X,1.48,d*.5+.060),Vector3(2.89,1.94,.13),WINDOW.darkened(.09))
			box(c,"trim",p,Vector3(X,.54,d*.5+.144),Vector3(3.04,.113,.23),LIGHT)
			box(c,"trim",p,Vector3(X,1.51,d*.5+.134),Vector3(.085,1.91,.07),DARK)
		box(c,"trim",p,Vector3(-.4,1.12,d*.5+.11),Vector3(.97,2.23,.13),DARK)
		box(c,"trim",p,Vector3(0,3.52,d*.5+.098),Vector3(7.94,.77,.14),DARK)
		label(c,p+(c.b as Basis)*Vector3(0,3.51,d*.5+.196),signs[i],.010)
		box(c,"trim",p,Vector3(3.71,.50,d*.5+1.4),Vector3(.54,.99,.52),DARK.lightened(.31))
		bench(c,x-2.65,z+8.2)
	line(c,Vector2(-20,z+7.4),Vector2(20,z+7.4),3.9,STONE)

static func fountain(c:Dictionary,x:float,z:float)->void:
	var p:=point(c,x,z)
	var rim:=2.35
	for i in 16:
		var a:=TAU*i/16.
		var next:=TAU*(i+1)/16.
		var q:=p+Vector3(sin(a)*rim,.42,cos(a)*rim)
		var r:=p+Vector3(sin(next)*rim,.42,cos(next)*rim)
		beam(c,"walls",q,r,.35,.52,STONE.darkened(.14))
		if not c.far: beam(c,"trim",q+Vector3.UP*.30,r+Vector3.UP*.30,.44,.131,STONE)
	var water:=CylinderMesh.new()
	water.top_radius=2.25
	water.bottom_radius=2.25
	water.height=.048
	water.radial_segments=16
	water.rings=0
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("#648d91")
	mat.roughness=.21
	mat.metallic=.21
	water.material=mat
	var node:=MeshInstance3D.new()
	node.name="Fountain still water"
	node.mesh=water
	node.position=p+Vector3.UP*.56
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.host.add_child(node)
	box(c,"walls",p,Vector3.UP*.63,Vector3(.91,1.25,.91),STONE)
	box(c,"trim",p,Vector3.UP*1.38,Vector3(1.24,.29,1.24),STONE.lightened(.18))
	if not c.far:
		var arc:=p+Vector3.UP*1.53
		for i in 5:
			var dir:Basis=Basis(Vector3.UP,i*TAU/5.)
			var previous:=arc
			for j in range(1,7):
				var t:=j/6.
				var q:=arc+dir*Vector3(0,1.2*sin(t*PI*.98)-.91*t,2.12*t)
				beam(c,"glass",previous,q,.036,.044,Color("#c1e3e2"))
				previous=q
		B.solid(c.body,p+Vector3.UP*.37,Vector3(4.55,.73,4.55),c.b)

static func playground(c:Dictionary,x:float,z:float)->void:
	for i in 5:
		line(c,Vector2(x-4.0+i*2.1,z-4.5),Vector2(x-4.0+i*2.1,z+4.5),2.15,Color("#8d745e"))
	var p:=point(c,x-1.25,z)
	box(c,"roof",p,Vector3(0,3.53,0),Vector3(2.75,.23,2.81),BLUE)
	box(c,"trim",p,Vector3(0,1.87,0),Vector3(2.36,.21,2.51),YELLOW)
	for i in [-.99,.99]:
		for j in [-1.,1.]:
			box(c,"trim",p,Vector3(i,1.79,j),Vector3(.105,3.53,.103),RED)
	var b:Basis=c.b
	var pad:=point(c,x-1.25,z+4.2)
	beam(c,"trim",p+b*Vector3(0,1.98,1.11),pad+Vector3.UP*.18,.82,.14,YELLOW)
	var swing:=point(c,x+3.55,z+.13)
	beam(c,"trim",swing+b*Vector3(-1.17,2.93,0),swing+b*Vector3(1.17,2.93,0),.097,.10,BLUE)
	for side in [-1.,1.]:
		for other in [-1.,1.]:
			beam(c,"trim",swing+b*Vector3(side*1.2,2.92,0),swing+b*Vector3(side*1.44,0,other*.94),.075,.089,BLUE)
			beam(c,"trim",swing+b*Vector3(side*.66+other*.22,2.88,0),swing+b*Vector3(side*.69+other*.22,.72,.12),.025,.025,DARK)
		box(c,"trim",swing,Vector3(side*.68,.69,.12),Vector3(.53,.09,.27),RED)
	for i in 5:
		box(c,"trim",p,Vector3(0,.33+i*.34,-1.38),Vector3(.62,.10,.22),BLUE)
	if not c.far:
		B.solid(c.body,p+Vector3.UP*.88,Vector3(2.0,1.74,2.),c.b)
		bench(c,x-3.,z+6.75)

static func school(c:Dictionary,campus:bool)->void:
	var body:=building(c,0,-8.,28.4,12.8,5.42,Color("#a87861") if campus else BRICK,DARK,"school")
	var wing:=building(c,-18.3,-7.2,10.4,19.6,5.1,Color("#bfad90") if campus else MORTAR,BLUE,"gable")
	var gym:=building(c,17.3,-12.2,10.6,17.2,6.38,Color("#a3967f"),DARK,"saw")
	box(c,"roof",body,Vector3(0,3.55,8.15),Vector3(8.85,.34,4.88),BLUE)
	for side in [-1.,1.]:
		box(c,"trim",body,Vector3(side*3.85,1.72,10.12),Vector3(.29,3.53,.27),STONE)
		box(c,"glass",body,Vector3(side*.90,1.53,6.51),Vector3(1.54,2.92,.135),DARK)
		box(c,"trim",body,Vector3(side*.90,1.50,6.625),Vector3(.06,.61,.13),LIGHT)
	label(c,body+(c.b as Basis)*Vector3(0,4.65,6.56),"MILL CREEK SCHOOL" if campus else "WEST HOLLOW ELEMENTARY",.017)
	label(c,wing+(c.b as Basis)*Vector3(0,3.85,9.91),"LIBRARY" if campus else "ARTS WING")
	label(c,gym+(c.b as Basis)*Vector3(0,4.82,8.72),"FIELD HOUSE")
	for x in [-15.,15.]:
		box(c,"trim",point(c,x,3.0),Vector3.UP*.78,Vector3(.13,1.56,.133),DARK)
	line(c,Vector2(-24,4.7),Vector2(23,4.7),3.10,STONE)
	line(c,Vector2(0,5.0),Vector2(0,13.0),3.65,LIGHT)
	for x in [-15.,15.]:
		line(c,Vector2(x,7.0),Vector2(x,17.0),2.25,STONE)
	for edge in [-5.3,5.3]:
		line(c,Vector2(edge,12.6),Vector2(edge,24.5),.132,YELLOW,"trim")
	if not c.far:
		for i in 6:
			line(c,Vector2(-2.7+i*1.05,13.4),Vector2(-2.7+i*1.05,16.7),.39,LIGHT,"trim")
		label(c,point(c,-8.,13.)+Vector3.UP*2.2,"SCHOOL • DROP-OFF",.008)
		var bus:=point(c,-14.0,8.0)
		box(c,"trim",bus,Vector3.UP*.98,Vector3(3.10,1.96,6.64),YELLOW)
		box(c,"trim",bus,Vector3.UP*2.04,Vector3(3.12,.20,6.21),YELLOW.lightened(.21))
		box(c,"glass",bus,Vector3(0,1.56,3.34),Vector3(2.50,.74,.09),WINDOW)
		for i in 5:
			for s in [-1.,1.]:
				box(c,"glass",bus,Vector3(s*1.57,1.62,-2.31+i*1.08),Vector3(.07,.63,.81),WINDOW)
	playground(c,19.0,14.8)
	fence(c,Vector2(12.1,21.0),Vector2(25.4,21.0),true,BLUE)
	fence(c,Vector2(25.4,21.0),Vector2(25.4,7.0),true,BLUE)
	for j in 4:
		tree(c,point(c,-24.2+j*4.5,17.9),"oak_split",.57+j*.08,j)
	for j in 5:
		tree(c,point(c,-12.4+j*6.2,3.0),"juniper",.47+j*.05,j)

static func fields(c:Dictionary)->void:
	var barn:=building(c,-6.0,-5.0,14.7,13.8,6.04,Color("#9d644d"),DARK,"gable")
	box(c,"trim",barn,Vector3(0,2.03,6.98),Vector3(5.66,4.03,.20),DARK)
	box(c,"trim",barn,Vector3(0,3.57,7.10),Vector3(5.89,.27,.18),LIGHT)
	building(c,12.,-5.2,10.,8.2,3.28,Color("#bcb092"),Color("#777063"),"gable")
	label(c,barn+(c.b as Basis)*Vector3(0,5.28,7.02),"PRAIRIE RIDGE CO-OP",.014)
	for k in 2:
		var p:=point(c,-17.1-k*5.25,-10.-k*1.8)
		for i in 8:
			var a:=i*TAU/8.
			var next:=(i+1)*TAU/8.
			var pt:=p+Vector3(sin(a)*2.15,3.14,cos(a)*2.15)
			var other:=p+Vector3(sin(next)*2.15,3.14,cos(next)*2.15)
			beam(c,"walls",pt,other,.40,6.55,STONE.darkened(i*.014))
			beam(c,"roof",pt+Vector3.UP*3.3,p+Vector3.UP*7.25,.12,.11,DARK)
		box(c,"roof",p,Vector3.UP*6.74,Vector3(2.88,.67,2.88),STONE)
	for i in 13:
		var x:=6.+i*2.42
		var row_end:=-18.0-float(i%4)*.83
		line(c,Vector2(x,row_end),Vector2(x,-36.9),1.73,Color("#887151").lerp(Color("#a38755"),i%4*.15))
		for j in range(0,7,2 if c.far else 1):
			var q:=point(c,x,row_end-j*2.38)
			if c.metro.clearance(flat(q))<4.: continue
			box(c,"trim",q,Vector3.UP*.28,Vector3(.82,.60,1.92),Color("#999150").lerp(GRASS,i%3*.14))
	fence(c,Vector2(3.7,-15.1),Vector2(34.1,-15.1),true,WOOD)
	fence(c,Vector2(34.1,-15.1),Vector2(34.1,-37.0),true,WOOD)
	for i in 7:
		var q:=point(c,-14.0+(i%4)*2.42,9.67-float(i/4)*2.25)
		box(c,"trim",q,Vector3.UP*.34,Vector3(1.84,.77,1.06),Color("#b1975e"))
	tree(c,point(c,21.5,12.8),"oak_full",.85,1.5)

static func factory(c:Dictionary)->void:
	var weld:=building(c,-14.,-9.,23.0,21.,9.2,Color("#887c6b"),DARK,"saw")
	var freight:=building(c,12.4,-13.1,24.0,15.2,6.74,Color("#808f8d"),Color("#536461"),"flat")
	var utility:=building(c,27.9,-5.0,5.7,7.6,3.96,Color("#a79c87"),DARK,"flat")
	for j in 4:
		var x:=8.2+j*3.45
		box(c,"roof",freight,Vector3(x-12.4,3.65,9.23),Vector3(3.29,.28,3.27),STONE)
		box(c,"glass",freight,Vector3(x-12.4,1.72,7.75),Vector3(2.81,3.38,.14),DARK)
		if not c.far:
			for i in 11:
				box(c,"trim",freight,Vector3(x-12.4,.37+i*.268,7.841),Vector3(2.55,.078,.08),Color("#7e8682"))
			for s in [-1.,1.]:
				box(c,"trim",freight,Vector3(x-12.4+s*1.47,.23,8.06),Vector3(.24,.58,.30),YELLOW)
	for i in 4:
		box(c,"roof",weld,Vector3(-8.+i*5.2,12.03+(i%2)*.62,-2.5),Vector3(2.22,3.83,3.01),DARK.lightened(.23))
		box(c,"roof",weld,Vector3(-8.+i*5.2,14.03+(i%2)*.62,-2.5),Vector3(2.51,.31,3.28),STONE.darkened(.27))
		box(c,"glass",weld,Vector3(-8.+i*5.2,6.75,10.63),Vector3(4.46,.72,.19),WINDOW)
		if not c.far:
			for j in 6:
				box(c,"trim",weld,Vector3(-10.+i*5.2+j*.70,6.76,10.76),Vector3(.068,.73,.09),DARK)
	label(c,weld+(c.b as Basis)*Vector3(0,8.09,10.68),"STOCKYARD CABLE WORKS",.019)
	label(c,utility+(c.b as Basis)*Vector3(0,3.35,3.9),"PUMP HOUSE",.010)
	for j in 9:
		line(c,Vector2(-24.+j*4.52,8.0),Vector2(-24.+j*4.52,17.0),4.55,ASPHALT)
	line(c,Vector2(0.,14.),Vector2(0.,24.),6.36,ASPHALT)
	for i in 5:
		var u:=5.2+i*4.5
		line(c,Vector2(u,-2.45),Vector2(u,8.05),4.5,ASPHALT)
		if not c.far:
			line(c,Vector2(u-2.25,-2.22),Vector2(u-2.25,6.8),.129,YELLOW,"trim")
	for i in 6:
		var at:=point(c,-21.+(i%3)*4.3,11.0+float(i/3)*4.)
		freight_reel(c,at,1.10+float(i%2)*.19)
	fence(c,Vector2(-26.6,18.4),Vector2(-5.3,18.4),false,DARK)
	fence(c,Vector2(7.2,18.4),Vector2(30.0,18.4),false,DARK)

static func freight_reel(c:Dictionary,p:Vector3,r:float)->void:
	var b:Basis=c.b
	for i in 8:
		var a:=i*TAU/8.
		var two:=(i+1)*TAU/8.
		for s in [-1.,1.]:
			beam(c,"trim",p+b*Vector3(s*.44,sin(a)*r+r,cos(a)*r),p+b*Vector3(s*.44,sin(two)*r+r,cos(two)*r),.13,.17,WOOD)
		box(c,"trim",p,Vector3(0,sin(a)*r*.72+r,cos(a)*r*.72),Vector3(.84,.28,.27),DARK)

static func green(c:Dictionary)->void:
	fountain(c,0,7.1)
	for x in [-6.,6.]:
		line(c,Vector2(x,-.6),Vector2(x,14.1),3.55,STONE)
		bench(c,x*1.13,9.4)
		bench(c,x*1.13,3.7)
		tree(c,point(c,x*1.66,8.9),"oak_full",1.07,x)
		tree(c,point(c,x*1.74,3.8),"oak_split",.8,x*.71)
		for z in [0.6,2.8,11.1,13.4]:
			tree(c,point(c,x*1.88,z),"juniper",.47+absf(z-5.)*.012,z)
	for z in [-.6,14.1]:
		line(c,Vector2(-7.7,z),Vector2(8.2,z),3.15,STONE)
	for x in [-6.,6.]:
		line(c,Vector2(x,-.25),Vector2(x,-5.65),3.48,STONE)
	line(c,Vector2(7.3,14.1),Vector2(17.1,14.1),2.02,STONE)
	playground(c,17.0,8.9)
	fence(c,Vector2(12.0,2.8),Vector2(22.1,2.8),true,BLUE)
	fence(c,Vector2(22.1,2.8),Vector2(22.1,15.7),true,BLUE)
	for j in 4:
		var p:=point(c,-22.0,1.7+j*3.70)
		if c.far: continue
		box(c,"trim",p,Vector3.UP*.52,Vector3(.54,.97,.49),DARK.lightened(.21))
		box(c,"trim",p,Vector3.UP*1.08,Vector3(.60,.17,.55),BRICK)

static func mount(host:Node3D,metro:Node3D,lane:Dictionary,far:=false)->void:
	var row: Array = SITES[lane.name]
	var p: Vector2 = row[0]
	var line_: PackedVector2Array = lane.line
	var end: Vector2 = line_[-1]
	var direction:=p.direction_to(end)
	var basis:=Basis(Vector3.UP,atan2(direction.x,direction.y))
	var body:StaticBody3D
	if not far:
		body=StaticBody3D.new()
		body.name="Town buildings"
		host.add_child(body)
	var context:={"host":host,"metro":metro,"at":p,"b":basis,"body":body,"far":far,"ground":[],"walls":[],"roof":[],"trim":[],"glass":[],"plants_proxy":[],"plants":{}}
	var bay_z:=p.distance_to(end)
	var exit:=Vector2(0,bay_z)
	# Every site has a drive-through entrance apron and connected footpath.
	line(context,exit+Vector2(0,2.1),Vector2(0,9.),6.1,ASPHALT)
	line(context,exit+Vector2(3.71,.8),Vector2(3.71,7.4),1.52,STONE)
	var wide:=7.4 if row[2] in ["factory","school","campus"] else 5.5
	line(context,exit+Vector2(-wide,-.4),exit+Vector2(wide,-.4),5.5,ASPHALT)
	if not far:
		for i in range(-2,3):
			line(context,exit+Vector2(i*2.87,-2.9),exit+Vector2(i*2.87,1.7),.088,LIGHT,"trim")
		var board:=point(context,-5.0,bay_z-4.25)
		if metro.clearance(flat(board))>2.5:
			box(context,"trim",board,Vector3.UP*1.12,Vector3(2.82,.79,.16),DARK)
			for x in [-1.17,1.17]:
				box(context,"trim",board,Vector3(x,.47,0),Vector3(.105,1.07,.101),WOOD)
			label(context,board+basis*Vector3(0,1.14,.092),lane.name.to_upper(),.0055)
	match row[2]:
		"cottages":
			for i in 4: cottage(context,-20.0+i*13.2,-4.+float(i%2)*2.0,i)
			for i in 3: cottage(context,-14.0+i*13.7,-25.+float(i%2)*2.7,i+3)
			line(context,Vector2(-25.,10.0),Vector2(25.,10.0),4.5,ASPHALT)
			line(context,Vector2(27.,10.0),Vector2(27.,-14.0),4.44,ASPHALT)
			line(context,Vector2(27.,-14.0),Vector2(-18.,-14.0),4.45,ASPHALT)
			fence(context,Vector2(-25.4,-31.8),Vector2(23.4,-31.8))
			for i in 8:
				tree(context,point(context,-24.+i*6.9,-35.+sin(i*1.5)*1.58),"oak_split",.73+(i%3)*.16,i)
				tree(context,point(context,-25.2+i*5.4,13.+cos(i*1.3)*1.1),"juniper",.57+(i%3)*.10,i)
		"school": school(context,false)
		"campus": school(context,true)
		"farm": fields(context)
		"factory": factory(context)
		"shops":
			shops(context,-6.,true)
			fence(context,Vector2(-18.6,-13.4),Vector2(17.6,-13.4),false,DARK)
			for i in 5:
				tree(context,point(context,-13.7+i*6.6,4.95),"oak_split",.56+i*.06,i)
		"square":
			shops(context,-12.5)
			green(context)
	var suffix: String=" - "+lane.name
	B.build(host,context.ground,"Town surfaces"+suffix,false,"cast")
	B.build(host,context.walls,"Town buildings"+suffix,false,"masonry")
	B.build(host,context.roof,"Town roofs"+suffix,false,"metal")
	B.build(host,context.trim,"Town fixtures"+suffix,false,"flat")
	B.build(host,context.glass,"Town opaque glazing"+suffix,false,"architectural_glass")
	if far:
		B.build(host,context.plants_proxy,"Town distant habitat"+suffix,false,"flat")
		return
	TREE.mount(host,context.plants,true)
	var details:int=context.trim.size()+context.glass.size()
	host.set_meta("township_name",lane.name)
	host.set_meta("township_details",details)
	host.set_meta("township_bay",end)
