extends RefCounted
## The full authoring library stays outside Android. Only baked venue meshes,
## three post-authored material tiles and four fitted scans come into the game.
const P := preload("res://scripts/world/city_layout.gd")
const ARCH := preload("res://scripts/world/city_architecture.gd")
const BATCH := preload("res://scripts/world/city_batch.gd")
const PATH := "res://assets/city/urban_assembly/"
const SCANS := ["Service_Drum", "Caged_Wall_Lamp", "Wall_Pipework", "Stackable_Crate"]
# id, place name, district, grounding, yaw, footprint, sign height and offset
const SITES := [
    ["Venue00", "Diecast Dispatch", 0, -42, 312.8, 1.570796, 13.06, 9.95, 4.21, 4.85],
    ["Venue01", "Pressworkers Hall", 0, 74.8, 198, 3.141593, 13.06, 11.3, 4.21, 5.525],
    ["Venue02", "Glasshouse Arcade", 1, -381, 249.44, 1.570796, 14.06, 9.95, 3.47, 4.85],
    ["Venue03", "Parkside Steps", 1, -329, 465.12, -1.570796, 14.06, 11.3, 3.47, 5.525],
    ["Venue04", "Last Light Records", 2, -42, 392.16, 1.570796, 13.36, 9.95, 4.39, 4.85],
    ["Venue05", "Overpass Threadworks", 2, -26, 465.12, 1.570796, 13.36, 11.3, 4.39, 5.525],
    ["Venue06", "Quay Bonded Stores", 3, 319, 501.6, 1.570796, 14.46, 9.95, 4.47, 4.85],
    ["Venue07", "Tidegate Terminal", 3, 319, 626.24, 1.570796, 14.46, 11.3, 4.47, 5.525],
    ["Venue08", "Cloudline Cafe", 4, -26, 822.24, 1.570796, 13.56, 9.95, 3.82, 4.85],
    ["Venue09", "Night Signal Gallery", 4, 26, 972.94, -1.570796, 13.56, 11.3, 3.82, 5.525],
    ["Anchor00", "Press Row Block Houses", 0, -64.35, 315, 0, 14, 10.8, 2.22, 5.21],
    ["Anchor01", "Meridian Court Townhomes", 1, -311.3, 146, 0, 14.7, 13.1, 2.22, 6.36],
    ["Anchor02", "Garden Electric Row", 1, -239.1, 374, 3.141593, 15.5, 13, 2.22, 6.31],
    ["Anchor03", "Exchange Lucent Tower", 2, 39.1, 514, 0, 15, 14.4, 2.22, 7.01],
    ["Anchor04", "Canal Signal Offices", 3, 210.25, 566, 3.141593, 14.5, 13.5, 2.22, 6.56],
    ["Anchor05", "Skyline East Rise", 4, -26, 1010.32, 1.570796, 15.8, 15, 2.22, 7.31],
    ["Anchor06", "North Loop Parcel Tower", 4, 39.1, 958, 3.141593, 15.7, 14, 2.22, 6.81],
]
static var bank := {}
static var scan_bank := {}

static func prime() -> void:
    if not bank.is_empty():
        return
    var packed := load(PATH+"Urban_Venues.glb") as PackedScene
    if not packed: return
    var sample := packed.instantiate() as Node3D
    for leaf in sample.find_children("*","MeshInstance3D",true,false):
        var mesh := (leaf as MeshInstance3D).mesh
        if mesh:
            bank[str(leaf.name)]=mesh
    sample.free()
    for key in SCANS:
        var pkg := load(PATH+key+".glb") as PackedScene
        if not pkg: continue
        var n := pkg.instantiate() as Node3D
        var leaves := n.find_children("*","MeshInstance3D",true,false)
        if n is MeshInstance3D:
            scan_bank[key]=n.mesh
        elif not leaves.is_empty():
            scan_bank[key]=(leaves[0] as MeshInstance3D).mesh
        n.free()

