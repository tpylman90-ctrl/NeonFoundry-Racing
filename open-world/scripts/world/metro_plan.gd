extends RefCounted

const BIOMES := preload("res://scripts/world/biome_plan.gd")
const FORGE_SITES = preload("res://scripts/world/forge_sites.gd")
const WEST: = -5720.0
const EAST: = 2800.0
const NORTH: = 5300.0
const TILE: = 256.0
const JUNIPER_RIVER_OVERLOOK := Vector2(-690,3268)
const BASE_W: = -1872.0
const BASE_N: = 1700.0
const BASE_E: = 565.0
const DOMAINS: = [
	Rect2(WEST, 150.0, BASE_W - WEST, NORTH - 150.0), 
	Rect2(BASE_W, BASE_N, EAST - BASE_W, NORTH - BASE_N), 
	Rect2(BASE_E, 1125.0, EAST - BASE_E, BASE_N - 1125.0)
]
const ROUTES: = {
	"South Prairie Express": [28.0, "express", [[-1040, 407], [-1310, 304], [-1780, 293], [-2200, 350], [-2730, 610], [-3175, 990], [-3540, 1260], [-4100, 1260], [-4660, 1260]]], 
	"North Foundry Parkway": [26.0, "express", [[400, 1280], [790, 1440], [1030, 1780], [1110, 2180], [1050, 2530]]], 
	"Juniper Connector": [21.0, "avenue", [[-582, 1280], [-590, 1580], [-730, 1920], [-970, 2240], [-1340, 2450], [-1640, 2650], [-1880, 2900]]], 
	"Outer Metro Loop": [32.0, "express", [[-4660, 1260], [-5110, 1680], [-5220, 2300], [-5260, 3000], [-5140, 3730], [-5020, 3900], [-4680, 4280], [-4100, 4480], [-3450, 4670], [-2520, 4780], [-1630, 4770], [-880, 4780], [-120, 4660], [650, 4450], [1320, 4210], [1960, 3820], [2240, 3330], [2280, 2800], [2160, 2260], [1860, 1930], [1460, 1840], [1030, 1780]]], 
	"Cross-Metro Tollway": [29.0, "express", [[-5260, 3000], [-4470, 3040], [-3730, 3035], [-3100, 2990], [-2540, 2940], [-1880, 2900], [-1280, 2900], [-520, 2900], [90, 2900], [550, 2900], [800, 2900], [1050, 2900], [1590, 2870], [2280, 2800]]], 
	"Stockyard Freightway": [23.0, "avenue", [[-3540, 1260], [-3570, 1670], [-3700, 1970], [-3724, 2186], [-3730, 2240], [-3730, 2350], [-3730, 3035], [-3650, 3550], [-3550, 4140], [-3450, 4670]]],
	"South Yard Service Loop": [16.0, "local", [[-4100, 1260], [-4170, 1530], [-4170, 1970], [-3700, 1970], [-3400, 1970], [-3360, 1690], [-3570, 1670]]], 
	"Rail Belt Arterial": [23.0, "avenue", [[-5110, 1680], [-4660, 1840], [-4440, 2180], [-4170, 2320], [-3730, 2350], [-3210, 2320], [-2690, 2200], [-2300, 2170], [-1880, 2170], [-1340, 2450]]], 
	"West Colony Boulevard": [19.0, "avenue", [[-4660, 1260], [-4660, 1620], [-4660, 1840], [-4660, 2478], [-4660, 2600], [-4470, 3040], [-4390, 3560], [-4380, 4010], [-4100, 4480]]], 
	"Prairie Market Road": [18.0, "local", [[-5140, 3730], [-4680, 3780], [-4390, 3560], [-3940, 3540], [-3650, 3550], [-3190, 3550], [-2780, 3600], [-2320, 3620], [-1880, 3600]]], 
	"Elm Reservoir Drive": [18.0, "avenue", [[-3650, 3550], [-3480, 3800], [-3090, 4010], [-2650, 4020], [-2220, 3970], [-1880, 3600], [-1520, 3500], [-1280, 2900]]], 
	"Elm Shore Loop": [15.0, "local", [[-3190, 3550], [-2980, 3760], [-2690, 3830], [-2340, 3790], [-2320, 3620], [-2160, 3380], [-1910, 3220], [-1880, 2900]]], 
	"Oak Prairie North": [18.0, "avenue", [[-3090, 4010], [-2990, 4370], [-2520, 4780], [-2180, 4960], [-1670, 4950], [-1630, 4770], [-1640, 4420], [-1690, 4040], [-1880, 3600]]], 
	"Trinity River Parkway": [23.0, "avenue", [[-730, 1920], [-360, 2110], [-290, 2460], [-520, 2900], [-390, 3240], [-360, 3610], [-390, 3970], [-620, 4390], [-880, 4780]]], 
	"East Levee Drive": [17.0, "local", [[-290, 2460], [90, 2460], [370, 2470], [550, 2550], [550, 2900], [550, 3290], [525, 3690], [650, 4060], [650, 4450]]], 
	"Trinity Downtown Boulevard": [24.0, "avenue", [[550, 2550], [800, 2530], [1050, 2530], [1370, 2530], [1650, 2530], [1905, 2590], [2280, 2800]]], 
	"Trinity Center North": [22.0, "avenue", [[-360, 3610], [90, 3550], [525, 3690], [1050, 3690], [1510, 3690], [1960, 3820]]], 
	"Trinity Center East": [20.0, "avenue", [[1370, 2530], [1440, 2700], [1590, 2870], [1550, 3240], [1510, 3690], [1320, 4210]]], 
	"Civic Avenue": [18.0, "local", [[800, 2530], [800, 2700], [800, 2900], [800, 3120], [800, 3330], [810, 3500], [1050, 3690]]], 
	"Arts & Tower District": [18.0, "local", [[1050, 2530], [1050, 2700], [1050, 2900], [1050, 3120], [1050, 3330], [1050, 3690]]], 
	"Depot Avenue": [18.0, "local", [[550, 3290], [800, 3330], [1050, 3330], [1300, 3310], [1550, 3240], [1810, 3250], [2240, 3330]]], 
	"Museum Row": [16.0, "local", [[800, 2700], [1050, 2700], [1440, 2700]]], 
	"Market Station Road": [16.0, "local", [[800, 3120], [1050, 3120], [1330, 3110], [1550, 3240]]], 
	"University Belt": [19.0, "avenue", [[650, 4060], [1000, 4050], [1320, 4210], [1670, 4490], [1880, 4650], [2200, 4580], [2270, 4180], [1960, 3820]]], 
	"Aviation Commerce Route": [26.0, "express", [[2160, 2260], [2450, 2190], [2580, 1880], [2550, 1600], [2250, 1480], [1810, 1510], [1460, 1840]]], 
	"Aerodrome Approach": [12.0, "local", [[2250, 1480], [2245, 1554], [2226, 1618], [2225, 1665]]], 
	"Airfield Cargo Loop": [20.0, "avenue", [[2450, 2190], [2590, 2400], [2590, 2640], [2420, 2800], [2280, 2800]]], 
	"Hollow Creek Lane": [11.5, "park", [[-4660, 2600], [-4694, 2587], [-4728, 2560], [-4773, 2556]]], 
	"Hollow Creek Park Loop": [9.0, "park", [[-4773, 2556], [-4820, 2582], [-4879, 2554], [-4895, 2514], [-4873, 2473], [-4806, 2464], [-4765, 2499], [-4773, 2556]]], 
	"Elm Bend Camp Road": [11.5, "park", [[-3190, 3550], [-3217, 3570], [-3250, 3608], [-3273, 3637]]], 
	"Elm Bend Park Loop": [9.0, "park", [[-3273, 3637], [-3224, 3660], [-3206, 3710], [-3238, 3751], [-3308, 3757], [-3353, 3727], [-3348, 3671], [-3273, 3637]]], 
	"Prairie Ridge Byway": [13.0, "local", [[-3940, 3540], [-4032, 3650], [-4050, 3810], [-3973, 3965], [-3930, 4140], [-3976, 4332], [-4100, 4480]]], 
	"Quarry Hills Road": [12.5, "local", [[-3550, 4140], [-3430, 4220], [-3297, 4248], [-3229, 4332], [-3233, 4470], [-3309, 4587], [-3450, 4670]]], 
	"Willowbank Road": [12.0, "local", [[-1340, 2450], [-1240, 2625], [-1090, 2750], [-1040, 2840], [-1280, 2900]]], 
	"Meadow Run": [12.0, "local", [[-1280, 2900], [-1120, 3090], [-1085, 3320], [-1150, 3560], [-1260, 3800], [-1285, 4100], [-1210, 4350], [-1180, 4590], [-1350, 4700], [-1630, 4770]]], 
	"Cottonwood Lane": [11.0, "local", [[-1150, 3560], [-1330, 3510], [-1520, 3500]]], 
	"Eastbank Neighborhood Way": [12.0, "local", [[90, 2460], [155, 2650], [195, 2800], [90, 2900], [230, 3090], [233, 3290], [191, 3440], [90, 3550]]], 
	"Mill Creek Road": [12.0, "local", [[-360, 3610], [-230, 3820], [-140, 3980], [-72, 4175], [-35, 4350], [-120, 4660]]], 
	"Mill Creek Village Lane": [10.0, "local", [[-140, 3980], [105, 3995], [315, 3970], [474, 4015], [650, 4060]]],
	"Hollow Creek Salvage Drive": [9.0, "park", [[-4660, 2478], [-4630, 2478]]],
	"FORGE Factory Service Road": [12.0, "local", [[-3730,2240],[-3710,2240],[-3697,2240],[-3660,2240],[-3593,2240],[-3532,2240],[-3472,2240]]],
	"FORGE Visitor Court": [9.0,"local", [[-3697,2240],[-3697,2249],[-3687,2252],[-3671,2252],[-3666,2245],[-3660,2240]]],
	"FORGE Pilot Access": [9.0,"local", [[-3660,2240],[-3652,2250],[-3653,2287],[-3648,2300]]],
	"FORGE Freight Loop": [13.0,"local", [[-3724,2186],[-3709,2174],[-3688,2152],[-3645,2152],[-3552,2152],[-3502,2153],[-3480,2164],[-3478,2204],[-3472,2240]]],
	"FORGE Proving Access": [12.0, "local", [[-5020, 3900], [-4965, 3928], [-4914, 3952], [-4869, 3960], [-4838, 3960]]],
	"FORGE Proving Loop": [14.0, "test", [[-4869, 3960], [-4810, 3908], [-4710, 3908], [-4640, 3959], [-4650, 4022], [-4750, 4070], [-4850, 4058], [-4912, 4000], [-4869, 3960]]],
	"West Hollow County Lane": [11.4, "local", [[-4440, 2180], [-4370, 2305], [-4306, 2444], [-4295, 2665], [-4345, 2830], [-4470, 3040]]],
	"Prairie Orchard Way": [11.1, "local", [[-4680, 3780], [-4553, 3795], [-4492, 3892], [-4439, 3975], [-4380, 4010]]],
	"Elm Orchard Cutoff": [11.3, "local", [[-3100, 2990], [-3018, 3158], [-2930, 3308], [-2861, 3457], [-2780, 3600]]],
	"Sunbreak Coast Road": [15.0, "coast", [[2200,4580],[2345,4670],[2460,4800],[2526,4905],[2565,4954],[2630,4972],[2679,4942],[2660,4897],[2565,4954]]],
	"Red Dune Scenic Loop": [14.0, "desert", [[2240,3330],[2430,3325],[2595,3435],[2650,3680],[2635,3920],[2575,4200],[2465,4380],[2200,4580]]],
	"Westwood Forest Drive": [10.0, "gravel", [[-5140,3730],[-5278,3775],[-5385,3892],[-5396,4023],[-5280,4096],[-5170,4070],[-5020,3900]]],
	"Wetland Station Lane": [9.0, "gravel", [[-230,3820],[-342,3836],[-441,3895],[-486,3970],[-472,4032],[-388,4064],[-140,3980]]],
	"Glasswater Lake Road": [12.0, "coast", [[650,4450],[540,4572],[465,4745],[407,4825],[365,4876],[430,4870],[407,4825]]]
}
const TRAILER_PARKS: = [
	{"name": "HOLLOW CREEK TRAILER PARK", "code": "HC", "center": Vector2(-4820, 2513), "bounds": Rect2(-4920, 2434, 186, 175), "loop": "Hollow Creek Park Loop", "entry": "Hollow Creek Lane", "biome": "prairie"}, 
	{"name": "ELM BEND TRAILER PARK", "code": "EB", "center": Vector2(-3272, 3703), "bounds": Rect2(-3388, 3612, 207, 175), "loop": "Elm Bend Park Loop", "entry": "Elm Bend Camp Road", "biome": "reservoir"}
]
const PINS: = {
	"TR": [Vector2(1060, 3120), Color("#f9c681"), "TRINITY CENTER"], 
	"ST": [Vector2(-3850, 1920), Color("#e7a376"), "STOCKYARD"], 
	"EL": [Vector2(-2760, 3790), Color("#9fd3b8"), "ELM RESERVOIR"],
	"EM": [Vector2(-2325,4035),Color("#8dbeb1"),"ELM EAST MARINA"],
	"EO": [Vector2(-2780,4405),Color("#d6b48a"),"NORTH ELM OVERLOOK"],
	"UN": [Vector2(1910, 4535), Color("#d0b6e8"), "UNIVERSITY BELT"], 
	"AV": [Vector2(2270, 1850), Color("#a4cbde"), "AVIATION COMMONS"], 
	"PC": [Vector2(-4500, 3240), Color("#b8c981"), "PRAIRIE COLONIES"],
	"FG": [FORGE_SITES.FACTORY, Color("#f0b471"), "FORGE FACTORY"],
	"PG": [FORGE_SITES.PROVING, Color("#f0b471"), "FORGE PROVING GROUNDS"],
	"SG": [FORGE_SITES.GARAGE, Color("#eec980"), "HOLLOW CREEK SALVAGE"],
	"SB": [Vector2(2555,5020),Color("#e8cb99"),"SUNBREAK BEACH"],
	"GW": [Vector2(415,5015),Color("#91d2d1"),"GLASSWATER LAKE"],
	"WD": [Vector2(-5396,4023),Color("#9eb981"),"WESTWOOD FOREST"],
	"MW": [Vector2(-487,3970),Color("#93bfa8"),"MILL CREEK WETLANDS"],
	"PO": [Vector2(-4490,3835),Color("#bac597"),"PRAIRIE ORCHARD STAND"],
	"QH": [Vector2(-3354,4265),Color("#d8bd8b"),"QUARRY HILLS SCALE"],
	"DT": [Vector2(2566,3565),Color("#e3ad7d"),"RED DUNE TRAVEL STOP"],
	"WH": [Vector2(-4246,2474),Color("#dacda5"),"WEST HOLLOW COTTAGES"],
	"WE": [Vector2(-4265,2694),Color("#a8c4b4"),"WEST HOLLOW ELEMENTARY"],
	"PF": [Vector2(-3847,3489),Color("#cfc183"),"PRAIRIE RIDGE FARM"],
	"CW": [Vector2(-4025,1918),Color("#eab180"),"STOCKYARD CABLE WORKS"],
	"RS": [Vector2(-4055,2369),Color("#d7ab87"),"RAIL BELT STORES"],
	"MS": [Vector2(124,4044),Color("#d9c096"),"MILL CREEK SQUARE"],
	"MC": [Vector2(307,4042),Color("#9ed5ac"),"MILL CREEK SCHOOL"],
	"JT": [Vector2(-1045,3230),Color("#9ac28a"),"JUNIPER TRAILHEAD"],
	"JR": [JUNIPER_RIVER_OVERLOOK,Color("#8cc4b3"),"JUNIPER RIVER OVERLOOK"],
	"PW": [Vector2(-4012,4019),Color("#c9b381"),"PRAIRIE RIDGE WALK"],
	"DW": [Vector2(2490,4764),Color("#a3c7bb"),"SUNBREAK DUNE WALK"],
	"IC": [Vector2(-3750,4380),Color("#c6b9a4"),"IRONCAP ESCARPMENT"],
	"CB": [Vector2(2415,3775),Color("#e2a371"),"COPPER BASIN"],
	"JH": [Vector2(-1440,3170),Color("#c0c0a0"),"JUNIPER CHALK HILLS"],
	"WS": [Vector2(2597,3786),Color("#efd5a1"),"COPPER BASIN WIND STATION"]
}
static func extension(p: Vector2) -> float:
	return maxf(maxf(BASE_W - p.x, p.y - BASE_N), p.x - BASE_E if p.y >= 1125.0 else 0.0)
