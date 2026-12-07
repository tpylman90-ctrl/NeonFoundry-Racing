extends Node3D

const FORGE_SITES = preload("res://scripts/world/forge_sites.gd")
const PROP_KIT: = preload("res://scripts/world/street_prop_models.gd")
const PROPS: = preload("res://scripts/world/neighborhood_props.gd")
const ACCESS: = preload("res://scripts/world/rural_access.gd")
const ROAD_HOMES := preload("res://scripts/world/roadside_homes.gd")
const BIOMES := preload("res://scripts/world/biome_plan.gd")
const METRO: = preload("res://scripts/world/metro_plan.gd")
const STREAM: = preload("res://scripts/world/metro_stream.gd")
const P: = preload("res://scripts/world/region_plan.gd")
const POOL: = preload("res://scripts/world/visual_tile_pool.gd")
const LOT: = preload("res://scripts/world/region_lots.gd")
const B: = preload("res://scripts/world/city_batch.gd")
const ART: = preload("res://scripts/world/city_art.gd")
const SCATTER: = preload("res://scripts/world/landscape_scatter.gd")
const LAND: = "res://assets/city/landscape/"
const SUNBREAK := preload("res://scripts/world/sunbreak_dunes.gd")
const RALLY := preload("res://scripts/world/rally_terrain.gd")
const GEOLOGY: = preload("res://assets/city/region_terrain.gdshader")
const TILE: = 144.0
const KEEP: = 460.0
const LOAD: = 340.0
const PAINT: = Color("#dfd6b8")
const COAL: = Color("#4c5360")
const TIRE: = Color("#34363f")
const GOLD: = Color("#ffbb80")
const RUST: = Color("#ce7961")
var metro: Node3D
var parcel: = {}
var rural_lanes: = {}
var regional_lanes: Array = []
var roadfront_parcels:Dictionary={}
var roadfront_homes:Array=[]
var active: = {}
var recycled: = POOL.new(6)
var gateway: Node3D
var grass_material: ShaderMaterial
var strips: Array[Dictionary] = []
var road_buckets: = {}
var scatter: = SCATTER.new()
const ROAD_CELL: = 64.0

const MESAS: = [Vector4(-1863.0, 597.0, 86.0, 29.0), Vector4(-1795.0, 875.0, 82.0, 21.0), 
	Vector4(-1665.0, 940.0, 111.0, 33.0), Vector4(-1482.0, 968.0, 91.0, 17.0), 
	Vector4(-1580.0, 585.0, 44.0, 9.0), Vector4(-1806.0, 337.0, 108.0, 20.0)]

func _ready() -> void :
	name = "Greater Foundry Region"
	grass_material = ShaderMaterial.new()
	grass_material.shader = GEOLOGY
	grass_material.set_shader_parameter("geology", load(LAND + "scree.jpg"))
	grass_material.set_shader_parameter("sand_albedo", load(LAND + "salt_sand.jpg"))
	grass_material.set_shader_parameter("duff_albedo", load(LAND + "woodland.jpg"))
	grass_material.set_shader_parameter("cliff_albedo", load(LAND + "sediment.jpg"))
	grass_material.set_shader_parameter("cliff_relief", load(LAND + "sediment_relief.jpg"))
	for key: String in P.ROUTES:
		_route(key)
	_territory(Rect2(-1872, 150, 1317, 1550))
	_territory(Rect2(-555, 1125, 1120, 575))
	metro = STREAM.new()
	metro.setup(self)
	add_child(metro)
	_wayfinding()
	var lots: Array = LOT.layout().filter(func(row:Dictionary)->bool:return row.kind!="house")
	for v in lots:
		var p: Vector2 = v.p
		var cell: = Vector2i(floori(p.x / TILE), floori(p.y / TILE))
		if not parcel.has(cell):
			parcel[cell] = []
		parcel[cell].append(v)
	var road_options: Array = []
	for edge in strips:
		road_options.append([edge.a, edge.b, edge.w, edge.kind in ["express", "ridge", "race"]])
	var obstacles: Array = []
	var candidates: Array = []
	for v in lots:
		var size: = Vector2(v.w, v.d)
		var shape: = Rect2(v.p - size * 0.5, size)
		obstacles.append(shape)
		if v.kind in ["factory", "farm", "store", "school"]:
			candidates.append({"p": v.p, "rect": shape, "front": Vector2(0.0, cos(v.yaw))})
	regional_lanes = ACCESS.select(candidates, road_options, Rect2(-1860.0, 155.0, 2420.0, 1538.0), drive_ground, _major_clearance, obstacles)
	var front_rows:Array=[]
	for id:String in P.ROUTES:
		var line:=P.path(id)
		var station:=0.
		for j in range(1,line.size()):
			front_rows.append([line[j-1],line[j],P.ROUTES[id][0],false,Vector2.ZERO,Vector2.ZERO,station,P.ROUTES[id][1],id])
			station+=line[j-1].distance_to(line[j])
	var panel:=ROAD_HOMES.plan(front_rows,Rect2(-1137.,165.,570.,513.),drive_ground,_major_clearance,_legacy_front_ok,obstacles,42.,36)
	roadfront_homes=panel.homes
	for h:Dictionary in roadfront_homes:
		var cell:=Vector2i((h.p/TILE).floor())
		if not roadfront_parcels.has(cell): roadfront_parcels[cell]=[]
		roadfront_parcels[cell].append(h)
		if not parcel.has(cell): parcel[cell]=[]
	regional_lanes.append_array(panel.lanes)

	for path in regional_lanes:
		var p: Vector2 = path.site
		var cell: = Vector2i((p / TILE).floor())
		if not rural_lanes.has(cell): rural_lanes[cell] = []
		rural_lanes[cell].append(path)
	scatter.plan(self, lots+roadfront_homes)

