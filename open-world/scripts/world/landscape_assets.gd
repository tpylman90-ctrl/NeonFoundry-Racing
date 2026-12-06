extends RefCounted
## Small shared meshes: textured bark, alpha-tested hand-authored sprigs, and fractured stone.
const BARK := preload("res://assets/city/landscape/bark.jpg")
const NEEDLE := preload("res://assets/city/landscape/needle.png")
const LEAF := preload("res://assets/city/landscape/leaf.png")
const STONE := preload("res://assets/city/landscape/sediment.jpg")
const HEIGHT := {"pine_tall":9.0,"pine_bent":7.0,"oak_full":6.1,"oak_split":5.2,"juniper":2.2,"yucca":1.42,"rock":1.65,"scree":.42}
static var bank := {}
static var mats := {}

static func _mat(id: String, t: Texture2D = null, foliage: bool = false) -> StandardMaterial3D:
    if mats.has(id):
        return mats[id]
    var m := StandardMaterial3D.new()
    m.resource_name=id
    m.vertex_color_use_as_albedo=true
    m.albedo_texture=t
    m.roughness=.96
    if foliage:
        m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
        m.alpha_scissor_threshold=.31
        m.cull_mode=BaseMaterial3D.CULL_DISABLED
        m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
        m.backlight_enabled=true
        m.backlight=Color(.11,.14,.072)
    mats[id]=m
    return m

static func _builder() -> SurfaceTool:
    var builder := SurfaceTool.new()
    builder.begin(Mesh.PRIMITIVE_TRIANGLES)
    return builder

static func _tri(b: SurfaceTool,a: Vector3,c: Vector3,d: Vector3,tint: Color,uv0 := Vector2.ZERO,uv1 := Vector2.RIGHT,uv2 := Vector2.DOWN) -> void:
    var n := (d-a).cross(c-a).normalized()
    for row in [[a,uv0],[c,uv1],[d,uv2]]:
        b.set_normal(n)
        b.set_color(tint)
        b.set_uv(row[1])
        b.add_vertex(row[0])

static func _branch(b: SurfaceTool,a: Vector3,z: Vector3,r0: float,r1: float,shade: Color,sides: int=6) -> void:
    var up := (z-a).normalized()
    var s := (Vector3.FORWARD if absf(up.z)<.95 else Vector3.RIGHT).cross(up).normalized()
    var t := up.cross(s)
    for i in sides:
        var q := TAU*float(i)/sides
        var w := TAU*float(i+1)/sides
        var side0 := s*cos(q)+t*sin(q)
        var side1 := s*cos(w)+t*sin(w)
        var c := shade.darkened(float((i*3)%4)*.05)
        var u0 := float(i)/sides
        var u1 := float(i+1)/sides
        var v := a.distance_to(z)*.63
        _tri(b,a+side0*r0,z+side0*r1,a+side1*r0,c,Vector2(u0,0),Vector2(u0,v),Vector2(u1,0))
        _tri(b,a+side1*r0,z+side0*r1,z+side1*r1,c,Vector2(u1,0),Vector2(u0,v),Vector2(u1,v))

static func _sprig(b: SurfaceTool,a: Vector3,v: Vector3,wide: Vector3,tint: Color) -> void:
    var p := a-wide*.5
    var q := a+wide*.5
    var r := p+v
    var s := q+v
    _tri(b,p,r,q,tint,Vector2(0,1),Vector2(0,0),Vector2(1,1))
    _tri(b,q,r,s,tint,Vector2(1,1),Vector2(0,0),Vector2(1,0))

