extends RefCounted
const H: = preload("res://scripts/housing/home_catalog.gd")
const B: = preload("res://scripts/world/city_batch.gd")
const N: = preload("res://scripts/world/library_landscape.gd")
const INK: = Color("#425459")
const GLASS: = Color("#4d6973")
const WOOD: = Color("#98714d")
const CREAM: = Color("#c7b697")

static func level(region: Node3D, id: String) -> float:
	return region.drive_ground(H.HOMES[id].bay) + 0.08

static func spawn(region: Node3D, id: String, key: String, height: float = 0.0) -> Vector3:
	var p: Vector2 = H.HOMES[id][key]
	return Vector3(p.x, level(region, id) + height, p.y)

static func build(host: Node3D, bounds: Rect2, metro: Node3D) -> void :
	for id: String in H.HOMES:
		var data: Dictionary = H.HOMES[id]
		if not bounds.has_point(data.house): continue
		build_one(host, id, data, metro)

static func build_one(host: Node3D, id: String, d: Dictionary, metro: Node3D) -> void :
	var zone: = Node3D.new()
	zone.name = d.name + " frontage"
	host.add_child(zone)
	var hull: = StaticBody3D.new()
	zone.add_child(hull)
	var region: Node3D = metro.land_source
	var h: = level(region, id)
	var side: Vector2 = d.front
	var normal: = Vector3(side.x, 0.0, side.y)
	var tangent: = Vector3(0.0, 0.0, - side.x)
	var face: = Basis(tangent, Vector3.UP, normal)
	var center: = spawn(region, id, "house")
	var door: = spawn(region, id, "door")
	var bay: = spawn(region, id, "bay")
	var street: Vector2 = d.road
	var pad_graph: Array = []
	var house: Array = []
	var trim: Array = []
	var windows: Array = []
	var stripes: Array = []
	var apt: = id == "trinity_flat"
	var base: Color = Color("#a2a29b") if apt else Color("#b79876")
	var walk: = (door + bay) * 0.5 + Vector3.DOWN * 0.2
	var walk_dim: = Vector3(absf(door.x - bay.x) + 6.0, 0.4, 10.4)
	B.add(pad_graph, walk, walk_dim, Color("#888984") if apt else Color("#9b927d"))
	B.solid(hull, walk, walk_dim)

	var edge: = Vector3(street.x, region.drive_ground(street) + 0.068, street.y)
	var lip: = bay + normal * 2.75
	var along: = (edge - lip).normalized()
	var x: = Vector3.UP.cross(along).normalized()
	var basis: = Basis(x, along.cross(x), along)
	B.add(pad_graph, (edge + lip) * 0.5, Vector3(5.8, 0.11, edge.distance_to(lip) + 0.14), Color("#888984") if apt else Color("#a29779"), basis)
	for j: float in [-1.0, 1.0]:
		B.add(stripes, bay + Vector3(j * 2.14, 0.045, 0.0), Vector3(0.12, 0.021, 4.32), Color("#d4b370"))
		B.add(stripes, bay + Vector3(0, 0.044, j * 2.1), Vector3(4.29, 0.021, 0.12), Color("#d4b370"))
		for z: float in [-4.0, 4.0]:
			B.add(trim, door + Vector3(0.0, 0.62, z), Vector3(0.13, 1.24, 0.13), WOOD)
	var tower: = 25.1 if apt else 4.25
	var dim: = Vector3(d.size.x, tower, d.size.y)
	B.add(house, center + Vector3.UP * tower * 0.5, dim, base)
	B.solid(hull, center + Vector3.UP * tower * 0.5, dim)
	var face_x: float = d.size.x * 0.5
	if apt:
		var planting: Dictionary = {}
		for q: Vector2 in [Vector2(1025.0, 2635.2), Vector2(1025.0, 2650.8)]:
			var y: float = region.drive_ground(q)
			N.place(planting, "post-oak", Vector3(q.x, y, q.y), 0.64, Vector3.ONE * 0.62)
			B.add(pad_graph, Vector3(q.x, y + 0.075, q.y), Vector3(2.4, 0.14, 2.42), Color("#938674"))
			B.add(trim, Vector3(q.x, y + 0.38, q.y - 1.61), Vector3(2.3, 0.42, 0.37), INK)
		N.mount(zone, planting)
		for row in 7:
			var y: = row * 3.12 + 2.29
			for j in 5:
				var z: float = (j - 2) * 4.34
				for side_: float in [-1.0, 1.0]:
					B.add(windows, center + Vector3(side_ * (face_x + 0.09), y, z), Vector3(0.19, 1.72, 3.03), GLASS)
					B.add(windows, center + Vector3(z, y, side_ * (float(d.size.y) * 0.5 + 0.09)), Vector3(3.03, 1.72, 0.19), GLASS.darkened(0.12))
			B.add(house, center + Vector3.UP * (y + 1.09), Vector3(dim.x + 0.35, 0.2, dim.z + 0.35), base.darkened(0.18))
		B.add(house, center + Vector3.UP * 26.1, Vector3(13, 2.0, 11), base.darkened(0.22))
		B.add(trim, door + Vector3(1.1, 3.44, 0.0), Vector3(2.78, 0.27, 7.2), INK)
		for s: float in [-1.0, 1.0]:
			B.add(trim, door + Vector3(2.32, 1.69, s * 3.36), Vector3(0.15, 3.38, 0.15), INK)
	else:
		for s: float in [-1.0, 1.0]:
			var slope: = Basis(Vector3.FORWARD, s * 0.236)
			B.add(house, center + Vector3(s * dim.x * 0.245, 5.26, 0), Vector3(dim.x * 0.55, 0.19, dim.z + 0.68), INK, slope)
			B.add(windows, door + Vector3(0.24, 2.04, s * 5.94), Vector3(0.2, 1.2, 2.91), GLASS)
			B.add(trim, door + Vector3(0.084, 1.31, s * 5.94), Vector3(0.49, 0.11, 3.11), WOOD)
		B.add(trim, door + Vector3(-1.5, 2.85, 0.0), Vector3(3.26, 0.182, 6.01), INK)
		for s: float in [-1.0, 1.0]:
			B.add(trim, door + Vector3(-2.82, 1.42, s * 2.81), Vector3(0.22, 2.82, 0.22), WOOD)
		# A pair of workshop doors and an apron share the existing driveway grade.
		var workshop = Vector3(-4632.0, h, 2529.7)
		var bay_size = Vector3(8.7, 3.65, 9.4)
		B.add(house, workshop + Vector3.UP * 1.8, bay_size, base.darkened(.10))
		B.solid(hull, workshop + Vector3.UP * 1.8, bay_size)
		B.add(trim, workshop + Vector3.UP * 3.68, Vector3(9.1, .26, 9.9), INK)
		for z in [-2.17, 2.17]:
			var face_at = workshop + Vector3(-4.42, 0, z)
			B.add(trim, face_at + Vector3.UP * 1.41, Vector3(.17, 2.76, 3.87), INK)
			for slat in 7:
				B.add(trim, face_at + Vector3(-.13, .21 + slat * .36, 0), Vector3(.12, .31, 3.65), Color("#93a2a0"))
			B.add(windows, face_at + Vector3(-.2, 2.39, 0), Vector3(.04, .2, 3.2), GLASS)
		B.add(pad_graph, workshop + Vector3(-7.4, -.135, 0), Vector3(6.1, .22, 9.4), Color("#a49b83"))
		B.solid(hull, workshop + Vector3(-7.4, -.135, 0), Vector3(6.1, .22, 9.4))
		var planting: Dictionary = {}
		for q: Vector2 in [Vector2(-4630.5, 2503.5), Vector2(-4625.0, 2535.2), Vector2(-4644.0, 2535.1)]:
			var y: float = region.drive_ground(q)
			N.place(planting, "prairie-sumac" if q.x < -4638.0 else "post-oak", Vector3(q.x, y, q.y), 0.43, Vector3.ONE * 0.82)
		N.mount(zone, planting)
	B.add(trim, door + normal * 0.12 + Vector3.UP * 1.19, Vector3(0.17, 2.38, 1.92), INK)
	B.add(windows, door + normal * 0.228 + Vector3.UP * 1.58, Vector3(0.036, 1.19, 1.38), GLASS)
	var sign: = Label3D.new()
	sign.text = d.name.to_upper()
	sign.position = door + normal * 0.39 + Vector3.UP * (3.05 if apt else 3.32)
	sign.rotation.y = atan2(side.x, side.y)
	sign.font_size = 60
	sign.pixel_size = 0.0091
	sign.outline_size = 2
	sign.modulate = Color("#e9d7a8")
	zone.add_child(sign)
	B.build(zone, pad_graph, "Connected home driveway", false, "cast" if apt else "ground")
	B.build(zone, house, "House envelope", false, "cast" if apt else "masonry")
	B.build(zone, trim, "Doors, trim and porch", false, "metal" if apt else "cast")
	B.build(zone, windows, "Opaque house glazing", false, "architectural_glass")
	B.build(zone, stripes, "Private parking paint")

