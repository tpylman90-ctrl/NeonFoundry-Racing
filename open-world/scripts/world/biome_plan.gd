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
const FOREST := [Vector4(-5520,2740,430,1130),Vector4(-5460,3957,305,320),Vector4(-5310,4175,305,261),Vector4(-4720,4210,530,510),Vector4(-3900,4890,585,320),Vector4(-2360,1810,610,425),Vector4(-3380,2870,380,405)]
const FIELDS := [Rect2(-4990,3145,255,222),Rect2(-4230,3125,250,235),Rect2(-3085,2500,268,240),Rect2(-4915,3430,214,185)]
const FIELD_COLORS := [Color("#6f823b"),Color("#a78b49"),Color("#727c44"),Color("#879353")]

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
	if p.x > -1630.: return 0.0
	var woods := 0.0
	for patch: Vector4 in FOREST:
		var s := (p-Vector2(patch.x,patch.y))/Vector2(patch.z,patch.w)
		woods = maxf(woods,1.0-smoothstep(.51,1.02,s.length()))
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
		tint = tint.lerp(FIELD_COLORS[field],.83)
	tint = tint.lerp(Color("#c39361").lerp(Color("#a9754f"),mottled),desert(p))
	if COAST.has_point(p) and p.x>1190.:
		var edge:=coast_z(p.x)-p.y
		var dunes:=1.-smoothstep(41.,135.,edge)
		var dry:=smoothstep(3.,27.,edge)
		tint=tint.lerp(Color("#a69b7d").lerp(Color("#d5bb87"),dry),dunes)
	var mouth := upper_gap(p) if UPPER.has_point(p) else INF
	tint=tint.lerp(Color("#687052").lerp(Color("#786d51"),mottled),.80*(1.-smoothstep(9.,32.,mouth)))
	return tint
