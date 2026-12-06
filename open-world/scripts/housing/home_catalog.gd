extends RefCounted

const METRO: = preload("res://scripts/world/metro_plan.gd")
const HOMES: = {
	"trinity_flat": {
		"name": "Trinity Loft", "code": "TL", "address": "Arts & Tower District · 1040 Arts Avenue", 
		"price": 950, "room": "loft", "color": Color("#80a5ad"), 
		"house": Vector2(1005.0, 2643.0), "size": Vector2(27.0, 25.0), "bay": Vector2(1031.5, 2643.0), 
		"door": Vector2(1019.2, 2643.0), "road": Vector2(1041.9, 2643.0), "front": Vector2.RIGHT, 
		"race": "trinity_dash", "up_name": "Warm Walnut Finish", "up_price": 260
	}, 
	"prairie_house": {
		"name": "Hollow Creek House", "code": "HH", "address": "Prairie Colonies · 16 West Colony Boulevard", 
		"price": 1750, "room": "workshop", "color": Color("#cfb17d"), 
		"house": Vector2(-4625.0, 2516.0), "size": Vector2(22.0, 18.0), "bay": Vector2(-4643.0, 2516.0), 
		"door": Vector2(-4636.7, 2516.0), "road": Vector2(-4651.0, 2516.0), "front": Vector2.LEFT, 
		"race": "prairie_run", "up_name": "Oak Workshop Finish", "up_price": 390
	}
}
const CHAPTER_RACES = ["prairie_run", "trinity_dash", "eastbank_run"]
const RACES: = {
	"trinity_dash": {"name": "Trinity Street Dash", "route": "Trinity Downtown Boulevard", "from": 0.29, "to": 0.78, "limit": 75.0, "reward": 360, "trophy": "Trinity Dash Cup"}, 
	"prairie_run": {"name": "West Colony Run", "route": "West Colony Boulevard", "from": 0.43, "to": 0.75, "limit": 105.0, "reward": 480, "trophy": "West Colony Cup"},
	"eastbank_run": {"name": "Eastbank Bend Sprint", "route": "Eastbank Neighborhood Way", "from": 0.08, "to": 0.94, "limit": 85.0, "reward": 420, "trophy": "Eastbank Cup"},
	"forge_benchmark": {"name": "FORGE Prototype Benchmark", "route": "FORGE Proving Loop", "from": 0.0, "to": 1.0, "limit": 70.0, "reward": 700, "trophy": "FORGE Benchmark Plaque"}
}

static func bounds(id: String) -> Rect2:
	var h: Dictionary = HOMES[id]
	var center: Vector2 = h.house
	var dim: Vector2 = h.size
	var footprint = Rect2(center - dim * .5, dim).expand(h.road).grow(5.5)
	return footprint.expand(Vector2(-4626, 2536)) if id == "prairie_house" else footprint

static func reserves(rect: Rect2) -> bool:
	for id: String in HOMES:
		if bounds(id).intersects(rect): return true
	return false

static func route(id: String) -> PackedVector2Array:
	var spec: Dictionary = RACES[id]
	var full: = METRO.path(spec.route, true)
	var a: = clampi(roundi((full.size() - 1) * float(spec.from)), 0, full.size() - 2)
	var b: = clampi(roundi((full.size() - 1) * float(spec.to)), a + 1, full.size() - 1)
	return full.slice(a, b + 1)

static func connectors() -> Array:
	var lanes: Array = []
	for id: String in HOMES:
		var d: Dictionary = HOMES[id]
		var start: Vector2 = d.road
		var end: Vector2 = d.bay
		lanes.append({"line": PackedVector2Array([start, end]), "bounds": Rect2(start, Vector2.ONE * 0.1).expand(end)})
	return lanes