func _legacy_front_ok(p:Vector2, span:Vector2)->bool:
	return P.district(p)=="CEDAR WARD" and p.x<-580. and p.y>170. and _major_clearance(p)>span.length()*.33+3.

func _major_clearance(p: Vector2) -> float:
	return minf(road_clearance(p), metro.clearance(p))

func region_visual_ground(p: Vector2) -> float:
	var territory: = Rect2(-1872.0, 150.0, 1317.0, 1550.0)
	if not territory.has_point(p):
		return ground_y(p) - 0.105
	var origin: = territory.position + ((p - territory.position) / 228.0).floor() * 228.0
	var size: = (territory.end - origin).min(Vector2.ONE * 228.0)
	return ACCESS.visual_floor(p, Rect2(origin, size), (size / 9.0).ceil(), ground_y)

func rural_clearance(p: Vector2) -> float:
	return ACCESS.nearest(p, regional_lanes)

func _bucket(p: Vector2) -> Vector2i:
	return Vector2i((p / ROAD_CELL).floor())

func _index(a: Vector2, b: Vector2, w: float, kind: String) -> void :
	var edge: = {"a": a, "b": b, "w": w, "kind": kind}
	strips.append(edge)
	var pad: = Vector2.ONE * (w * 0.5 + 31.0)
	var lo: = _bucket(a.min(b) - pad)
	var hi: = _bucket(a.max(b) + pad)
	for x in range(lo.x, hi.x + 1):
		for y in range(lo.y, hi.y + 1):
			var c: = Vector2i(x, y)
			if not road_buckets.has(c):
				road_buckets[c] = []
			road_buckets[c].append(edge)

func road_clearance(p: Vector2) -> float:
	var nearest: = 31.0
	for edge in road_buckets.get(_bucket(p), []):
		var a: Vector2 = edge.a
		var b: Vector2 = edge.b
		var d: = Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) - float(edge.w) * 0.5
		nearest = minf(nearest, d)
	return nearest

