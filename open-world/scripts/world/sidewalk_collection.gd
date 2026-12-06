extends RefCounted
## Authored pocket scenes. Collision and lights intentionally stay in the existing street.
const PLAN := preload("res://scripts/world/city_layout.gd")
const SHOPS := preload("res://scripts/market/street_shops.gd")
const PATH := "res://assets/city/sidewalk_collection/"
const SETS := [
    # Foundry Avenue / courier supply apron & Talon frontage
    ["yellow_bollard", 13.34, 117.20, .17, .90], ["yellow_bollard",13.34,119.1,.12, .90],
    ["wheelie_bin", 15.08, 118.2, .42, .94], ["delivery_boxes",14.7,120.55,PI*.5,.89],
    ["mail_box", 12.81, 127.02, PI*.5, .92], ["street_can", 13.67,126.9, .15,.89],
    ["steel_bollard", 12.3, 191.0, 0.,1.], ["steel_bollard",12.3,192.80,0.,1.],
    # Foundry block faces: grouped stops and delivery clutter, not evenly spaced decoration.
    ["public_bench", 13.0, 53.1, PI*.5,1.03], ["street_can",13.3,55.4,.11,.93],
    ["mail_box",-13.3,60.6,-PI*.5,.92], ["steel_bollard",-12.5,59.2,0.,.96],
    ["public_bench",-13.3,105.6,-PI*.5,1.03], ["street_can",-12.8,107.9,.15,.94],
    ["wheelie_bin",14.1,152.6,.39,.93], ["delivery_boxes",14.6,154.1,-.38,.92],
    ["bag_stack",14.3,153.2,.16,.79], ["yellow_bollard",12.7,151.7,0.,.94],
    ["public_bench",13.1,216.9,PI*.5,.99], ["street_can",12.8,219.0,.35,.95],
    ["mail_box",13.6,223.4,PI*.5,1.], ["steel_bollard",12.8,224.8,0.,.95],
    ["wheelie_bin",-13.6,266.1,.22,1.01], ["delivery_boxes",-14.6,265.4,.45,.96],
    ["yellow_bollard",-12.4,263.9,0.,.96], ["yellow_bollard",-12.4,267.5,.12,.96],
    ["public_bench",-13.2,300.4,-PI*.5,1.01], ["street_can",-13.6,302.4,0.,.93],
    ["mail_box",13.6,309.6,PI*.5,1.], ["bag_stack",14.5,311.2,.21,.78],
    # A little bus-stop grouping on the Meridian walk
    ["public_bench",-342.04,255.56,PI,1.02], ["street_can",-342.02,256.69,.18,1.],
    ["mail_box",-342.06,259.78,-PI*.5,1.], ["steel_bollard",-342.9,260.51,0.,.90],
    # Nightlife litter and doorstep packages in the Exchange
    ["street_can",-12.9,386.81,.25,1.06], ["bag_stack",-13.88,386.32,.18,.76],
    ["delivery_boxes",-15.05,412.6,-PI*.5,.86], ["steel_bollard",-12.01,413.92,0.,.96],
    # Canalworks yard edge
    ["wheelie_bin",288.3,554.4,.14,1.02], ["bag_stack",288.72,552.89,-.65,1.12],
    ["yellow_bollard",291.51,555.12,0.,1.], ["yellow_bollard",293.20,555.12,0.,1.],
    ["delivery_boxes",292.6,558.00,.15,1.09],
    # Skyline overlook seating
    ["public_bench",14.11,845.68,.25,.97], ["street_can",14.14,847.02,.31,.94], ["mail_box",14.04,858.40,-PI*.5,.94]
]
static var cache := {}

static func plan(c: Vector2i, links: Array, hulls: Array) -> Dictionary:
    var props := {}
    for s in SETS:
        var q := Vector2(s[1],s[2])
        if PLAN.cell_for(q)!=c:
            continue
        var p := Vector3(q.x,.048,q.y)
        if not SHOPS.outside_shops(p,1.04,1.04) or (q.x>PLAN.CANAL_L-1. and q.x<PLAN.CANAL_R+1.):
            continue
        var valid := true
        for r in links:
            if q.distance_to(Geometry2D.get_closest_point_to_segment(q,r.a,r.b))<r.width*.5+1.05:
                valid=false
                break
        if not valid:
            continue
        for h in hulls:
            var center: Vector3=h[0]
            var size: Vector3=h[1]
            var d := Vector2(size.x,size.z)+Vector2.ONE*1.4
            if Rect2(Vector2(center.x,center.z)-d*.5,d).has_point(q):
                valid=false
                break
        if not valid:
            continue
        if not props.has(s[0]):
            props[s[0]]=[]
        props[s[0]].append(Transform3D(Basis(Vector3.UP,s[3]).scaled(Vector3.ONE*s[4]),p))
    return props

static func shape(id: String) -> Mesh:
    if cache.has(id):
        return cache[id]
    var scene := load(PATH+id+".glb") as PackedScene
    if scene==null:
        return null
    var part := scene.instantiate()
    var found := part.find_children("*","MeshInstance3D",true,false)
    var mesh: Mesh=(part as MeshInstance3D).mesh if part is MeshInstance3D else (found[0] as MeshInstance3D).mesh if not found.is_empty() else null
    part.free()
    if mesh!=null:
        cache[id]=mesh
    return mesh

static func prime() -> void:
    # Decode the tiny pack during garage loading, never on a street-block crossing.
    for spot in SETS:
        shape(spot[0])

static func mount(host: Node3D, groups: Dictionary) -> void:
    for id in groups:
        var mesh := shape(id)
        if mesh==null:
            continue
        var model := MultiMesh.new()
        model.transform_format=MultiMesh.TRANSFORM_3D
        model.mesh=mesh
        model.instance_count=groups[id].size()
        for n in model.instance_count:
            model.set_instance_transform(n,groups[id][n])
        var node := MultiMeshInstance3D.new()
        node.multimesh=model
        node.name="Sidewalk_"+id
        node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        host.add_child(node)