static func plans(c: Vector2i, buildings: Array) -> Array:
    var result: Array=[]
    for e in SITES:
        var at := Vector2(e[3],e[4])
        if P.cell_for(at)!=c: continue
        var dim := Vector2(e[6],e[7])
        if absf(sin(e[5]))>.5: dim=Vector2(dim.y,dim.x)
        if not ARCH.safe(at,dim) or ARCH.in_landmark_forecourt(at): continue
        var outer := Rect2(at-dim*.5-Vector2.ONE*1.4,dim+Vector2.ONE*2.8)
        var clean := true
        for existing in buildings:
            var pos: Vector3=existing.position
            var size: Vector2=existing.bounds
            if outer.intersects(Rect2(Vector2(pos.x,pos.z)-size*.5,size)):
                clean=false
                break
        if clean: result.append(e)
    return result

static func install_colliders(world: Node3D, data: Array) -> void:
    if data.is_empty(): return
    var collisions := StaticBody3D.new()
    collisions.name="Urban venue hulls"
    collisions.set_meta("city_kit_hull",true)
    world.add_child(collisions)
    for s in data:
        var height := 7.0
        BATCH.solid(collisions,Vector3(s[3],height*.5,s[4]),Vector3(s[6]-.45,height,s[7]-.45),Basis(Vector3.UP,s[5]))

static func hide(host: Node3D) -> void:
    var layer := host.get_node_or_null("UrbanKit")
    if layer:
        host.remove_child(layer)
        layer.queue_free()

static func mount(host: Node3D, data: Array) -> void:
    if data.is_empty() or host.has_node("UrbanKit"):
        return
    var layer := Node3D.new()
    layer.name="UrbanKit"
    host.add_child(layer)
    for row in data:
        if not bank.has(row[0]): continue
        var n := MeshInstance3D.new()
        n.name=row[0]
        n.mesh=bank[row[0]]
        n.position=Vector3(row[3],0.03,row[4])
        n.rotation.y=row[5]
        n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        layer.add_child(n)
        if str(row[0]).begins_with("Anchor"): continue
        var light: Color=P.COLORS[row[2]].lightened(.48)
        var sign := Label3D.new()
        sign.name="Street sign"
        sign.text=str(row[1]).to_upper()
        sign.font_size=94
        sign.pixel_size=.0059
        sign.modulate=light
        sign.outline_size=6
        sign.outline_modulate=Color("#151924")
        sign.position=Vector3(0,row[8],row[9]+.245)
        sign.visibility_range_end=100.
        n.add_child(sign)
        # Close reads at loading bays and service walls: no animated lights or street clutter.
        var add_pipe: bool=row[2] in [0,2,3]
        var sign_front: float=row[9]
        _scan(n,"Caged_Wall_Lamp",Vector3(-3.95,2.66,sign_front-.08),PI,.95)
        if add_pipe:
            _scan(n,"Wall_Pipework",Vector3(row[6]*.42,.50,sign_front-.21),PI,1.08)
            _scan(n,"Service_Drum",Vector3(row[6]*.45,.36,sign_front+.2),.5,1.51)
            _scan(n,"Stackable_Crate",Vector3(-row[6]*.42,.37,sign_front+.19),-.42,1.3)
        else:
            _scan(n,"Stackable_Crate",Vector3(row[6]*.405,.36,sign_front+.19),-.31,1.17)

static func _scan(node: Node3D, key: String, at: Vector3,yaw: float,s: float) -> void:
    if not scan_bank.has(key): return
    var mesh := MeshInstance3D.new()
    mesh.name=key
    mesh.mesh=scan_bank[key]
    mesh.position=at
    mesh.rotation.y=yaw
    mesh.scale=Vector3.ONE*s
    mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    mesh.visibility_range_end=56.
    mesh.visibility_range_end_margin=7.
    node.add_child(mesh)