static func in_metro(p: Vector2) -> bool:
	return p.x < BASE_W or p.y > BASE_N or (p.x > BASE_E and p.y >= 1125.0)
static func river_x(z: float) -> float:
	return -870.0 + 210.0 * sin((z - 2420.0) * 0.00149) + 88.0 * sin((z - 2450.0) * 0.0031)
static func river_half(z: float) -> float:
	return 29.0 + 33.0 * exp( - pow((z - 3930.0) / 480.0, 2.0))
static func in_river(p: Vector2) -> bool:
	return p.y > 2255.0 and p.y < 4930.0 and absf(p.x - river_x(p.y)) < river_half(p.y)
static func land(p: Vector2, old: float) -> float:
	var margin: = extension(p)
	if margin <= 0.0:
		return old
	var prairie: = 8.5 + sin(p.x * 0.0021 + p.y * 0.0017) * 5.2 + sin(p.y * 0.0049 - p.x * 0.0037) * 2.25
	prairie += 12.8 * exp( - Vector2((p.x + 4200.0) / 1160.0, (p.y - 1380.0) / 1040.0).length_squared())
	prairie += 14.0 * exp( - Vector2((p.x + 3550.0) / 1080.0, (p.y - 4700.0) / 830.0).length_squared())
	var banks: = 1.0 - smoothstep(river_half(p.y) * 0.63, river_half(p.y) + 94.0, absf(p.x - river_x(p.y)))
	var flow: = smoothstep(2255.0, 2345.0, p.y) * (1.0 - smoothstep(4840.0, 4930.0, p.y))
	var lake: = 1.0 - smoothstep(0.45, 1.11, Vector2((p.x + 2710.0) / 390.0, (p.y - 3980.0) / 430.0).length())
	return lerpf(old, lerpf(prairie, -3.3, maxf(banks * flow, lake * 0.96)), smoothstep(0.0, 260.0, margin))
