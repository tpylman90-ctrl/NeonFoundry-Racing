extends RefCounted
## Geography shared by terrain, scattering, and map. +Z is north.
const SEA := -0.62 # Same datum as the Trinity and Elm water.
const COAST := Rect2(1140, 4830, 1700, 490)
const UPPER := Rect2(-1025, 4750, 3320, 555)
const ELM_COVE := Rect2(-2715.,4012.,400.,170.)
const ELM_CHANNEL := [Vector2(-2626.,4109.),Vector2(-2540.,4103.),Vector2(-2476.,4096.),Vector2(-2405.,4082.)]
const MARSH := Rect2(-834, 3820, 370, 376)
const MARSH_POOLS := [Vector4(-721,3952,84,49),Vector4(-638,3992,69,53),Vector4(-591,4065,54,38)]
const WESTWOOD := Rect2(-5710, 3680, 584, 616)
const HOMES_RESERVE := Rect2(145, 4785, 592, 117)
# Dimensions are in world meters. Overlapping stands make continuous woodland;
# the gaps and clearings deliberately stay open around farms and town frontages.
const FOREST := [
	Vector4(-5520,2740,430,1130),Vector4(-5460,3957,305,320),Vector4(-5310,4175,305,261),
	Vector4(-4720,4210,530,510),Vector4(-3900,4890,585,320),Vector4(-2360,1810,610,425),
	Vector4(-3380,2870,380,405),Vector4(-5110,2150,480,590),Vector4(-4520,2050,440,345),
	Vector4(-5290,3420,410,460),Vector4(-4580,4500,480,540),Vector4(-3210,5000,420,315),
	Vector4(-2260,4555,365,270),Vector4(-2040,3300,340,415),
	Vector4(-1635,4020,260,385),Vector4(-610,4350,255,320),Vector4(135,4435,380,245),
	Vector4(1020,4560,295,240),Vector4(-1350,2155,375,260),Vector4(-384,2620,228,205)
]
# Alternating production and harvested parcels. The buffers leave usable
# headlands at each end and keep crop rows off every public lane.
const FIELDS := [
	Rect2(-4990,3145,255,222),Rect2(-4230,3125,250,235),Rect2(-3085,2500,268,240),Rect2(-4915,3430,214,185),
	Rect2(-3960,3210,229,244),Rect2(-4210,2900,320,120),Rect2(-4680,3180,150,190),
	Rect2(-2955,3060,280,220),Rect2(-2635,3100,320,340),Rect2(-2745,2340,390,295),
	Rect2(-2410,2695,330,155),Rect2(-1530,2860,190,355),Rect2(-1040,3030,225,330),
	Rect2(-1050,3675,205,260),Rect2(-28,3005,185,323),Rect2(286,4125,214,240),
	Rect2(-4410,2730,150,175),Rect2(-4875,2780,250,200),Rect2(-4280,1480,325,180)
]
const HAY_FIELDS := [1,3,5,8,10,12,15,17,18]
const FIELD_COLORS := [Color("#627635"),Color("#9f894b"),Color("#77834a"),Color("#ad9450")]

static func field_color(i: int) -> Color:
	return FIELD_COLORS[(1 if i in HAY_FIELDS else 0)+2*int(i%3==0)]

static func forest_intersects(bounds: Rect2) -> bool:
	for patch: Vector4 in FOREST:
		var radius := Vector2(patch.z,patch.w)
		if bounds.intersects(Rect2(Vector2(patch.x,patch.y)-radius,radius*2.)):
			return true
	return false

static func coast_z(x: float) -> float:
	return 5076.0 + 260.0 * (1.0 - smoothstep(1120.0, 1690.0, x)) + 31.0*sin(x*.006) + 16.0*cos(x*.012)

static func upper_z(x: float) -> float:
	return 4853.0 + 177.0*smoothstep(-935.,-485.,x) + 37.0*sin((x-220.)*.003) + 122.0*smoothstep(1260.,1870.,x)

static func upper_gap(p: Vector2) -> float:
	# A narrow channel opens into Glasswater Lake, then narrows at the outlet.
	var head := absf(p.y - upper_z(p.x))
	var basin := exp(-pow((p.x-420.0)/392.0,2.0))
	var half_width := 29.0 + basin*104.0 + 18.0*smoothstep(1370.,1770.,p.x)
	return maxf(head-half_width, maxf((-959.0-p.x)*.86, (p.x-2020.0)*.9))

static func marsh_gap(p: Vector2) -> float:
	if not MARSH.has_point(p): return INF
	var gap := INF
	for basin: Vector4 in MARSH_POOLS:
		var d := (p - Vector2(basin.x, basin.y)) / Vector2(basin.z, basin.w)
		var ripple := sin(p.x*.050+p.y*.021)*.095 + sin(p.y*.074-p.x*.023)*.053
		gap = minf(gap, (d.length() - 1.0 + ripple) * minf(basin.z, basin.w))
	return gap

