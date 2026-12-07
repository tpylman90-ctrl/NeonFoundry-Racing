extends RefCounted
## Unoccupied county monitoring station. All visual parts join the greenway's
## shared batches except the two nearby interpretive labels.
const B := preload("res://scripts/world/city_batch.gd")
const STEEL := Color("#3e4747")
const GALV := Color("#9caaa4")
const RUST := Color("#a65a3b")
const CREAM := Color("#ecdbb6")
const SHADE := Color("#70604b")
const GLASS := Color("#294550")

static func rod(rows:Array,a:Vector3,b:Vector3,w:float,c:Color)->void:
	var f:=a.direction_to(b)
	var side:=Vector3.UP.cross(f).normalized()
	if side.is_zero_approx():side=Vector3.RIGHT
	B.add(rows,a.lerp(b,.5),Vector3(w,w,a.distance_to(b)),c,Basis(side,f.cross(side),f))

static func label(host:Node3D,at:Vector3,b:Basis,text:String,size_:float)->void:
	var l:=Label3D.new()
	l.position=at
	l.rotation.y=atan2(-b.z.x,-b.z.z)
	l.text=text
	l.font_size=48
	l.pixel_size=size_
	l.modulate=CREAM
	l.outline_modulate=STEEL
	l.outline_size=4
	l.visibility_range_end=56.
	host.add_child(l)

static func surface(metro:Node3D,p:Vector3)->float:
	var q:=Vector2(p.x,p.z)
	var rect:=Rect2(Vector2(metro._key(q))*256.,Vector2.ONE*256.)
	return metro.visual_ground(q,rect)