static func _canopy(id: String) -> ArrayMesh:
    var wood := _builder()
    var leaf := _builder()
    var rng := RandomNumberGenerator.new()
    rng.seed=abs(id.hash())+26
    var tall: float=HEIGHT[id]
    var pine := id.begins_with("pine")
    var scrub := id=="juniper"
    var bend := .38 if id in ["pine_bent","oak_split","juniper"] else .10
    var trunk_end := Vector3(tall*bend*.23,tall*.96,tall*bend*.19)
    var a := Vector3.ZERO
    var r0 := tall*(.035 if pine else .052)
    for j in range(1,6):
        var u := float(j)/5.
        var tip := Vector3(trunk_end.x*u*u,tall*u*.985,trunk_end.z*u*u)
        _branch(wood,a,tip,r0*(1.-(u-.2)*.94),r0*(1.-u*.94),Color("#ad9a7a"),7)
        a=tip
    var stages := 11 if pine else (4 if scrub else 7)
    for j in stages:
        var u := float(j)/float(stages-1)
        var y := tall*lerpf(.28 if pine else .42,.94,u)
        var radius := tall*lerpf(.27,.045,pow(u,1.27)) if pine else tall*(.22+.12*sin(u*PI))
        for i in (5 if scrub else 6):
            var yaw := TAU*float(i)/(5. if scrub else 6.)+rng.randf_range(-.24,.24)+j*.86
            var dir := Vector3(sin(yaw),0.,cos(yaw))
            var side := Vector3(dir.z,0.,-dir.x)
            var base := Vector3(trunk_end.x*u*u,y,trunk_end.z*u*u)
            var reach := radius*rng.randf_range(.79,1.14)
            var axis := dir*reach+Vector3.UP*reach*(-.24 if pine else .47)
            var end := base+axis
            _branch(wood,base,end,r0*(.23 if pine else .42)*(1.-u*.61),.011,Color("#9e8b73"),5)
            for tuft in range(2 if pine else 3):
                var t0 := (.18+tuft*.26)
                var twig := base+axis*t0
                var length := reach*maxf(.36,1.12-tuft*.16)
                var skew := (float(tuft)-1.)*rng.randf_range(.18,.67)
                var branch := (dir+side*skew+Vector3.UP*(.08 if pine else .7)).normalized()*length
                var tint := Color("#afbd98").lerp(Color.WHITE,rng.randf_range(0.,.76)).darkened((1.-u)*.20)
                _sprig(leaf,twig,branch,(side+Vector3.UP*rng.randf_range(-.72,.72))*length*(1.08 if pine else 1.37),tint)
                _sprig(leaf,twig+branch*.08,branch*.91,(side*.63+Vector3.UP)*length*.85,tint.lightened(.13))
    var mesh := wood.commit()
    mesh.surface_set_material(0,_mat("Scanned bark",BARK))
    leaf.commit(mesh)
    mesh.surface_set_material(1,_mat("Needle sprays" if pine or scrub else "Broadleaf sprays",NEEDLE if pine or scrub else LEAF,true))
    return mesh

static func _blade() -> ArrayMesh:
    var b := _builder()
    var rng := RandomNumberGenerator.new()
    rng.seed=741
    for i in range(25):
        var angle := float(i)*2.39996
        var d := Vector3(sin(angle),0.,cos(angle))
        var side := Vector3(d.z,0,-d.x)
        var k := rng.randf_range(.28,.88)
        var h := rng.randf_range(.48,1.42)
        var mid := d*k*.48+Vector3.UP*h*.63
        var tip := d*k+Vector3.UP*h
        var tint := Color("#899178").lerp(Color("#acb378"),rng.randf())
        _tri(b,Vector3.ZERO,mid+side*.064,tip,tint.darkened(.12))
        _tri(b,Vector3.ZERO,tip,mid-side*.064,tint)
        _tri(b,Vector3.ZERO,tip,mid+side*.064,tint.darkened(.23))
        _tri(b,Vector3.ZERO,mid-side*.064,tip,tint.darkened(.18))
    var mesh := b.commit()
    mesh.surface_set_material(0,_mat("Dry rosette"))
    return mesh

