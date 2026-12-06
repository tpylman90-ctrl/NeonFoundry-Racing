extends RefCounted
## The authored graph is the shared source for pavement, signs, tests and navigation.
const X = [-540.0, -355.0, -165.0, 0.0, 170.0, 345.0, 535.0]
const Z = [28.0, 172.0, 348.0, 540.0, 736.0, 932.0, 1110.0]
const START := Vector2(0, 10.70)
const CANAL_L := 236.0
const CANAL_R := 282.0
const SKYWAY_X := -355.0
const SKYWAY_Z := [348.0, 366.0, 414.0, 461.0, 521.0, 540.0]
const SKYWAY_Y := [0.0, 0.0, 14.0, 14.0, 0.0, 0.0]
const JUNCTION := 10.5
const GARAGE := Vector2(0, -.46)
const LABELS := ["FOUNDRY", "MERIDIAN GARDENS", "NEON EXCHANGE", "CANALWORKS", "SKYLINE HEIGHTS"]
const COLORS := [Color("#c98045"), Color("#72aa82"), Color("#ad80c7"), Color("#48adb8"), Color("#91aaca")]
const H_CUT := [Vector2i(1,1), Vector2i(4,1), Vector2i(0,3), Vector2i(2,4), Vector2i(4,5)]
const V_CUT := [Vector2i(4,1), Vector2i(2,2), Vector2i(1,3), Vector2i(5,3), Vector2i(3,4), Vector2i(2,5)]

static func cell_for(p: Vector2) -> Vector2i:
    var c := Vector2i.ZERO
    while c.x < X.size()-2 and p.x >= X[c.x+1]:
        c.x += 1
    while c.y < Z.size()-2 and p.y >= Z[c.y+1]:
        c.y += 1
    return c

static func cell_center(c: Vector2i) -> Vector2:
    return Vector2((X[c.x]+X[c.x+1])*.5,(Z[c.y]+Z[c.y+1])*.5)

static func cell_distance(p: Vector2, c: Vector2i) -> float:
    var near := Vector2(clampf(p.x, X[c.x], X[c.x+1]), clampf(p.y, Z[c.y], Z[c.y+1]))
    return p.distance_to(near)

static func district(p: Vector2) -> int:
    if p.x >= 192:
        return 3
    if p.y >= 707:
        return 4
    if p.x < -174 and p.y < 510:
        return 1
    if p.y < 317:
        return 0
    return 2

static func edge(start: Vector2, finish: Vector2, width: float, kind: String) -> Dictionary:
    return {"a":start, "b":finish, "width":width, "kind":kind}

static func edges() -> Array[Dictionary]:
    var list: Array[Dictionary] = [edge(START,Vector2(0,Z[0]),11.0,"garage")]
    for zi in Z.size():
        for xi in X.size():
            if xi < X.size()-1 and not H_CUT.has(Vector2i(xi,zi)):
                var kind := "canal" if xi==4 else ("boulevard" if zi==0 or zi==3 or zi==6 else "street")
                list.append(edge(Vector2(X[xi],Z[zi]),Vector2(X[xi+1],Z[zi]),20.0 if kind=="boulevard" else 15.5,kind))
            if zi < Z.size()-1 and not V_CUT.has(Vector2i(xi,zi)):
                var kind := "skyway" if xi==1 and zi==2 else ("boulevard" if xi==0 or xi==3 or xi==6 else "street")
                list.append(edge(Vector2(X[xi],Z[zi]),Vector2(X[xi],Z[zi+1]),20.0 if kind=="boulevard" else 15.5,kind))
    return list

static func elevation(p: Vector2) -> float:
    if absf(p.x-SKYWAY_X)>8.9 or p.y<SKYWAY_Z[0] or p.y>SKYWAY_Z[-1]:
        return 0.0
    for i in SKYWAY_Z.size()-1:
        if p.y<=SKYWAY_Z[i+1]:
            return lerpf(SKYWAY_Y[i],SKYWAY_Y[i+1],inverse_lerp(SKYWAY_Z[i],SKYWAY_Z[i+1],p.y))
    return 0.0
