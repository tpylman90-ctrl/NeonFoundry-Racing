extends RefCounted
## Poly Haven CC0 fixtures. Load this visit's meshes only, under the existing entry overlay.
const PATH := "res://assets/interiors/library_real/"

static func prop(r: Node3D, gallery: Node3D, asset: String, at: Vector3,
        yaw: float = 0., size: float = 1., footprint: Vector3 = Vector3.ZERO) -> void:
    var mesh := load(PATH+asset+".glb") as PackedScene
    if mesh==null:
        push_error("Shop fixture missing: "+asset)
        return
    var model := mesh.instantiate() as Node3D
    model.position=at
    model.rotation.y=yaw
    model.scale=Vector3.ONE*size
    gallery.add_child(model,true)
    if footprint!=Vector3.ZERO:
        const B := preload("res://scripts/world/city_batch.gd")
        B.solid(r.body,at+Vector3.UP*footprint.y*.5,footprint,Basis(Vector3.UP,yaw))

static func fit(r: Node3D, id: String, desk: Vector3) -> void:
    var gallery := Node3D.new()
    gallery.name="Retail asset library"
    r.features.add_child(gallery)
    match id:
        "craft":
            # A proper pair of leather seats and an open delivery laptop replace the mock lounge.
            prop(r,gallery,"mid_century_lounge_chair",Vector3(4.83,.023,.87),-1.17,.96,Vector3(.98,1.10,1.12))
            prop(r,gallery,"mid_century_lounge_chair",Vector3(4.82,.023,2.39),-1.96,.96,Vector3(.98,1.10,1.12))
            prop(r,gallery,"classic_laptop",desk+Vector3(-1.03,1.112,-.17),PI+.18,.66)
            prop(r,gallery,"binder_notebook",desk+Vector3(.02,1.112,.24),.22,.71)
        "upgrade":
            prop(r,gallery,"tool_cart",Vector3(4.60,.015,1.74),.36,1.,Vector3(1.27,.97,.76))
            prop(r,gallery,"metal_tool_chest",Vector3(-5.67,.011,4.28),PI*.43,1.,Vector3(.68,.65,.41))
            prop(r,gallery,"plastic_crate_02",Vector3(-5.49,.012,5.02),.18,1.,Vector3(.50,.25,.40))
            prop(r,gallery,"Drill_01",Vector3(-5.68,.661,4.29),-.41,1.06)
        "paint":
            prop(r,gallery,"industrial_storage_cart",Vector3(-5.39,.012,-4.28),PI*.5,.83,Vector3(1.34,1.15,.93))
            prop(r,gallery,"oil_tin",Vector3(5.66,.01,-5.72),.20,1.31)
            prop(r,gallery,"oil_tin",Vector3(5.47,.01,-5.77),-.60,1.19)
            prop(r,gallery,"plastic_crate_02",Vector3(-5.66,.012,-2.64),PI*.5,.90,Vector3(.46,.23,.37))
            prop(r,gallery,"binder_notebook",desk+Vector3(.06,1.112,.24),-.08,.70)
            r._text("PREP / CLEAN STOCK",Vector3(-6.36,1.70,-4.29),Color("#eee1fc"),.21,PI*.5)
        "decor":
            prop(r,gallery,"industrial_storage_cart",Vector3(-2.28,.025,-6.31),.14,.82,Vector3(1.32,1.13,.91))
            prop(r,gallery,"mid_century_lounge_chair",Vector3(4.53,.051,4.38),-.50,1.,Vector3(1.01,1.17,1.19))
            prop(r,gallery,"Drill_01",Vector3(5.79,1.02,-.66),-1.04,1.06)
            prop(r,gallery,"oil_tin",Vector3(5.86,1.017,-.94),-.70,1.15)
            prop(r,gallery,"plastic_crate_02",Vector3(-4.68,.022,4.68),.02,1.,Vector3(.50,.25,.40))
            prop(r,gallery,"binder_notebook",Vector3(2.95,1.00,4.49),.15,.66)