func ground_y(p: Vector2) -> float:
	var base: = P.altitude(p)
	var west: = smoothstep(1200.0, 1530.0, - p.x)
	var dune: = west * (1.0 - smoothstep(825.0, 1035.0, p.y))
	var alpine: = smoothstep(680.0, 975.0, - p.x) * smoothstep(1020.0, 1300.0, p.y)
	var bump: = sin(p.x * 0.079 + p.y * 0.044 + sin(p.y * 0.028) * 1.7)
	var ridge: = cos(p.x * 0.067 - p.y * 0.103) * sin(p.y * 0.119 + p.x * 0.091)
	var field: = dune * (bump * 1.05 + ridge * 0.32) + alpine * (bump * 2.3 + ridge * 1.2)
	var dist: = road_clearance(p)
	var metro_dist: float = metro.clearance(p) if metro != null else 32.0
	var land: = smoothstep(1.2, 20.0, minf(dist, metro_dist))
	var mesas: = 0.0
	if p.x < -1350.0 and p.y < 1100.0 and p.y > 209.0:
		for form: Vector4 in MESAS:
			var dx: = (p.x - form.x) / form.z
			var dz: = (p.y - form.y) / (form.z * 0.76)
			if maxf(absf(dx), absf(dz)) > 1.3:
				continue
			var edge: = sqrt(dx * dx + dz * dz) + bump * 0.062
			mesas = maxf(mesas, form.w * (1.0 - smoothstep(0.46, 1.24, edge)))
	var frontier: = maxf(-1872.0 - p.x, p.y - 1700.0)
	var beyond: = smoothstep(9.0, 220.0, frontier)
	var far_ridge: = beyond * (13.0 + (54.0 + sin(p.x * 0.009) * 40.0 + cos(p.y * 0.017 - p.x * 0.011) * 23.0) * maxf(alpine, 0.16))
	var metro_ground: = METRO.land(p, base + (field + mesas) * land + far_ridge)
	if metro == null or not METRO.in_metro(p):
		return metro_ground
	var height = metro_ground + METRO.country_relief(p, metro_dist)
	height = BIOMES.ground(p,height,minf(dist,metro_dist))
	height += RALLY.relief(p,minf(dist,metro_dist)) + SUNBREAK.relief(p,minf(dist,metro_dist))
	for site in FORGE_SITES.SITES:
		var rect: Rect2 = site[0]
		var center: Vector2 = site[1]
		var shoulder:=36.0 if center==FORGE_SITES.FACTORY else 17.0
		if rect.grow(shoulder).has_point(p):
			var base_height = METRO.land(center, P.altitude(center))
			height = lerpf(height, base_height, FORGE_SITES.pad_weight(p, rect.get_center(), rect.size * .5, shoulder))
	return height

func _geometry(parent: Node3D, title: String, verts: PackedVector3Array, indices: PackedInt32Array, colors: PackedColorArray, normals: PackedVector3Array, material: Material) -> void :
	var arrays: = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh: = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	var node: = MeshInstance3D.new()
	node.mesh = mesh
	node.name = title
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)

func _territory(bounds: Rect2, distant: bool = false) -> void :
	var here: = bounds.position
	while here.x < bounds.end.x:
		here.y = bounds.position.y
		while here.y < bounds.end.y:
			var size: = Vector2(minf(228.0, bounds.end.x - here.x), minf(228.0, bounds.end.y - here.y))
			_terrain(here, size, distant)
			here.y += size.y
		here.x += 228.0

func _terrain(origin: Vector2, size: Vector2, distant: bool) -> void :

	var cell: = 22.0 if distant else 9.0
	var nx: = ceili(size.x / cell)
	var nz: = ceili(size.y / cell)
	var verts: = PackedVector3Array()
	var colors: = PackedColorArray()
	var indices: = PackedInt32Array()
	var normals: = PackedVector3Array()
	for z in range(nz + 1):
		for x in range(nx + 1):
			var p: = origin + size * Vector2(float(x) / nx, float(z) / nz)
			var h: = ground_y(p)
			verts.append(Vector3(p.x, h - 0.105, p.y))
			var desert: = smoothstep(1060.0, 1450.0, - p.x) * (1.0 - smoothstep(836.0, 1010.0, p.y))
			var dirt: = Color("#627669").lerp(Color("#bd8a57"), desert)
			dirt = dirt.lerp(Color("#786a66"), smoothstep(8.0, 92.0, h) * (1.0 - desert))
			dirt = dirt.lerp(Color("#b8ab9b"), smoothstep(100.0, 150.0, h))
			var shoulder: = 1.0 - smoothstep(3.0, 11.0, road_clearance(p))
			dirt.a = shoulder
			colors.append(dirt)
			var sx: = ground_y(p + Vector2(2, 0)) - ground_y(p - Vector2(2, 0))
			var sz: = ground_y(p + Vector2(0, 2)) - ground_y(p - Vector2(0, 2))
			normals.append(Vector3( - sx, 4.0, - sz).normalized())
			if x < nx and z < nz:
				var a: = z * (nx + 1) + x
				indices.append_array([a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1])
	_geometry(self, "Land tile", verts, indices, colors, normals, grass_material)

