extends RefCounted
## Shape-authored mini fleet. Opaque vertex color, one surface per commuter/vehicle.
const SURFACE := preload("res://assets/city/commuter.gdshader")
const BLACK := Color("#182731")
const GLASS := Color("#334c5b")
const GRAY := Color("#83949b")
const AMBER := Color("#ffbb75")
const CYAN := Color("#a4d9ed")
const RED := Color("#ed5745")
static var bank := {}

static func mesh(id: String) -> ArrayMesh:
    if bank.has(id):
        return bank[id]
    var s := SurfaceTool.new()
    s.begin(Mesh.PRIMITIVE_TRIANGLES)
    var person := id.begins_with("walker")
    if person:
        _person(s,id=="walker_b")
    else:
        _roadcraft(s,id)
    var result := s.commit()
    var mat := ShaderMaterial.new()
    mat.shader=SURFACE
    mat.set_shader_parameter("walk_cycle",person)
    result.surface_set_material(0,mat)
    bank[id]=result
    return result

static func _face(s: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,color: Color,light: float) -> void:
    var normal := (c-a).cross(b-a).normalized()
    for p in [a,b,c]:
        s.set_normal(normal)
        s.set_color(Color(color.r,color.g,color.b,light))
        s.add_vertex(p)

static func _section(s: SurfaceTool,p: Vector3,dim: Vector3,bevel: float,bottom: float,top: float,tint: Color,light: float = 0.) -> void:
    var x := dim.x*.5
    var z := dim.z*.5
    var y := dim.y*.5
    var r := minf(bevel,minf(x,z)*.63)
    var shape := [Vector2(-x+r,-z),Vector2(x-r,-z),Vector2(x,-z+r),Vector2(x,z-r),Vector2(x-r,z),Vector2(-x+r,z),Vector2(-x,z-r),Vector2(-x,-z+r)]
    for i in 8:
        var u: Vector2=shape[i]
        var v: Vector2=shape[(i+1)%8]
        var lb := p+Vector3(u.x*bottom,-y,u.y*bottom)
        var rb := p+Vector3(v.x*bottom,-y,v.y*bottom)
        var lt := p+Vector3(u.x*top,y,u.y*top)
        var rt := p+Vector3(v.x*top,y,v.y*top)
        var face := tint.lightened(.08 if i%2==1 else .0)
        _face(s,lb,rb,lt,face,light)
        _face(s,rb,rt,lt,face,light)
        _face(s,p+Vector3.UP*y,lt,rt,tint.lightened(.15),light)
        _face(s,p+Vector3.DOWN*y,rb,lb,tint.darkened(.13),light)

static func _roadcraft(s: SurfaceTool,id: String) -> void:
    var bus := id=="shuttle"
    var van := id=="service"
    var w := 2.22 if bus else (1.73 if van else 1.58)
    var l := 5.72 if bus else (3.68 if van else 3.07)
    var skin := Color("#789183") if bus else (Color("#9c9082") if van else Color("#8294ad"))
    _section(s,Vector3(0,.27,0),Vector3(w,.42,l),.34,.92,1.,BLACK)
    _section(s,Vector3(0,.51,0),Vector3(w*.95,.31,l*.98),.27,1.,.92,skin)
    for side: float in [-1.,1.]:
        _section(s,Vector3(side*w*.44,.19,0),Vector3(w*.17,.30,l*.83),.12,.87,1.,GRAY.darkened(.22))
        _section(s,Vector3(side*w*.50,.17,l*.25),Vector3(.055,.083,l*.25),.018,.89,1.,CYAN,.23)
        _section(s,Vector3(side*w*.29,.47,-l*.494),Vector3(w*.27,.093,.087),.031,.95,.97,CYAN,.83)
        _section(s,Vector3(side*w*.31,.48,l*.496),Vector3(w*.18,.085,.068),.025,.95,.97,RED,.86)
    if bus or van:
        _section(s,Vector3(0,1.005,.16),Vector3(w*.91,.91,l*.83),.30,1.,.93,skin.lightened(.13))
        _section(s,Vector3(0,1.06,-l*.413),Vector3(w*.68,.46,.11),.081,1.,.96,GLASS)
        _section(s,Vector3(0,.73,-l*.425),Vector3(w*.57,.095,.075),.019,.97,1.,AMBER,.44 if bus else .13)
        for edge: float in [-1.,1.]:
            for j in (5 if bus else 2):
                var z := (j-2)*l*.137 if bus else (.03-j*.19)*l
                _section(s,Vector3(w*.436*edge,1.10,z),Vector3(.078,.36,l*.105 if bus else l*.17),.026,.99,.97,GLASS)
            _section(s,Vector3(w*.451*edge,.83,.36),Vector3(.053,.070,l*.64),.023,1.,1.,Color("#c0ad8c"))
        for j in (3 if bus else 2):
            _section(s,Vector3(0,1.483,(j-1)*.69),Vector3(w*.55,.16,l*.109),.13,1.,.85,GRAY)
        if van:
            _section(s,Vector3(0,1.12,l*.413),Vector3(w*.85,.55,.045),.07,1.,1.,BLACK.lightened(.15))
    else:
        _section(s,Vector3(0,.78,.04),Vector3(w*.76,.47,l*.59),.29,1.,.58,GLASS)
        _section(s,Vector3(0,1.036,.145),Vector3(w*.48,.075,l*.28),.13,1.,.96,skin)
        for j in range(4):
            _section(s,Vector3(0,.66,.67+j*.079),Vector3(w*.61,.065,.042),.022,1.,.95,BLACK)

static func _person(s: SurfaceTool,coat: bool) -> void:
    var wear := Color("#a48660") if coat else Color("#547881")
    var dark := Color("#354452")
    var skin := Color("#b28f74") if coat else Color("#a47563")
    _section(s,Vector3(0,1.23,0),Vector3(.48,.54,.26),.082,1.,.84,wear)
    _section(s,Vector3(0,1.61,-.014),Vector3(.22,.236,.21),.069,.93,.86,skin)
    _section(s,Vector3(0,1.72,.024),Vector3(.23,.093,.222),.065,1.,.80,dark.darkened(.24))
    for k: float in [-1.,1.]:
        _section(s,Vector3(k*.112,.475,0),Vector3(.166,.83,.168),.045,.79,1.,dark)
        _section(s,Vector3(k*.115,.065,-.054),Vector3(.163,.10,.25),.046,1.,.92,dark.darkened(.28))
        _section(s,Vector3(k*.297,1.178,0),Vector3(.108,.414,.145),.032,.87,1.,wear.darkened(.14))
        _section(s,Vector3(k*.309,.925,-.028),Vector3(.085,.113,.109),.027,1.,.86,skin)
    _section(s,Vector3(0,1.26,.157),Vector3(.27,.32,.116),.055,.94,1.,Color("#55606a"))
    _section(s,Vector3(0,1.21,.219),Vector3(.21,.038,.032),.012,1.,1.,AMBER,.3)