static func mount(host:Node3D,metro:Node3D,data:Dictionary,shell:Array,close:Array,far:bool)->void:
	var floor_:PackedVector3Array=data.floor
	var a:=floor_[-2]
	# Timber side stringers stay visible from below on the raised sections.
	var widths:PackedFloat32Array=data.halfs
	var sides:Array=data.frames
	var step_:=3 if far else 1
	for i in range(step_,floor_.size(),step_):
		var left:Vector2=sides[i-step_]
		var right:Vector2=sides[i]
		for side in [-1.,1.]:
			var start:=floor_[i-step_]+Vector3(left.x*side,-.09,left.y*side)*widths[i-step_]
			var end:=floor_[i]+Vector3(right.x*side,-.09,right.y*side)*widths[i]
			rod(close,start,end,.17,SHADE)
		if not far and i%7==0:
			var edge:=Vector3(right.x,0,right.y)*widths[i]
			var high:=floor_[i]-Vector3.UP*.17-edge
			var low:=floor_[i]+edge
			low.y=surface(metro,low)+.20
			if high.y-low.y>.80:
				rod(close,low,high,.097,SHADE)
	var f:=floor_[-5].direction_to(floor_[-1])
	var b:=Basis(Vector3.UP,atan2(f.x,f.z))
	# Offset shade hood with visible purlins and wind-braced footings.
	for x in [-2.23,2.23]:
		for z in [-2.15,1.25]:
			var foot:=a+b*Vector3(x,0,z)
			foot.y=surface(metro,foot)-.12
			var top:=a+b*Vector3(x,2.90+z*.12,z)
			rod(shell,foot,top,.135,STEEL)
			B.add(shell,Vector3(foot.x,foot.y+.14,foot.z),Vector3(.50,.46,.50),CREAM,b)
			if not far:
				rod(close,top-Vector3.UP*.65,top+b.z*(-signf(z)*.67),.052,GALV)
				B.add(close,foot+Vector3.UP*.27,Vector3(.19,.057,.19),GALV,b)
	for z in [-2.3,-.51,1.48]:
		B.add(shell,a+b*Vector3(0,2.78+z*.12,z),Vector3(5.02,.095,.14),STEEL,b)
	var roof:=b*Basis(Vector3.RIGHT,-.119)
	B.add(shell,a+b*Vector3(0,2.94,-.45),Vector3(5.18,.095,4.46),RUST,roof)
	if not far:
		for i in 20:
			var x:=-2.45+i*.258
			B.add(close,a+b*Vector3(x,3.008,-.45),Vector3(.043,.043,4.45),RUST.lightened(.11),roof)
	# Place the equipment outside the walking line. Keep the deck terminus open.
	var end:=floor_[-1]
	B.add(shell,end+Vector3.UP*.83,Vector3(4.78,.16,.19),SHADE,b)
	if not far:
		for x in [-2.2,-1.1,0.,1.1,2.2]:
			B.add(close,end+b*Vector3(x,.43,0),Vector3(.088,.87,.11),STEEL,b)
		for x in [-1.65,1.65]:
			B.add(close,a+b*Vector3(x,.44,-1.08),Vector3(.51,.10,1.82),SHADE,b)
			for z in [-1.75,-.42]:
				B.add(close,a+b*Vector3(x,.21,z),Vector3(.12,.44,.17),STEEL,b)
		var kiosk:=end+b*Vector3(-1.37,.93,-.31)
		B.add(close,kiosk+Vector3.DOWN*.39,Vector3(.10,.96,.12),STEEL,b)
		B.add(close,kiosk+Vector3.UP*.08,Vector3(1.52,.56,.10),CREAM,b)
		B.add(close,kiosk+b*Vector3(0,.08,-.057),Vector3(1.44,.48,.025),STEEL,b)
		label(host,kiosk+b*Vector3(0,.09,-.077),b,"COPPER BASIN\nWIND & SEDIMENT STUDY",.00268)
		label(host,a+b*Vector3(0,2.62,-2.43),b,"COPPER BASIN  /  WIND STATION",.0051)

	var station:=a+b*Vector3(7.5,0,-1.3)
	station.y=surface(metro,station)
	B.add(shell,station+Vector3.UP*.07,Vector3(3.10,.21,2.60),CREAM,b)
	B.add(shell,station+b*Vector3(-.65,.84,0),Vector3(.82,1.49,.65),GALV,b)
	B.add(shell,station+b*Vector3(-.65,1.62,0),Vector3(.89,.13,.73),STEEL,b)
	var mast:=station+b*Vector3(.47,.13,.37)
	var top:=mast+Vector3.UP*6.13
	rod(shell,mast,top,.095,GALV)
	rod(shell,top-Vector3.UP*.75,top+b.x*1.26-Vector3.UP*.75,.058,GALV)
	var sensor:=top+b.x*1.18-Vector3.UP*.73
	for i in 3:
		var spin:=b*Basis(Vector3.UP,TAU*i/3.)
		rod(shell,sensor+Vector3.UP*.21,sensor+Vector3.UP*.21+spin.x*.26,.027,GALV)
		B.add(shell,sensor+Vector3.UP*.21+spin.x*.26,Vector3(.115,.09,.145),STEEL,spin)
	var solar:=b*Basis(Vector3.RIGHT,-.49)
	var panel:=mast+b*Vector3(.40,1.83,-.86)
	B.add(shell,panel,Vector3(1.53,.075,.91),GALV,solar)
	if not far:
		for x in range(8):
			for y in range(4):
				B.add(close,panel+solar*Vector3(-.65+x*.186,.042,-.34+y*.224),Vector3(.170,.012,.198),GLASS.lightened(float((x+3*y)%5)*.032),solar)
		B.add(close,station+b*Vector3(-.65,.85,-.344),Vector3(.65,1.24,.048),Color("#b8b8a7"),b)
		B.add(close,station+b*Vector3(-.38,.92,-.376),Vector3(.068,.17,.05),STEEL,b)
		for i in range(7):
			B.add(close,station+b*Vector3(-.66,1.26-i*.045,-.377),Vector3(.39,.015,.025),STEEL,b)
		# Two removable sand traps sit downwind of the station on separate contours.
		for i in 3:
			var q:=station+b*Vector3(3.35+i*2.29,0,-3.1+.53*i)
			q.y=surface(metro,q)
			rod(close,q,q+Vector3.UP*.97,.054,GALV)
			B.add(close,q+Vector3.UP*.89,Vector3(.18,.33,.21),GALV,b)
			B.add(close,q+b*Vector3(0,1.045,-.113),Vector3(.12,.09,.03),STEEL,b)
	host.set_meta("copper_station",true)
