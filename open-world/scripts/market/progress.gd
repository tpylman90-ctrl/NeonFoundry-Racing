extends RefCounted
const HOME: = preload("res://scripts/housing/home_catalog.gd")
const DATA: = preload("res://scripts/market/catalog.gd")
const DEFAULT_SAVE: = "user://foundry_progress_v1.cfg"
const CREDIT_CAP: = 9999999
var path: String
var redline_best: = 0.0
var balance: = 0
var owns: = {"yardbird": true, "factory": true}
var craft: = "yardbird"
var paint: = "factory"
var mods: = {"drive": 0, "stability": 0}
var placements: = {"wall": "", "pad": "", "corner": ""}
var homes: Dictionary = {}
var street_times: Dictionary = {}
var street_wins: Dictionary = {}
var career_enabled = false
var salvage = 0

func _init(save_path: String = DEFAULT_SAVE) -> void :
	path = save_path
	reload()

func reload() -> void :
	balance = 0
	redline_best = 0.0
	owns = {"yardbird": true, "factory": true}
	craft = "yardbird"
	paint = "factory"
	mods = {"drive": 0, "stability": 0}
	placements = {"wall": "", "pad": "", "corner": ""}
	homes = {}
	street_times = {}
	street_wins = {}
	salvage = 0
	if path.is_empty(): return # In-memory test session.
	var c: = ConfigFile.new()
	if c.load(path) != OK or int(c.get_value("profile", "version", 0)) != 1:
		return
	salvage = clampi(int(c.get_value("story", "salvage", 0)), 0, 8)
	redline_best = clampf(float(c.get_value("times", "redline", 0.0)), 0.0, 180.0)
	balance = clampi(int(c.get_value("profile", "credits", 0)), 0, CREDIT_CAP)
	var stock = c.get_value("profile", "owned", [])
	if stock is Array:
		for id in stock:
			if id is String and DATA.ITEMS.has(id) and DATA.ITEMS[id].kind != "upgrade":
				owns[id] = true
	var target: = str(c.get_value("profile", "craft", "yardbird"))
	if is_owned(target) and DATA.ITEMS[target].kind == "craft":
		craft = target
	target = str(c.get_value("profile", "paint", "factory"))
	if is_owned(target) and DATA.ITEMS[target].kind == "paint":
		paint = target
	for mod in mods:
		mods[mod] = clampi(int(c.get_value("upgrades", mod, 0)), 0, 2)
	for slot in placements:
		var item: = str(c.get_value("garage", slot, ""))
		if is_owned(item) and DATA.ITEMS[item].get("slot", "") == slot:
			placements[slot] = item

	for key: String in HOME.RACES:
		var time: = float(c.get_value("street_time", key, 0.0))
		var amount: = clampi(int(c.get_value("street_wins", key, 0)), 0, 99999)
		if is_finite(time) and time > 0.0 and time <= float(HOME.RACES[key].limit):
			street_times[key] = time
		if amount > 0: street_wins[key] = amount
	for key: String in HOME.HOMES:
		if not bool(c.get_value("home_" + key, "owned", false)): continue
		var cup: = str(c.get_value("home_" + key, "trophy", ""))
		homes[key] = {"upgrade": bool(c.get_value("home_" + key, "upgrade", false)), 
			"trophy": cup if street_wins.has(cup) else "", 
			"display": _valid_home_craft(str(c.get_value("home_" + key, "display", "")))}

func _valid_home_craft(id: String) -> String:
	return id if owns.has(id) and DATA.ITEMS.has(id) and DATA.ITEMS[id].kind == "craft" else ""

func buy_home(id: String) -> String:
	if not HOME.HOMES.has(id): return "Property unavailable."
	if homes.has(id): return "You already own this property."
	if career_enabled and id == "prairie_house" and career_wins() < HOME.CHAPTER_RACES.size():
		return "Finish all three district runs before the seller will accept your offer."
	var price_: int = HOME.HOMES[id].price
	if balance < price_: return "You need %d more CR." % (price_ - balance)
	var next: = _snapshot()
	next.balance -= price_
	next.homes[id] = {"upgrade": false, "trophy": "", "display": ""}
	return "Deed registered · −%d CR." % price_ if _commit(next) else "Couldn’t save. No credits were spent."

func career_wins() -> int:
	var total = 0
	for id in HOME.CHAPTER_RACES:
		if street_wins.has(id):
			total += 1
	return total

func collect_salvage(index: int) -> bool:
	if index < 0 or index >= 3 or salvage >= 8 or salvage & (1 << index):
		return false
	var next = _snapshot()
	next.salvage = salvage | (1 << index)
	return _commit(next)

func rebuild_prototype() -> bool:
	if salvage != 7:
		return false
	var next = _snapshot()
	next.salvage = 8
	next.owns["forge07"] = true
	next.craft = "forge07"
	next.paint = "factory"
	return _commit(next)

func buy_home_upgrade(id: String) -> String:
	if not homes.has(id): return "Buy the deed first."
	if homes[id].upgrade: return "Finish already installed."
	var price_: int = HOME.HOMES[id].up_price
	if balance < price_: return "You need %d more CR." % (price_ - balance)
	var next: = _snapshot()
	next.balance -= price_
	next.homes[id].upgrade = true
	return "Finish installed · −%d CR." % price_ if _commit(next) else "Couldn’t save. No credits were spent."

func assign_home_display(id: String, craft_id: String) -> bool:
	if not homes.has(id) or id != "prairie_house": return false
	if not craft_id.is_empty() and (_valid_home_craft(craft_id).is_empty() or craft_id == craft): return false
	var next: = _snapshot()
	next.homes[id].display = craft_id
	return _commit(next)

