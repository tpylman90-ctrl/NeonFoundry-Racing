extends RefCounted
## Real props are shared across streamed blocks; one Multimesh draw per surface and prop type.
const PLAN := preload("res://scripts/world/city_layout.gd")
const SHOPS := preload("res://scripts/market/street_shops.gd")
const BATCH := preload("res://scripts/world/city_batch.gd")
const PATH := "res://assets/city/street_library/"
const KIT := {
    "shutter":["rollershutter_door",2.5],"barrier":["concrete_road_barrier",1.32],
    "drum":["barrel_03",.52],"hydrant":["fire_hydrant",.44],
    "lamp":["street_lamp_02",1.8],"planter":["planter_box_02",1.25],
    "bench":["painted_wooden_bench",1.3],"tree":["quiver_tree_01",3.4],
    "canopy":["quiver_tree_02",3.9],"bin":["metal_trash_can",.60],
    "rocks":["rock_07",2.9],"statue":["concrete_cat_statue",1.05],
    "shrub":["shrub_03",.85],"potted":["potted_plant_04",.72],
}
# Clusters are intended to read through the windshield instead of covering traffic lanes.
const LANDMARKS := [
    ["barrier",-14.2,77.,PI*.5,1.10],["barrier",-14.2,82.2,PI*.5,1.05],
    ["drum",-16.3,83.3,.3,1.22],["hydrant",12.5,84.,.18,1.],
    ["lamp",13.8,92.,PI*.5,1.05],["shutter",-18.08,100.,PI*.5,.90],

    ["canopy",-338.0,242.,.47,.82],["canopy",-373.,262.,2.41,.84],
    ["tree",-336.0,273.,2.12,.73],["tree",-377.0,231.,1.5,.68],
    ["planter",-340.9,252.,PI*.5,1.2],["bench",-338.,258.,-PI*.5,1.14],
    ["statue",-340.7,247.,-PI*.5,1.02],["shrub",-340.9,244.7,.9,.95],
    ["shrub",-341.2,245.9,2.23,1.04],["shrub",-340.9,249.3,1.65,1.08],["lamp",-341.1,238.,PI*.5,1.],

    ["planter",-14.8,390.,PI*.5,1.10],["planter",-14.83,405.5,PI*.5,1.11],
    ["bench",-15.56,396.,PI*.5,1.15],["bin",-13.25,400.,.2,1.],
    ["potted",-15.4,387.2,.54,1.28],["potted",-15.0,407.9,1.3,1.27],
    ["lamp",15.8,391.,-PI*.5,1.07],["lamp",15.8,418.,-PI*.5,1.07],
    ["tree",-20.,393.,.35,.53],["tree",-20.,409.,1.86,.51],
    ["bench",-15.8,557.,PI*.5,1.10],["planter",-14.1,565.,PI*.5,1.05],

    ["barrier",287.5,555.4,PI*.5,1.09],["drum",290.5,557.8,.55,1.02],
    ["drum",290.0,559.0,2.56,1.],["drum",291.3,558.9,1.34,1.05],
    ["rocks",285.4,562.,1.68,.62],["lamp",289.3,549.3,PI*.5,1.04],
    ["hydrant",301.2,554.5,PI,1.],["shutter",296.1,562.13,PI,1.0],

    ["planter",13.9,841.,PI*.5,1.12],["planter",13.9,862.,PI*.5,1.12],
    ["tree",19.9,845.,3.1,.74],["tree",20.2,866.,1.5,.70],
    ["bench",15.1,852.,-PI*.5,1.10],["lamp",14.5,872.,-PI*.5,.99],
    ["statue",-15.5,836.,PI*.5,.81],["potted",14.5,855.8,.52,1.16],["rocks",-17.2,835.7,2.2,.54],
]
# Low plazas under the scenic clusters; all outside the traffic envelope.
const PAD_LAYOUT := [
    [-15.1,80.5,5.3,11.4,0],[14.8,87.,5.4,14.,0],
    [-339.5,250.,7.8,28.8,1],[-373.3,258.,6.0,16.,1],
    [-16.6,396.8,10.4,29.8,2],[16.2,402.5,4.8,37.,2],
    [291.9,557.2,16.,20.8,3],[15.8,854.8,9.3,37.8,4],[-16.0,836.,5.9,9.1,4]
]
const PAIRS := [
    ["barrier","drum","hydrant","bin"],["planter","bench","shrub","lamp"],
    ["lamp","bin","potted","bench"],["drum","barrier","hydrant","rocks"],
    ["lamp","bench","planter","potted"],
]
const CURB_TONES := [Color("#76574d"),Color("#a4977d"),Color("#767286"),Color("#64777b"),Color("#9399a2")]
static var meshes := {}
static var graph := PLAN.edges()