func _route(key: String) -> void :
	var width: float = P.ROUTES[key][0]
	var kind: String = P.ROUTES[key][1]
	var path: = P.path(key)
	var line: = PackedVector2Array([path[0]])
	for i in range(1, path.size()):
		var pieces: = maxi(1, ceili(path[i - 1].distance_to(path[i]) / 6.0))
		for part in range(1, pieces + 1):
			line.append(path[i - 1].lerp(path[i], float(part) / pieces))
	for i in range(0, line.size() - 1, 31):
		var block: = Node3D.new()
		block.name = key
		add_child(block)
		_ribbon(block, line, i, mini(i + 31, line.size() - 1), width, kind)
	for i in range(1, path.size()):
		_index(path[i - 1], path[i], width, kind)

func _ribbon(host: Node3D, line: PackedVector2Array, begin: int, end: int, width: float, kind: String) -> void :
	var verts: = PackedVector3Array()
	var normals: = PackedVector3Array()
	var inds: = PackedInt32Array()
	var colors: = PackedColorArray()
	var paint: Array = []
	var hardware: Array = []
	var beacons: Array = []
	var collision: StaticBody3D
	for i in range(begin, end + 1):
		var a: = line[maxi(0, i - 1)]
		var b: = line[mini(i + 1, line.size() - 1)]
		var heading: = (b - a).normalized()
		var side: = Vector2( - heading.y, heading.x)
		for flip: float in [1.0, -1.0]:
			var p: = line[i] + side * width * 0.5 * flip
			verts.append(Vector3(p.x, P.elevation(p) + 0.045, p.y))
			normals.append(Vector3.UP)
			colors.append(COAL.darkened(0.18) if kind == "race" else COAL)
		if i >= end:
			continue
		var n: = 2 * (i - begin)
		inds.append_array([n, n + 1, n + 2, n + 1, n + 3, n + 2])
		var seg: = (line[i + 1] - line[i]).normalized()
		var cross: = Vector2( - seg.y, seg.x)
		var middle: = (line[i] + line[i + 1]) * 0.5
		var ground: = P.elevation(middle) + 0.072
		var y0: = P.elevation(line[i])
		var y1: = P.elevation(line[i + 1])
		var length: = line[i].distance_to(line[i + 1])
		var axis: = Vector3(seg.x, (y1 - y0) / maxf(0.001, length), seg.y).normalized()
		var left: = Vector3.UP.cross(axis).normalized()
		var basis: = Basis(left, axis.cross(left).normalized(), axis)
		if kind != "race" and i % 2 == 0 and length > 1.0:
			B.add(paint, Vector3(middle.x, ground, middle.y), Vector3(0.19, 0.015, length * 0.61), GOLD, basis)
		if kind == "express" and i % 2 == 0:
			for divider: float in [ - 0.245, 0.245]:
				var s: = middle + cross * width * divider
				B.add(paint, Vector3(s.x, P.elevation(s) + 0.076, s.y), Vector3(0.14, 0.016, length * 0.63), PAINT, basis)
		for sign: float in [-1.0, 1.0]:
			var p: = middle + cross * sign * (width * 0.5 - 0.88)
			var p_y: = P.elevation(p)
			if length > 1.05:
				B.add(paint, Vector3(p.x, p_y + 0.072, p.y), Vector3(0.13, 0.016, length), PAINT, basis)
			if kind == "race":
				var curb: = middle + cross * sign * (width * 0.5 - 0.08)

				if middle.distance_to(P.START) > 27.0:
					B.add(hardware, Vector3(curb.x, P.elevation(curb) + 0.065, curb.y), Vector3(0.62, 0.13, length), RUST if i % 2 == 0 else PAINT, basis)
					if i % 3 == 0:
						B.add(hardware, Vector3(curb.x + cross.x * sign * 2.0, P.elevation(curb) + 0.28, curb.y + cross.y * sign * 2.0), Vector3(0.52, 0.58, 0.56), TIRE, basis)
			elif i % 8 == 0:
				var stake: = middle + cross * sign * (width * 0.5 + 1.4)
				var h: = P.altitude(stake)
				B.add(hardware, Vector3(stake.x, h + 0.52, stake.y), Vector3(0.15, 1.14, 0.22), TIRE, basis)
				B.add(beacons, Vector3(stake.x, h + 1.03, stake.y), Vector3(0.18, 0.2, 0.25), PAINT, basis)
			if kind == "ridge" and sign > 0 and P.altitude(p) > 15.0 and length > 1.1 and p.distance_to(Vector2(-704, 1475)) > 18.0:
				var rail: = middle + cross * (width * 0.5 + 0.45)
				var at: = Vector3(rail.x, P.elevation(rail) + 0.56, rail.y)
				B.add(hardware, at, Vector3(0.2, 0.3, length + 0.24), LOT.STEEL, basis)
				if collision == null:
					collision = StaticBody3D.new()
					host.add_child(collision)
				B.solid(collision, at, Vector3(0.24, 1.0, length + 0.18), basis)
	_geometry(host, "Textured road surface", verts, inds, colors, normals, B.material_for("asphalt"))
	B.build(host, paint, "Road paint")
	B.build(host, hardware, "Kerbs, markers and guardrails", false, "cast")
	B.build(host, beacons, "Retroreflectors", true)