static func country_relief(p: Vector2, gap: float) -> float:
	if p.x > -1800.0 or p.y < 1200.0 or water(p): return 0.0
	var fields: = exp( - Vector2((p.x + 4410.0) / 775.0, (p.y - 2950.0) / 1700.0).length_squared())
	var north: = exp( - Vector2((p.x + 3610.0) / 1080.0, (p.y - 4510.0) / 390.0).length_squared())
	var shore: = exp( - Vector2((p.x + 3370.0) / 545.0, (p.y - 3740.0) / 420.0).length_squared())
	var waves: = sin(p.x * 0.0159 + p.y * 0.0058) * 1.62 + sin(p.y * 0.0141 - p.x * 0.0112) * 1.31 + cos(p.y * 0.027 - p.x * 0.0098) * 0.57
	var rolling: = waves * (fields + shore * 0.6) + north * (4.45 + 2.41 * sin(p.x * 0.018 - p.y * 0.009))
	for park in TRAILER_PARKS:
		if park.bounds.grow(22.0).has_point(p):
			rolling *= lerpf(0.22, 1.0, smoothstep(64.0, 132.0, p.distance_to(park.center)))

	var bends = Vector2((p.x + 4570.0) / 730.0, (p.y - 2730.0) / 725.0)
	var swales = (3.6 * sin(p.x * .011 + p.y * .005) + 1.12 * cos(p.y * .028)) * exp(-bends.length_squared())
	return (rolling + swales) * smoothstep(9.0, 35.0, gap)

