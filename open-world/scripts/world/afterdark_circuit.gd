extends RefCounted
## Shared original modules. Batch once per asset in each nearby block.
const PLAN := preload("res://scripts/world/city_layout.gd")
const SHOPS := preload("res://scripts/market/street_shops.gd")
const BATCH := preload("res://scripts/world/city_batch.gd")
const KIT_SHADER := preload("res://assets/city/afterdark/kit_surface.gdshader")
const INDEX := preload("res://assets/city/afterdark/circuit.json")
const PACKS := [
    preload("res://assets/city/afterdark/Foundry_Kit.glb"),
    preload("res://assets/city/afterdark/Meridian_Kit.glb"),
    preload("res://assets/city/afterdark/Exchange_Kit.glb"),
    preload("res://assets/city/afterdark/Canal_Kit.glb"),
    preload("res://assets/city/afterdark/Skyline_Kit.glb")
]
const PREFIX := ["Foundry","Meridian","Exchange","Canal","Skyline"]
const GROUPS := [
    ["Portal",0.,0.,0.,1.,0.],["Storefront",-9.4,0.,-2.1,1.,0.],
    ["Storefront",9.4,0.,-2.,1.,0.],["Shelter",11.4,0.,3.7,.92,0.],
    ["Mast",-14.7,0.,3.6,1.05,0.],["Mast",14.8,0.,3.61,1.02,180.],
    ["Blade",-6.35,0.,4.5,.89,0.],["Utility",8.1,0.,.05,1.1,0.],
    ["Bench",4.0,0.,4.0,1.02,0.],["Planter",2.0,0.,4.03,1.06,0.],
    ["Planter",6.4,0.,4.0,1.1,5.],["Guard",-11.0,0.,3.62,1.04,0.],
    ["Kiosk",-5.6,0.,1.3,.94,12.],["Vent",3.9,0.,-2.0,1.02,0.],
    ["Bin",10.45,0.,3.5,1.0,20.],
]
const TONE := [Color("#ffcb83"),Color("#e8eeab"),Color("#ffc7f9"),Color("#acfff2"),Color("#cbe6ff")]
const STREET_DRESS := [
    ["Utility","Guard","Mast","Bin"], ["Planter","Bench","Mast","Shelter"],
    ["Kiosk","Blade","Bench","Planter"], ["Vent","Guard","Shelter","Utility"],
    ["Mast","Shelter","Blade","Bin"],
]
const PORTAL_H := [7.3,6.9,8.6,7.75,9.16]
static var palette: Array[ShaderMaterial] = []
static var meshes := {}
static var road_graph := PLAN.edges()

static func setup() -> void:
    if not meshes.is_empty():
        return
    for mode in [false,true]:
        var m := ShaderMaterial.new()
        m.shader=KIT_SHADER
        m.set_shader_parameter("emissive_strip",mode)
        m.set_shader_parameter("afterdark_field",BATCH.CIRCUIT)
        palette.append(m)
    for scene in PACKS:
        var src: Node=scene.instantiate()
        for node in src.find_children("*","MeshInstance3D",true,false):
            var mesh := node.mesh as ArrayMesh
            if mesh==null:
                continue
            for i in mesh.get_surface_count():
                var mat := mesh.surface_get_material(i)
                var strip: bool=mat!=null and String(mat.resource_name).contains("Emitter")
                mesh.surface_set_material(i,palette[int(strip)])
            meshes[String(node.name)]=mesh
        src.free()

static func set_dusk(enabled: bool) -> void:
    for m in palette:
        m.set_shader_parameter("dusk_mix",float(enabled))

static func fit(items: Dictionary, name: String, p: Vector3, yaw: float, size: float) -> bool:
    var mesh := meshes.get(name) as ArrayMesh
    if mesh==null:
        return false
    var trans := Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size),p)
    var box := trans*mesh.get_aabb()
    var inset := Vector2(box.size.x*.5,box.size.z*.5)
    if not SHOPS.outside_shops(p,inset.x+1.0,inset.y+1.0):
        return false
    if box.position.x<PLAN.CANAL_R and box.end.x>PLAN.CANAL_L:
        return false
    var center := Vector2(box.get_center().x,box.get_center().z)
    for e in road_graph:
        var a: Vector2=e.a
        var b: Vector2=e.b
        var near := Geometry2D.get_closest_point_to_segment(center,a,b)
        var along: Vector2=(b-a).normalized()
        var clearance := inset.y if absf(along.x)>.5 else inset.x
        if center.distance_to(near) < e.width*.5+maxf(clearance,.48)+.85:
            return false
    if not items.has(name):
        items[name]=[]
    items[name].append(trans)
    return true