func _sign(t: String, p: Vector2, yaw: float, c: Color) -> void :
	var at: = Vector3(p.x, P.altitude(p), p.y)
	var b: = Basis(Vector3.UP, yaw)
	var board: Array = []
	B.add(board, at + Vector3.UP * 4.0, Vector3(15.5, 2.6, 0.37), Color("#243a49"), b)
	for x: float in [-6.6, 6.6]:
		B.add(board, at + b.x * x + Vector3.UP * 1.92, Vector3(0.25, 3.9, 0.27), LOT.STEEL, b)
	LOT.label(self, t, at + Vector3.UP * 4.0 + b.z * 0.23, yaw, 1.18, c)
	B.build(self, board, "Destination signage", false, "metal")

func _wayfinding() -> void :
	_sign("CEDAR WARD   /   WEST", Vector2(-519, 334), PI * 0.5, GOLD)
	_sign("IRONWORKS   /   WEST", Vector2(-519, 918), PI * 0.5, GOLD)
	_sign("CROWN QUARTER   /   NORTH", Vector2(-371, 1092), PI, GOLD)
	_sign("REDLINE PARK   /   SALT FLATS", Vector2(-1183, 727), PI * 0.25, GOLD)
	_sign("JUNIPER PASS  /  OVERLOOK", Vector2(-791, 1146), PI * 0.55, Color("#a4d5f5"))
	_sign("REDLINE PARK   /   START", P.START + Vector2(-21, -14), PI * 0.5, GOLD)
	var p: = P.START
	var staging: Array = []
	for j in 16:
		for k in 2:
			var q: = p + Vector2((k - 0.5) * 1.12, (j - 7.5) * 1.22)
			B.add(staging, Vector3(q.x, P.elevation(q) + 0.091, q.y), Vector3(1.1, 0.03, 1.2), PAINT if (j + k) % 2 == 0 else TIRE)
	B.build(self, staging, "Start and finish line")
func drive_ground(p: Vector2) -> float:
	var natural: = ground_y(p)
	if BIOMES.water_gap(p)<0.0: natural=maxf(natural,BIOMES.SEA)
	return metro.drive_height(p, natural) if metro != null else natural

func on_road(p: Vector2, padding: = 0.0) -> bool:
	return road_clearance(p) < padding or (metro != null and metro.clearance(p) < padding)

func stream(p: Vector2, ahead: Vector2) -> void :
	metro.stream(p, ahead)
	scatter.stream(self, p, ahead)
	var request: = Vector2i.ZERO
	var nearest: = INF
	var far: Array[Vector2i] = []
	for c: Vector2i in parcel:
		var center: = Vector2(c) * TILE + Vector2.ONE * TILE * 0.5
		var d: = minf(p.distance_to(center), ahead.distance_to(center))
		if active.has(c):
			if d > KEEP:
				far.append(c)
		elif d < LOAD and d < nearest:
			request = c
			nearest = d
	for c in far:
		recycled.put(self, c, active[c])
		active.erase(c)
	if is_finite(nearest):
		var block: = recycled.take(request)
		if block:
			add_child(block)
		else:
			block = Node3D.new()
			block.name = "Built region block"
			add_child(block)
			if not parcel[request].is_empty(): LOT.build(block, parcel[request])
			var row_homes:Array=roadfront_parcels.get(request,[])
			ROAD_HOMES.build(block,row_homes)
			if not row_homes.is_empty(): block.set_meta("served_homes",row_homes)
			var access: Array = rural_lanes.get(request, [])
			ACCESS.mount(block, access, drive_ground, region_visual_ground)
			var sites: Array = []
			PROPS.driveways(sites, access, drive_ground, _major_clearance, regional_lanes)
			PROP_KIT.mount(block, sites)
		active[request] = block

func _exit_tree() -> void :
	recycled.purge()
	scatter.recycled.purge()