static func water_gap(p: Vector2) -> float:
	var gap := minf(marsh_gap(p),elm_gap(p)-20.0)
	if UPPER.has_point(p): gap = minf(gap, upper_gap(p))
	if COAST.has_point(p) and p.x > 1180.0:
		gap = minf(gap, coast_z(p.x)-p.y)
	return gap

static func desert(p: Vector2) -> float:
	var x := p.x + sin(p.y*.007)*52.
	return smoothstep(2210.,2590.,x) * smoothstep(2880.,3250.,p.y) * (1.0-smoothstep(4330.,4650.,p.y))

static func forest(p: Vector2) -> float:
	if p.x > 1350. or p.y < 1440.: return 0.0
	var woods := 0.0
	for patch: Vector4 in FOREST:
		var d := p-Vector2(patch.x,patch.y)
		if absf(d.x)>=patch.z or absf(d.y)>=patch.w: continue
		var q := d/Vector2(patch.z,patch.w)
		woods = maxf(woods,1.0-smoothstep(.39,1.,q.length()))
	return woods

static func field_at(p: Vector2, margin: float=0.0) -> int:
	for i in FIELDS.size():
		if FIELDS[i].grow(margin).has_point(p): return i
	return -1

static func elm_gap(p:Vector2)->float:
	if not ELM_COVE.has_point(p): return INF
	var d:=INF
	for i in range(1,ELM_CHANNEL.size()):
		d=minf(d,p.distance_to(Geometry2D.get_closest_point_to_segment(p,ELM_CHANNEL[i-1],ELM_CHANNEL[i])))
	return d + sin(p.x*.041+p.y*.023)*1.6

static func ground(p: Vector2, old: float, road: float) -> float:
	var d := water_gap(p)
	var bank := clampf(d*.133,-7.,16.)
	var influence := 1.0-smoothstep(21.,100.,d)
	var desert_h := desert(p) * (4.8 + 2.35*sin(p.x*.018+p.y*.009)+1.6*cos(p.y*.021-p.x*.006))
	# Roads that skirt the beach and dunes are not reshaped.
	var bluffs:=smoothstep(2665.,2794.,p.x)*desert(p)*(7.0+10.0*pow(clampf(.5+.5*sin(p.y*.013-p.x*.02),0.0,1.0),1.7))
	var shaped:=old+(lerpf(old,SEA+bank,influence)-old+desert_h+bluffs)*smoothstep(0.,27.,road)
	var cut:=elm_gap(p)
	if cut<72.:
		var poolbed:=SEA-2.15+smoothstep(11.,68.,cut)*24.
		shaped=lerpf(shaped,minf(shaped,poolbed),smoothstep(20.,36.,road)*(1.0-smoothstep(63.,72.,cut)))
	return shaped

static func ground_color(p: Vector2, grass: Color, gap_road: float) -> Color:
	var mottled := .5+.5*sin(p.x*.034+p.y*.012)*sin(p.y*.031-p.x*.018)
	var tint := grass.lerp(Color("#53693d").lerp(Color("#3c5737"),mottled),forest(p)*.88)
	var inlet:=elm_gap(p)
	if inlet<61.:
		tint=tint.lerp(Color("#6d7352").lerp(Color("#9c8b65"),mottled),1.-smoothstep(19.,61.,inlet))
	var wet := marsh_gap(p)
	if wet < 48.0:
		tint = tint.lerp(Color("#39493b").lerp(Color("#777050"),mottled),1.0-smoothstep(9.0,48.0,wet))
	var field := field_at(p)
	if field>=0 and gap_road>16.:
		var edge: Rect2 = FIELDS[field].grow(-4.)
		var window := minf(minf(p.x-edge.position.x,edge.end.x-p.x),minf(p.y-edge.position.y,edge.end.y-p.y))
		tint = tint.lerp(field_color(field),smoothstep(0.,18.,window)*.92)
	tint = tint.lerp(Color("#c39361").lerp(Color("#a9754f"),mottled),desert(p))
	if COAST.has_point(p) and p.x>1190.:
		var edge:=coast_z(p.x)-p.y
		var dunes:=1.-smoothstep(41.,135.,edge)
		var dry:=smoothstep(3.,27.,edge)
		tint=tint.lerp(Color("#a69b7d").lerp(Color("#d5bb87"),dry),dunes)
	var mouth := upper_gap(p) if UPPER.has_point(p) else INF
	tint=tint.lerp(Color("#687052").lerp(Color("#786d51"),mottled),.80*(1.-smoothstep(9.,32.,mouth)))
	return tint