func set_home_trophy(id: String, cup: String) -> bool:
	if not homes.has(id) or ( not cup.is_empty() and not street_wins.has(cup)): return false
	var next: = _snapshot()
	next.homes[id].trophy = cup
	return _commit(next)

func record_street_run(id: String, seconds: float) -> bool:
	if not HOME.RACES.has(id) or not is_finite(seconds) or seconds <= 0.0 or seconds > float(HOME.RACES[id].limit): return false
	var next: = _snapshot()
	next.street_times[id] = minf(seconds, float(street_times.get(id, seconds)))
	next.street_wins[id] = mini(99999, int(street_wins.get(id, 0)) + 1)
	next.balance = mini(CREDIT_CAP, balance + int(HOME.RACES[id].reward))
	return _commit(next)

func is_owned(id: String) -> bool:
	return owns.has(id)

func price(id: String) -> int:
	if not DATA.ITEMS.has(id):
		return -1
	var base: int = DATA.ITEMS[id].price
	return base + 120 * int(mods.get(id, 0)) if DATA.ITEMS[id].kind == "upgrade" else base

func _snapshot() -> Dictionary:
	return {"salvage": salvage, "redline_best": redline_best, "balance": balance, "owns": owns.duplicate(), "craft": craft, "paint": paint, 
		"mods": mods.duplicate(), "placements": placements.duplicate(), 
		"homes": homes.duplicate(true), "street_times": street_times.duplicate(), "street_wins": street_wins.duplicate()}

func _commit(next: Dictionary) -> bool:
	if not path.is_empty():
		var file: = ConfigFile.new()
		file.set_value("profile", "version", 1)
		file.set_value("story", "salvage", next.salvage)
		file.set_value("times", "redline", next.redline_best)
		file.set_value("profile", "credits", next.balance)
		file.set_value("profile", "owned", next.owns.keys())
		file.set_value("profile", "craft", next.craft)
		file.set_value("profile", "paint", next.paint)
		for mod in next.mods:
			file.set_value("upgrades", mod, next.mods[mod])
		for slot in next.placements:
			file.set_value("garage", slot, next.placements[slot])
		for key in next.homes:
			for item in next.homes[key]:
				file.set_value("home_" + key, item, next.homes[key][item])
			file.set_value("home_" + key, "owned", true)
		for key in next.street_times: file.set_value("street_time", key, next.street_times[key])
		for key in next.street_wins: file.set_value("street_wins", key, next.street_wins[key])
		var tmp: = path + ".tmp"
		if file.save(tmp) != OK:
			return false
		if DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path)) != OK:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
			return false
	salvage = next.salvage
	redline_best = next.redline_best
	balance = next.balance
	owns = next.owns
	craft = next.craft
	paint = next.paint
	mods = next.mods
	placements = next.placements
	homes = next.homes
	street_times = next.street_times
	street_wins = next.street_wins
	return true

func record_redline(seconds: float) -> bool:
	if not is_finite(seconds) or seconds <= 0.0 or seconds > 180.0 or (redline_best > 0.0 and seconds >= redline_best):
		return false
	var next: = _snapshot()
	next.redline_best = seconds
	return _commit(next)

func earn(amount: int) -> bool:
	if amount <= 0:
		return false
	var next: = _snapshot()
	next.balance = mini(CREDIT_CAP, balance + amount)
	return _commit(next)

func use_item(id: String, allow_buy: bool) -> Dictionary:
	if not DATA.ITEMS.has(id):
		return {"ok": false, "message": "Item not found."}
	var item: Dictionary = DATA.ITEMS[id]
	if factory_livery() and item.kind == "paint" and id != "factory":
		return {"ok": false, "message": "%s keeps its original livery. Switch craft to use Prism finishes." % DATA.ITEMS[craft].name}
	var next: = _snapshot()
	var charge: = 0
	if item.kind == "upgrade":
		if not allow_buy or int(mods[id]) >= 2:
			return {"ok": false, "message": "Upgrade already at its maximum."}
		charge = price(id)
		next.mods[id] = int(mods[id]) + 1
	elif not is_owned(id):
		if not allow_buy:
			return {"ok": false, "message": "Buy this at Talon Motors first." if item.kind == "craft" else "Buy this at Bay & Beam first."}
		charge = price(id)
		next.owns[id] = true
	if charge > balance:
		return {"ok": false, "message": "You need %d more credits." % (charge - balance)}
	next.balance = balance - charge
	var verb: = "Equipped"
	match item.kind:
		"craft": next.craft = id
		"paint": next.paint = id
		"upgrade": verb = "Installed"
		"decor":
			var slot: String = item.slot
			if next.placements[slot] == id:
				next.placements[slot] = ""
				verb = "Stored"
			else:
				next.placements[slot] = id
				verb = "Placed"
	if not _commit(next):
		return {"ok": false, "message": "Couldn’t save. No credits were spent."}
	var suffix: = " · −%d CR" % charge if charge > 0 else ""
	return {"ok": true, "message": "%s %s%s." % [verb, item.name, suffix]}

func factory_livery() -> bool:
	return bool(DATA.ITEMS[craft].get("factory_livery", false))

func speed_factor() -> float:
	return 1.0 + 0.09 * int(mods.drive)

func acceleration_factor() -> float:
	return 1.0 + 0.13 * int(mods.drive)

func steering_factor() -> float:
	return 1.0 + 0.075 * int(mods.stability)
