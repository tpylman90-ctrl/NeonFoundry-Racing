extends RefCounted
## Shared region routes in metres (X/Z). Each named route is independently styled.
const HOME_W := -555.
const HOME_N := 1125.
const WEST := -1860.
const NORTH := 1680.
const START := Vector2(-1400,469)
const JUNCTIONS := [Vector2(-555,348),Vector2(-555,932),Vector2(-355,1125)]
const ROUTES := {
    "Cedar Avenue": [20., "avenue", [[-540,348],[-685,348],[-895,348],[-1040,407]]],
    "Cedar Lane": [13., "local", [[-685,348],[-685,235],[-895,235],[-895,348],[-895,540],[-685,540],[-685,348]]],
    "Cedar Farm Lane": [10.0, "local", [[-895,235],[-981,232],[-1034,270],[-1055,321],[-1040,407]]],
    "Foundry Beltway": [25., "express", [[-1040,407],[-1120,505],[-1120,736],[-1080,932],[-930,1075],[-760,1130]]],
    "Ironworks Drive": [19., "avenue", [[-540,932],[-690,932],[-860,932],[-1038,932],[-1080,932]]],
    "Freight Spur": [14., "local", [[-1120,736],[-900,736],[-690,736],[-690,932],[-690,1035]]],
    "Market Street": [16., "local", [[-690,736],[-685,540]]],
    "Salt Flats Highway": [22., "desert", [[-1120,736],[-1230,694],[-1320,620],[-1320,540],[-1320,469],[-1400,469]]],
    "Redline Park Circuit": [21., "race", [[-1400,469],[-1550,469],[-1690,469],[-1769,530],[-1769,644],[-1713,755],[-1630,760],[-1580,694],[-1525,705],[-1460,780],[-1375,800],[-1330,745],[-1360,645],[-1440,554],[-1400,469]]],
    "Juniper Pass": [13.5, "ridge", [[-760,1130],[-895,1150],[-1060,1140],[-1220,1195],[-1240,1285],[-1160,1340],[-1030,1335],[-1005,1410],[-1120,1475],[-1010,1550],[-830,1550],[-704,1475],[-656,1360],[-582,1280]]],
    "Summit Parkway": [24., "express", [[-760,1130],[-670,1205],[-582,1280],[-355,1280],[-120,1280],[88,1280],[400,1280]]],
    "Crown Boulevard": [20., "avenue", [[-355,1110],[-355,1210],[-355,1280],[-355,1420],[-120,1420],[88,1420],[400,1420],[400,1280]]],
    "Crown Promenade": [15., "local", [[88,1280],[88,1420],[88,1530],[-120,1530],[-120,1420],[-120,1280]]],
    "Juniper Lookout Access": [8.6,"local", [[-704,1475],[-699,1490],[-706,1505],[-719,1510]]],
    "Crown School Lane": [9.4,"local", [[-120,1280],[-148,1290],[-201,1293],[-240,1310]]],
    "Crown Market Court": [10.0,"local", [[-355,1210],[-318,1210],[-228,1209],[-168,1210],[-148,1210],[-140,1202],[-148,1194],[-160,1194],[-168,1210]]],
    "Ironworks Loading Gate": [8.2,"local", [[-1038,932],[-1038,925],[-1038,917]]]
}
const PINS := {
    "CE": [Vector2(-775,345),Color("#b4d39d")],
    "IR": [Vector2(-870,889),Color("#dfa379")],
    "RP": [START,Color("#ffc66e")],
    "JP": [Vector2(-1155,1375),Color("#b5cfff")],
    "CQ": [Vector2(50,1365),Color("#e2a4d8")]
}

static func outside(p: Vector2) -> bool:
    return p.x < -553. or p.y > 1123.

static func altitude(p: Vector2) -> float:
    # Flat approach roads, short ground swells in the flats and a low, drivable grade on the ridge.
    var desert := smoothstep(1190.,1500.,-p.x)*(1.-smoothstep(850.,960.,p.y))
    var dunes := desert*(2.2+sin(p.x*.013+p.y*.007)*1.3+sin(p.y*.029)*.9)
    var ridge := smoothstep(600.,935.,-p.x)*smoothstep(1010.,1250.,p.y)
    var shadow := Vector2((p.x+1100.)/410.,(p.y-1440.)/355.)
    var foothill := 64.*exp(-shadow.length_squared())*ridge
    var peak := Vector2((p.x+1408.)/174.,(p.y-1510.)/166.)
    var outcrop := 106.*exp(-peak.length_squared())*ridge
    var crest := Vector2((p.x+1225.)/137.,(p.y-1660.)/130.)
    return dunes+foothill+outcrop+83.*exp(-crest.length_squared())*ridge+ridge*(sin(p.x*.017+p.y*.014)*2.1)

static func elevation(p: Vector2) -> float:
    return altitude(p)+minf(.14,maxf(maxf(-p.x-550.,p.y-1120.),0.)*.028)

static func district(p: Vector2) -> String:
    if p.x < -1235. and p.y<875.:
        return "REDLINE PARK" if p.x < -1360. else "SALT FLATS"
    if p.x < -610. and p.y>1140.:
        return "JUNIPER PASS"
    if p.y>1120.:
        return "CROWN QUARTER"
    if p.y>675.:
        return "IRONWORKS"
    return "CEDAR WARD"

static func point(raw: Array) -> Vector2:
    return Vector2(raw[0],raw[1])

static func neighbors_at(needle: Vector2) -> int:
    var count := 0
    for key in ROUTES:
        for raw in ROUTES[key][2]:
            if point(raw)==needle:
                count+=1
    return count

static func path(key: String) -> PackedVector2Array:
    var line: Array=ROUTES[key][2]
    var out := PackedVector2Array([point(line[0])])
    for i in range(1,line.size()-1):
        var p := point(line[i])
        var a := point(line[i-1])
        var b := point(line[i+1])
        var inset := minf(39.,minf(p.distance_to(a),p.distance_to(b))*.35)
        # Preserve the authored centre of intersections shared by other routes.
        if neighbors_at(p)>1:
            out.append(p)
            continue
        var entry := p.move_toward(a,inset)
        var exit := p.move_toward(b,inset)
        out.append(entry)
        for j in range(1,9):
            var t := float(j)/8.
            out.append(entry.lerp(p,t).lerp(p.lerp(exit,t),t))
    out.append(point(line[-1]))
    return out

static func length(points: PackedVector2Array) -> float:
    var meters := 0.
    for i in range(1,points.size()):
        meters+=points[i-1].distance_to(points[i])
    return meters

static func race_gates() -> PackedVector2Array:
    # Distributed along the actual asphalt, including the tight infield.
    var result := PackedVector2Array()
    var points := path("Redline Park Circuit")
    var step := length(points)/12.
    var mark := step
    var passed := 0.
    for i in range(1,points.size()):
        var span := points[i-1].distance_to(points[i])
        while passed+span>=mark and result.size()<11:
            result.append(points[i-1].lerp(points[i],(mark-passed)/span))
            mark+=step
        passed+=span
    result.append(START)
    return result