static func place(groups: Dictionary, id: String, point: Vector3, yaw: float, size: float) -> void:
    var radius: float=KIT[id][1]*size
    if not SHOPS.outside_shops(point,radius,radius):
        return
    var p := Vector2(point.x,point.z)
    # Protect pavement and keep shoreline props from sitting in the water.
    if p.x-radius*.74 < PLAN.CANAL_R and p.x+radius*.74 > PLAN.CANAL_L:
        return
    for e in graph:
        var near := Geometry2D.get_closest_point_to_segment(p,e.a,e.b)
        if p.distance_to(near)<e.width*.5+radius*.69+.4:
            return
    if not groups.has(id):
        groups[id]=[]
    groups[id].append(Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size),point))

static func apply_cell(groups: Dictionary, c: Vector2i, d: int) -> void:
    var z0: float=PLAN.Z[c.y]
    var z1: float=PLAN.Z[c.y+1]
    var middle := (z0+z1)*.5
    for spot in LANDMARKS:
        if PLAN.cell_for(Vector2(spot[1],spot[2]))==c:
            place(groups,spot[0],Vector3(spot[1],.04,spot[2]),spot[3],spot[4])
    if c.y==0 and c.x in [2,3]:
        return # Hand-fitted Press Row, above.
    for side in [-1,1]:
        var x: float=PLAN.X[c.x]+15.2 if side<0 else PLAN.X[c.x+1]-15.2
        if c.x==4:
            x=PLAN.CANAL_L-7.2 if side<0 else PLAN.CANAL_R+7.2
        var seed: int = c.x*19+c.y*31+side*7
        var angle: float = PI*.5*side
        for i in range(3):
            var z := middle+(i-1)*(z1-z0)*.26+float(posmod(seed+i*7,13)-6)*.61
            var code: String=PAIRS[d][posmod(seed+i,4)]
            var scale := .91+float(posmod(seed+i*3,8))*.027
            place(groups,code,Vector3(x,.035,z),angle+float(posmod(seed+i,5)-2)*.13,scale)
    if d==3 and c.x==4:
        place(groups,"rocks",Vector3(285.35,.02,middle+13.5),float(c.y)*.71,.76)
        place(groups,"drum",Vector3(287.98,.035,middle+11.2),float(c.y)*.8,1.06)

static func platforms(groups: Array, c: Vector2i) -> void:
    for pad in PAD_LAYOUT:
        if PLAN.cell_for(Vector2(pad[0],pad[1]))==c:
            var at := Vector3(pad[0],-.057,pad[1])
            BATCH.add(groups,at,Vector3(pad[2],.18,pad[3]),CURB_TONES[pad[4]])
    if PLAN.cell_for(Vector2(296.1,562.2))==c:
        # Service hut behind the loaded roller shutter, next to the quay's cargo apron.
        BATCH.add(groups,Vector3(296.1,1.89,565.42),Vector3(5.25,3.78,6.44),Color("#3e6268"))
        BATCH.add(groups,Vector3(296.1,3.82,565.42),Vector3(5.52,.16,6.70),Color("#6b8a90"))
        BATCH.add(groups,Vector3(296.1,3.38,562.12),Vector3(5.04,.23,.17),Color("#c18b59"))

static func _mesh(id: String) -> Mesh:
    if meshes.has(id):
        return meshes[id]
    var scene := load(PATH+KIT[id][0]+".glb") as PackedScene
    if scene==null:
        push_error("Missing city prop "+id)
        return null
    var sample := scene.instantiate()
    var node := sample as MeshInstance3D
    if node==null:
        var found := sample.find_children("*","MeshInstance3D",true,false)
        if not found.is_empty():
            node=found[0] as MeshInstance3D
    var result: Mesh=node.mesh if node!=null else null
    sample.free()
    if result!=null:
        meshes[id]=result
    return result

static func build(parent: Node3D, groups: Dictionary) -> void:
    for id in groups:
        var mesh := _mesh(id)
        if mesh==null:
            continue
        var batch := MultiMesh.new()
        batch.transform_format=MultiMesh.TRANSFORM_3D
        batch.mesh=mesh
        batch.instance_count=groups[id].size()
        for i in batch.instance_count:
            batch.set_instance_transform(i,groups[id][i])
        var view := MultiMeshInstance3D.new()
        view.name="CC0_"+id
        view.multimesh=batch
        view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        parent.add_child(view)
