extends RefCounted
## Untimed local work, separate from races and the original timed courier.
const SITES := preload("res://scripts/world/roadside_districts.gd")
const GREEN := preload("res://scripts/world/greenways.gd")
const TOWN := preload("res://scripts/world/townships.gd")
const VEHICLES := ["dunbar_yard_tug","dock_runner","shift_boss"]
const PICKUP := SITES.ORCHARD
const DROPOFF := SITES.QUARRY
const PAY := 260
const RADIUS := 4.0

var carrying := false
var bays: Dictionary = {}

func index(lanes: Array) -> void:
	bays.clear()
	for row: Dictionary in lanes:
		if not SITES.STOPS.has(row.name) and not TOWN.SITES.has(row.name) and not GREEN.SITE.has(row.name): continue
		var line: PackedVector2Array = row.line
		var end := line[-1]
		var outward: Vector2 = (row.site as Vector2).direction_to(end)
		bays[row.name] = {"at":end,"side":Vector2(outward.y,-outward.x)}

func nearby(p: Vector2) -> String:
	for title: String in bays:
		if p.distance_squared_to(bays[title].at)<RADIUS*RADIUS: return title
	return ""

func target(p: Vector2, vehicle: String) -> String:
	var site := nearby(p)
	if carrying:
		return "service:finish" if site==DROPOFF else "service:cancel" if site==PICKUP else ""
	if site!=PICKUP or not bays.has(DROPOFF): return ""
	return "service:start" if vehicle in VEHICLES else "service:brief"

func apply(action: String, p: Vector2, profile) -> String:
	# Validate location and craft again before any profile mutation.
	if action!=target(p,profile.craft): return ""
	match action:
		"service:brief": return "Use a Yard Tug, Dock Runner or Shift Boss for this haul."
		"service:start":
			carrying=true
			return "Pump seals loaded. Deliver to Quarry Hills Scale. No timer."
		"service:finish":
			if not profile.earn(PAY): return "Couldn’t save the reward. Try unloading again."
			carrying=false
			return "Parts delivered · +%d CR"%PAY
		"service:cancel":
			carrying=false
			return "Parts returned to the Orchard Stand."
	return ""

func gate() -> Vector2:
	return bays[DROPOFF].at if carrying and bays.has(DROPOFF) else Vector2.ZERO