static func water(p: Vector2) -> bool:
	return BIOMES.water_gap(p)<0.0 or in_river(p) or Vector2((p.x + 2710.0) / 328.0, (p.y - 3980.0) / 363.0).length_squared() < 1.0
static func district(p: Vector2) -> String:
	if p.x > 450.0 and p.x < 1750.0 and p.y > 2400.0 and p.y < 3810.0: return "TRINITY CENTER"
	if p.x > 1460.0 and p.y < 2460.0: return "AVIATION COMMONS"
	if p.x > 550.0 and p.y > 3920.0: return "UNIVERSITY BELT"
	if p.x < -3170.0 and p.y < 2450.0: return "STOCKYARD FREIGHT"
	if p.x < -1760.0 and p.x > -3500.0 and p.y > 3370.0: return "ELM RESERVOIR"
	if p.x < -4000.0: return "PRAIRIE COLONIES"
	return "TRINITY METROPLEX"
static func raw(v: Array) -> Vector2:
	return Vector2(v[0], v[1])
static func path(key: String, dense: bool = false) -> PackedVector2Array:
	var list: Array = ROUTES[key][2]
	var rounded: = PackedVector2Array([raw(list[0])])
	for i in range(1, list.size() - 1):
		var p: = raw(list[i])
		var shared: = false
		for other in ROUTES:
			if key != other and ROUTES[other][2].has(list[i]):
				shared = true
				break
		if shared:
			rounded.append(p)
			continue
		var a: = raw(list[i - 1])
		var b: = raw(list[i + 1])
		var cut: = minf(108.0, minf(a.distance_to(p), b.distance_to(p)) * 0.29)
		var start: = p.move_toward(a, cut)
		var end: = p.move_toward(b, cut)
		rounded.append(start)
		for j in range(1, 9):
			var u: = j / 8.0
			rounded.append(start.lerp(p, u).lerp(p.lerp(end, u), u))
	rounded.append(raw(list[-1]))
	if not dense: return rounded
	var samples: = PackedVector2Array([rounded[0]])
	for i in range(1, rounded.size()):
		var n: = maxi(1, ceili(rounded[i].distance_to(rounded[i - 1]) / 10.0))
		for j in range(1, n + 1):
			samples.append(rounded[i - 1].lerp(rounded[i], float(j) / n))
	return samples