static func wayfinding(host: Node3D, bounds: Rect2, metro: Node3D) -> void :
	var parts: Array = []
	for id: String in H.RACES:
		var line: = H.route(id)
		var p: = line[0]
		if not bounds.has_point(p): continue
		var toward: = p.direction_to(line[mini(4, line.size() - 1)])
		var side: = Vector2( - toward.y, toward.x)
		var site: = p + side * 15.1
		if metro.clearance(site) < 3.45: site = p - side * 15.1
		if metro.clearance(site) < 3.45: continue
		var y: float = metro.land_source.drive_ground(site)
		var pose: = Vector3(site.x, y, site.y)
		var yaw: = atan2(toward.x, toward.y)
		var basis: = Basis(Vector3.UP, yaw)
		B.add(parts, pose + Vector3.UP * 0.83, Vector3(0.111, 1.66, 0.12), INK, basis)
		B.add(parts, pose + Vector3.UP * 1.92, Vector3(2.35, 0.72, 0.12), Color("#655441"), basis)
		for s: float in [-1.0, 1.0]:
			var label: = Label3D.new()
			label.text = str(H.RACES[id].name).to_upper()
			label.position = pose + basis.z * s * 0.072 + Vector3.UP * 1.97
			label.rotation.y = yaw if s > 0.0 else yaw + PI
			label.font_size = 38
			label.pixel_size = 0.0032
			label.modulate = Color("#f1dba9")
			host.add_child(label)
	B.build(host, parts, "Street sprint meeting points")
