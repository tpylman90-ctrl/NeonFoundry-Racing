extends SceneTree
const STREETS := preload("res://scripts/market/street_shops.gd")
const CATALOG := preload("res://scripts/market/catalog.gd")
var failures := 0

func _initialize() -> void:
    run.call_deferred()

func check(passes: bool,message: String) -> void:
    if not passes:
        failures+=1
        push_error(message)

func run() -> void:
    var world := Node3D.new()
    root.add_child(world)
    var streets := STREETS.new()
    world.add_child(streets)
    await physics_frame
    await physics_frame
    var collision := world.get_world_3d().direct_space_state
    var tints := {}
    for id: String in STREETS.SIDES:
        var shop := streets.get_node(STREETS.FACADE_NAMES[id]) as Node3D
        var windows := shop.get_node_or_null("Opaque storefront panels") as MultiMeshInstance3D
        check(windows!=null and windows.multimesh.instance_count>=7,"Exterior builds the solid pane group: "+id)
        if not windows:
            continue
        var material := windows.material_override as ShaderMaterial
        check(material!=null and material.shader==STREETS.FACADE,"Shared exterior-only glaze shader: "+id)
        var shader_code: String=material.shader.code
        check(not shader_code.contains("ALPHA") and not shader_code.contains("hint_screen_texture"),"No transparent or screen sampling pass: "+id)
        var color: Color=material.get_shader_parameter("glass_base")
        tints[color]=true
        check(shop.find_children("*","MeshInstance3D",true,false).is_empty(),"No shelf or merchandise scene instanced behind the facade: "+id)
        check(shop.find_children("*","Light3D",true,false).is_empty(),"Facade has baked accent material only: "+id)
        var title: String=CATALOG.PLACES[id].name.to_upper()
        var readable := false
        for label in shop.find_children("*","Label3D",true,false):
            readable=readable or label.text==title
        check(readable,"Retail name on facade is still visible: "+id)
        var door := STREETS.front_door(id)
        var sign: float=STREETS.SIDES[id]
        var plane := door.x-sign*STREETS.DOOR_INSET
        var a:=Vector3(plane-sign*.28,.9,door.y)
        var b:=Vector3(plane+sign*.22,.9,door.y)
        check(STREETS.crossed_door(id,a,b),"Existing walk-in trigger still works: "+id)
        check(collision.intersect_ray(PhysicsRayQueryParameters3D.create(a,b+Vector3(.32*sign,0,0),1)).is_empty(),"Entry approach remains physically unblocked: "+id)
        for off: float in [-1.58,1.58,-3.44,3.44,-6.,6.]:
            var lateral:=Vector3(0,0,off)
            var hit:=collision.intersect_ray(PhysicsRayQueryParameters3D.create(a+lateral,b+lateral+Vector3(.36*sign,0,0),1))
            check(not hit.is_empty() and hit.collider.name=="Opaque storefront collision","Non-door facade is physically closed: %s @ %s"%[id,off])
    check(tints.size()==4,"Vendor tints are distinct")
    if failures==0:
        print("OPAQUE_STOREFRONT_SMOKE: PASS | 4 solid reflective facades, no exterior stock/live lights, signs and all 4 walk-in triggers")
    else:
        printerr("OPAQUE_STOREFRONT_SMOKE: FAIL | %s"%failures)
    quit(0 if failures==0 else 1)