static func _stone(id: String) -> ArrayMesh:
    var b := _builder()
    var rng := RandomNumberGenerator.new()
    rng.seed=853 if id=="rock" else 1041
    var s := 9
    var rings: Array[PackedVector3Array]=[]
    var height: float=HEIGHT[id]
    for j in range(4):
        var line := PackedVector3Array()
        for i in s:
            var phi := -TAU*float(i)/s+float(j)*.22
            var rad: float=[.89,1.12,.84,.31][j]*rng.randf_range(.76,1.18)
            line.append(Vector3(cos(phi)*rad*1.17,float(j)*height*.31+rng.randf_range(-.16,.18)*height,sin(phi)*rad*.83))
        rings.append(line)
    for j in range(3):
        for i in s:
            var k := (i+1)%s
            var a := rings[j][i]
            var c := rings[j+1][i]
            var d := rings[j][k]
            var e := rings[j+1][k]
            var shade := Color.WHITE.darkened(rng.randf_range(.05,.31))
            _tri(b,a,c,d,shade,Vector2(0,0),Vector2(.1,.57),Vector2(.53,.12))
            _tri(b,d,c,e,shade.lightened(.06),Vector2(.53,.12),Vector2(.1,.57),Vector2(.62,.72))
    for i in s:
        _tri(b,rings[3][i],Vector3(0,height,0),rings[3][(i+1)%s],Color("#cac9c1"))
    var mesh := b.commit()
    mesh.surface_set_material(0,_mat("Scanned sediment",STONE))
    return mesh

static func _distant(id: String) -> ArrayMesh:
    var b := _builder()
    var h: float=HEIGHT[id]
    var pine := id.begins_with("pine")
    if pine:
        _branch(b,Vector3.ZERO,Vector3.UP*h*.83,h*.029,h*.009,Color("#6c6253"),5)
        for i in range(5):
            var t := float(i)/5.
            var w := h*lerpf(.26,.051,t)
            var y := h*lerpf(.30,.88,t)
            var mid := Vector3(sin(i*3.2)*.23,y,cos(i*3.2)*.22)
            _branch(b,mid,mid+Vector3.UP*h*.205,w,.045,Color("#3d5a3f").lightened(t*.20),7)
    else:
        _branch(b,Vector3.ZERO,Vector3.UP*h*.88,h*.047,h*.019,Color("#6e6253"),6)
        for j in range(7):
            var dir := Vector3(sin(j*2.39),0.,cos(j*2.39))
            var base := dir*h*.19+Vector3.UP*h*(.52+float(j%3)*.11)
            _branch(b,base,base+Vector3.UP*h*.12,h*.167,h*.177,Color("#46663a"),7)
            _branch(b,base+Vector3.UP*h*.12,base+Vector3.UP*h*.26,h*.177,.029,Color("#567848"),7)
    var mesh := b.commit()
    mesh.surface_set_material(0,_mat("Distant canopy"))
    return mesh

static func _instances(host: Node3D,id: String,rows: Array,mesh: Mesh) -> MultiMeshInstance3D:
    var multi := MultiMesh.new()
    multi.transform_format=MultiMesh.TRANSFORM_3D
    multi.use_colors=true
    multi.mesh=mesh
    multi.instance_count=rows.size()
    for i in rows.size():
        multi.set_instance_transform(i,rows[i][0])
        multi.set_instance_color(i,rows[i][1])
    var node := MultiMeshInstance3D.new()
    node.name=id
    node.multimesh=multi
    node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    host.add_child(node)
    return node

static func mesh_for(id: String) -> ArrayMesh:
    if not bank.has(id):
        bank[id]=_blade() if id=="yucca" else (_stone(id) if id in ["rock","scree"] else _canopy(id))
    return bank[id]

static func mount(host: Node3D,plants: Dictionary,use_lod: bool = false) -> int:
    var count := 0
    for id: String in plants:
        var rows: Array=plants[id]
        if rows.is_empty():
            continue
        var node := _instances(host,id,rows,mesh_for(id))
        if use_lod and (id.begins_with("pine") or id.begins_with("oak")):
            if not bank.has(id+"_distance"):
                bank[id+"_distance"]=_distant(id)
            node.visibility_range_end=182.
            var low := _instances(host,id+"_distance",rows,bank[id+"_distance"])
            low.visibility_range_begin=182.
        count+=rows.size()
    return count
