extends RefCounted

const CAMPUS = preload("res://scripts/world/forge_campus.gd")

const ROADSIDE := preload("res://scripts/world/hollow_creek_roadside.gd")

const B = preload("res://scripts/world/city_batch.gd")

const TRAILER = Vector2(-4775, 2549)
const SALVAGE_TURN = Vector2(-4660, 2478)
const GARAGE = Vector2(-4622, 2478)
const BAY = GARAGE + Vector2(-5, 0)
const BENCH = GARAGE + Vector2(1, -4.5)
const FACTORY = CAMPUS.CENTER
const PROVING = Vector2(-4825, 3960)
const PARTS = [
	[Vector2(-4638, 2473), "Lift regulator"],
	[Vector2(-4635, 2486), "Control harness"],
	[Vector2(-4621, 2491), "Coolant manifold"],
]
const SITES = [
	[Rect2(-4651, 2464, 45, 33), GARAGE],
	[CAMPUS.PAD, FACTORY],
	[Rect2(-4854, 3937, 58, 52), PROVING],
]
const TEAL = Color("#4b6265")
const STEEL = Color("#5d635d")
const GOLD = Color("#e8ae62")
const CHARCOAL = Color("#292d30")

static func reserves(rect: Rect2) -> bool:
	for site in SITES:
		if site[0].intersects(rect):
			return true
	return false

static func pad_weight(p: Vector2, center: Vector2, half_span: Vector2, shoulder:=17.0) -> float:
	var margin = ((p - center).abs() - half_span).max(Vector2.ZERO)
	return 1.0 - smoothstep(0.0, shoulder, margin.length())

static func build(host: Node3D, bounds: Rect2, metro: Node3D) -> void:
	CAMPUS.mount(host,bounds,metro)
	for site in SITES:
		var center: Vector2 = site[1]
		if center != FACTORY and bounds.has_point(center):
			_build_site(host, center, metro.land_source)
	if bounds.has_point(SALVAGE_TURN):
		var marker = Vector2(-4650, 2486)
		var at = Vector3(marker.x, metro.land_source.drive_ground(marker), marker.y)
		var posts: Array = []
		for z in [-1.38, 1.38]:
			B.add(posts, at + Vector3(0, .85, z), Vector3(.14, 1.7, .14), STEEL)
		B.add(posts, at + Vector3.UP * 1.58, Vector3(.17, .72, 3.2), TEAL)
		B.build(host, posts, "Hollow Creek Salvage roadside sign", false, "metal")
		_sign(host, "SALVAGE →", at + Vector3(-.09, 1.62, 0), .009)

static func _build_site(host: Node3D, center: Vector2, region: Node3D) -> void:
	var y: float = region.drive_ground(center)
	var origin = Vector3(center.x, y, center.y)
	var garage = center == GARAGE
	var size = Vector3(16, 4.6, 15) if garage else Vector3(26, 6.4, 18)
	var frame = StaticBody3D.new()
	frame.name = "Hollow Creek Salvage" if garage else "FORGE Proving Grounds"
	host.add_child(frame)
	var masonry: Array = []
	var metal: Array = []
	var paving: Array = []
	var details: Array = []
	var pad = Vector3(size.x + 1, .20, size.z + 1)
	_piece(frame, paving, origin + Vector3(0, -.22, 0), pad, Color("#a49a86"))
	_piece(frame, metal, origin + Vector3(0, size.y, 0), Vector3(size.x + .85, .38, size.z + .9), CHARCOAL)
	_piece(frame, masonry, origin + Vector3(size.x / 2, size.y / 2, 0), Vector3(.38, size.y, size.z), STEEL)
	for side in [-1.0, 1.0]:
		_piece(frame, masonry, origin + Vector3(0, size.y / 2, side * size.z / 2), Vector3(size.x, size.y, .38), STEEL)
		var wing = (size.z - 7.1) / 2
		_piece(frame, masonry, origin + Vector3(-size.x / 2, size.y / 2, side * (3.55 + wing / 2)), Vector3(.44, size.y, wing), STEEL)
		B.add(details, origin + Vector3(-size.x / 2 - .28, 1.35, side * 3.66), Vector3(.2, 2.7, .18), GOLD)
	B.add(metal, origin + Vector3(-size.x / 2 - .35, size.y - .78, 0), Vector3(.52, .92, 7.35), TEAL)
	for index in range(1, roundi(size.x / 2.7)):
		var x = -size.x / 2 + index * 2.7
		for side in [-1.0, 1.0]:
			B.add(metal, origin + Vector3(x, size.y - .76, side * (size.z / 2 + .15)), Vector3(.13, 1.2, .2), TEAL)
	if garage:
		ROADSIDE.salvage(frame,region.drive_ground)
		_piece(frame, metal, origin + Vector3(1.6, .63, -4.9), Vector3(2.7, 1.26, .85), TEAL)
		B.add(details, origin + Vector3(-5, .11, 0), Vector3(3.6, .22, 6.6), CHARCOAL)
		for side in [-1.0, 1.0]:
			B.add(details, origin + Vector3(-5 + side * 1.8, .22, 0), Vector3(.13, .06, 6.6), GOLD)
		for index in PARTS.size():
			var q: Vector2 = PARTS[index][0]
			var at = Vector3(q.x, region.drive_ground(q), q.y)
			_piece(frame, metal, at + Vector3.UP * .36, Vector3(1.35, .72, .92), TEAL.darkened(index * .09))
			B.add(details, at + Vector3.UP * .77, Vector3(.93, .12, .56), GOLD)
		for index in 8:
			var p = origin + Vector3(-15.6 + index * 2.18, 0, 10.25)
			p.y = region.drive_ground(Vector2(p.x, p.z))
			B.add(metal, p + Vector3.UP * .9, Vector3(.11, 1.8, .11), TEAL)
			if index < 7:
				B.add(metal, p + Vector3(1.09, 1.44, 0), Vector3(2.18, .09, .08), TEAL)
	else:
		for index in 3:
			B.add(metal, origin + Vector3(5 + index * 2.65, size.y + 1.15, 2), Vector3(1.6, 2.3, 1.8), TEAL)
		for index in 5:
			var q = center + Vector2(-size.x / 2 - 5, -11 + index * 4.3)
			var at = Vector3(q.x, region.drive_ground(q), q.y)
			B.add(details, at + Vector3.UP * .62, Vector3(.19, 1.24, .19), GOLD)
	_sign(frame, frame.name.to_upper(), origin + Vector3(-size.x / 2 - .65, size.y - .68, 0))
	B.build(frame, masonry, "Masonry and foundation", false, "masonry")
	B.build(frame, metal, "Ribbed shop fittings", false, "metal")
	B.build(frame, paving, "Oil-stained shop floor", false, "cast")
	B.build(frame, details, "Bay markers and salvage bins")

static func _piece(body: StaticBody3D, batch: Array, at: Vector3, size: Vector3, color: Color) -> void:
	B.add(batch, at, size, color)
	B.solid(body, at, size)

static func _sign(host: Node3D, caption: String, at: Vector3, scale: float = .012) -> void:
	var sign = Label3D.new()
	sign.text = caption
	sign.font_size = 48
	sign.pixel_size = scale
	sign.outline_size = 5
	sign.rotation.y = -PI / 2
	sign.position = at
	sign.modulate = Color("#f6e4c4")
	host.add_child(sign)
