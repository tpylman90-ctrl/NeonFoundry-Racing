extends SceneTree
const CITY:=preload("res://scripts/world/practice_world.gd")
const P:=preload("res://scripts/world/metro_plan.gd")
const FORGE:=preload("res://scripts/world/forge_sites.gd")
const CAMPUS:=preload("res://scripts/world/forge_campus.gd")
const ROUTES:= ["FORGE Factory Service Road","FORGE Visitor Court","FORGE Freight Loop","FORGE Pilot Access"]
var bad:=0
func _initialize()->void: run.call_deferred()
func expect(ok:bool,msg:String)->void:
	if not ok:
		bad+=1
		push_error(msg)
func run()->void:
	var world:=CITY.new()
	root.add_child(world)
	var metro:Node3D=world.region.metro
	for r:String in ROUTES:
		var line:=P.path(r,true)
		var length:=0.
		var slope:=0.
		for j in range(1,line.size()):
			var d:=line[j-1].distance_to(line[j])
			length+=d
			var a:float=world.region.drive_ground(line[j-1])
			var b:float=world.region.drive_ground(line[j])
			slope=maxf(slope,absf(a-b)/d)
			expect(metro.clearance(line[j])<-.9,"Road absent in "+r)
			for h:Array in CAMPUS.HALLS:
				var point:Vector2=CAMPUS.CENTER+h[2]
				var span:=Vector2(h[3].x,h[3].z)
				expect(not Rect2(point-span*.5,span).grow(2.).has_point(line[j]),"Road encroaches on hall "+str(h[0]))
		expect(slope<.20,"FORGE road too steep: "+r)
		print("FORGE_ROUTE ",r," ",roundi(length)," m, grade ",snappedf(slope*100.,.1),"%")
	expect(P.path(ROUTES[0])[0] in P.path("Stockyard Freightway"),"Visitor gate is disconnected")
	expect(P.path(ROUTES[2])[0] in P.path("Stockyard Freightway"),"Freight gate is disconnected")
	expect(P.path(ROUTES[2])[-1]==P.path(ROUTES[0])[-1],"Freight loop does not join the internal spine")
	expect(P.path(ROUTES[1])[0] in P.path(ROUTES[0]) and P.path(ROUTES[3])[0] in P.path(ROUTES[0]),"Visitor or pilot access does not join spine")
	var far:=CAMPUS.CENTER+Vector2(0.,-768.)
	for j in 57:
		world.update_streaming(Vector3(far.x,80.,far.y),Vector3.ZERO)
		await process_frame
	var silhouettes:=0
	for tile:Node3D in metro.horizon.values():
		for child:Node in tile.get_children():
			if String(child.name).begins_with("Forge far ") or child.name=="FORGE Pavilion far silhouette":
				silhouettes+=1
	expect(silhouettes>=6,"Extended blocks and pavilion are missing at horizon scale")
	var at:=CAMPUS.CENTER+Vector2(78.,0.)
	for j in 58:
		world.update_streaming(Vector3(at.x,60.,at.y),Vector3.ZERO)
		await process_frame
	var found:=0
	for h:Array in CAMPUS.HALLS:
		var key:Vector2i=metro._key(CAMPUS.CENTER+Vector2(h[2]))
		if metro.residents.has(key) and metro.residents[key].has_meta("forge_"+h[0]): found+=1
	expect(found==6,"Missing or duplicate process buildings")
	var visitor:Node3D=metro.residents[metro._key(CAMPUS.CENTER+CAMPUS.GALLERY)]
	var freight:Node3D=metro.residents[metro._key(CAMPUS.CENTER+Vector2(-26.,-45.))]
	expect(visitor.has_meta("forge_gate_1") and visitor.has_node("FORGE Visitor Pavilion"),"Visitor gate or pavilion is missing")
	expect(freight.has_meta("forge_gate_2") and int(freight.get_meta("forge_receiving_props",0))>50,"Freight gate or yard dressing is missing")
	expect(visitor.has_node("Forge visitor plaza and heritage plinth"),"Prototype heritage exhibit is missing")
	expect(FORGE.FACTORY==Vector2(-3660.,2240.) and FORGE.PROVING==Vector2(-4825.,3960.),"Existing map anchors changed")
	print("FORGE_CAMPUS: ","PASS" if bad==0 else "FAIL"," | ",found," production buildings | ",silhouettes," horizon batches")
	quit(int(bad>0))