static func plan(c: Vector2i) -> Dictionary:
    var items := {}
    var labels: Array=[]
    var pads: Array=[]
    for record in INDEX.data.corridors:
        var point := Vector2(record.center[0],record.center[1])
        if PLAN.cell_for(point)!=c:
            continue
        var d: int=record.district
        var yaw := deg_to_rad(float(record.facing))
        var frame := Basis(Vector3.UP,yaw)
        var p := Vector3(point.x,.052,point.y)
        for part in GROUPS:
            fit(items,PREFIX[d]+"_"+part[0],p+frame*Vector3(part[1],part[2],part[3]),yaw+deg_to_rad(part[5]),part[4])
        labels.append([record,p,frame,yaw])
        # Pads stay under the meshes and outside the road envelope.
        BATCH.add(pads,p+frame*Vector3(0,-.086,1.36),Vector3(32.5,.155,8.7),TONE[d].darkened(.62),frame)
        for i in 15:
            BATCH.add(pads,p+frame*Vector3((i-7)*2.14,-.004,5.45),Vector3(1.28,.016,.15),TONE[d].darkened(.24),frame)
    var d := PLAN.district(PLAN.cell_center(c))
    if c.x!=4 and not (c.y==0 and c.x in [2,3]):
        for side: int in [-1,1]:
            var x: float=PLAN.X[c.x]+15.4 if side<0 else PLAN.X[c.x+1]-15.4
            for i in 2:
                var z: float=lerpf(PLAN.Z[c.y],PLAN.Z[c.y+1],.27+.45*i)+(posmod(c.x*7+c.y*11+side*i,11)-5)*1.7
                var id: String=STREET_DRESS[d][posmod(c.x+c.y+i*2+side,4)]
                fit(items,PREFIX[d]+"_"+id,Vector3(x,.045,z),PI*.5*side,.86+.13*float(i))
    return {"props":items,"labels":labels,"pads":pads}

static func _text(parent: Node3D, words: String, p: Vector3, yaw: float, tone: Color, size: float) -> void:
    var l := Label3D.new()
    l.text=words
    l.position=p
    l.rotation.y=yaw
    l.pixel_size=size/88.
    l.font_size=88
    l.modulate=tone
    l.outline_size=3
    l.outline_modulate=Color("#151524")
    l.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(l)

static func build(parent: Node3D, data: Dictionary, facade_finish: String) -> void:
    if data.props.is_empty():
        return
    BATCH.build(parent,data.pads,"Night corridor apron",false,facade_finish)
    for id in data.props:
        var mesh := meshes[id] as ArrayMesh
        var batch := MultiMesh.new()
        batch.transform_format=MultiMesh.TRANSFORM_3D
        batch.mesh=mesh
        batch.instance_count=data.props[id].size()
        for i in batch.instance_count:
            batch.set_instance_transform(i,data.props[id][i])
        var view := MultiMeshInstance3D.new()
        view.name="Night_"+id
        view.multimesh=batch
        view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        parent.add_child(view)
    for entry in data.labels:
        var r: Dictionary=entry[0]
        var at: Vector3=entry[1]
        var frame: Basis=entry[2]
        var yaw: float=entry[3]
        var d: int=r.district
        var h: float=PORTAL_H[d]
        for side: float in [-1.,1.]:
            _text(parent,r.title,at+frame*Vector3(0,h-.15,.823*side),yaw+(0. if side>0. else PI),TONE[d],.76)
            _text(parent,r.subtitle,at+frame*Vector3(0,h-.65,.837*side),yaw+(0. if side>0. else PI),TONE[d].lightened(.13),.28)
