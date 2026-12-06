extends RefCounted
## Water is traced independently of the terrain grid. Its apron runs under the
## natural bank, so the bank (not square terrain cells) defines the visible edge.
const P:=preload("res://scripts/world/metro_plan.gd")
const SURFACE:=preload("res://assets/city/trinity_water.gdshader")
const LEVEL:=-.62
const ROW:=8.0
const LAKE:=Vector2(-2710.,3980.)
const DEEP:=Color("#315e54")
const SHOAL:=Color("#6b8061")
static var shared:ShaderMaterial

static func material()->ShaderMaterial:
    if shared==null:
        shared=ShaderMaterial.new()
        shared.shader=SURFACE
    return shared

static func near_water(r:Rect2)->bool:
    return r.intersects(Rect2(-1050.,2160.,650.,2890.)) or r.intersects(Rect2(LAKE-Vector2(430,490),Vector2(860,980)))

static func distance(p:Vector2)->float:
    var to_river:=INF
    if p.y>2220. and p.y<4965.:
        to_river=absf(p.x-P.river_x(p.y))-P.river_half(p.y)
    var to_lake:=(((p-LAKE)/Vector2(328.,363.)).length()-1.)*328.
    return minf(to_river,to_lake)

static func shade(p:Vector2,h:float,grass:Color)->Color:
    var gap:=distance(p)
    if gap>110.: return grass
    var moisture:float=(1.-smoothstep(22.,103.,gap))*smoothstep(-.9,1.9,h)
    var sediment:float=(1.-smoothstep(-.56,1.45,h))*(1.-smoothstep(-2.,55.,gap))
    var fleck:=.5+.5*sin(p.x*.032+p.y*.064)*cos(p.x*.026-p.y*.039)
    var bank:=Color("#4b6142").lerp(Color("#667342"),fleck)
    return grass.lerp(bank,moisture*.93).lerp(Color("#665944"),sediment*.87)

static func profile(z:float,lake:bool)->Vector2:
    if lake:
        return Vector2(LAKE.x,410.*sqrt(maxf(0.,1.-pow((z-LAKE.y)/460.,2.))))
    return Vector2(P.river_x(z),P.river_half(z)+63.)

static func build(r:Rect2)->Array:
    var v:=PackedVector3Array()
    var n:=PackedVector3Array()
    var indices:=PackedInt32Array()
    var colors:=PackedColorArray()
    if not near_water(r): return [v,n,indices,colors]
    for lake:bool in [false,true]:
        var lo:=maxf(r.position.y,LAKE.y-460. if lake else 2200.)
        var hi:=minf(r.end.y,LAKE.y+460. if lake else 4990.)
        if hi<=lo: continue
        var rows:=PackedFloat32Array([lo])
        var z:float=(floorf(lo/ROW)+1.)*ROW
        while z<hi:
            rows.append(z)
            z+=ROW
        rows.append(hi)
        var first:=v.size()
        var previous:=false
        for j in rows.size():
            var p:=profile(rows[j],lake)
            var left:=clampf(p.x-p.y,r.position.x,r.end.x)
            var right:=clampf(p.x+p.y,r.position.x,r.end.x)
            var live:=right-left>.01
            for u in 5:
                var x:=lerpf(left,right,float(u)*.25)
                var pt:=Vector2(x,rows[j])
                var shoaling:=smoothstep(-38.,23.,distance(pt))
                colors.append(DEEP.lerp(SHOAL,shoaling))
                v.append(Vector3(x,LEVEL,rows[j]))
                n.append(Vector3.UP)
            if j>0 and (live or previous):
                for u in 4:
                    var a:=first+(j-1)*5+u
                    indices.append_array([a,a+1,a+5,a+1,a+6,a+5])
            previous=live
    return [v,n,indices,colors]
