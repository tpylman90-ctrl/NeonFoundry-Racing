extends Node3D
const B := preload("res://scripts/world/city_batch.gd")
const ART := preload("res://scripts/world/city_art.gd")
const DARK := Color("#253641")
const EDGE := Color("#8c9fa8")
const COPPER := Color("#bd7653")
const CYAN := Color("#79e5e6")
const GOLD := Color("#ffd29a")

func update_placements(profile) -> void:
    for item in get_children():
        remove_child(item)
        item.queue_free()
    for slot in profile.placements:
        var id: String = profile.placements[slot]
        if not id.is_empty():
            _place(id)

func display_sample(id: String, at: Vector3) -> void:
    var display := _place(id,false)
    display.position=at

func _place(id: String, physical: bool = true) -> Node3D:
    var n := Node3D.new()
    n.name=id
    add_child(n)
    var solids: Array=[]
    var lights: Array=[]
    match id:
        "toolwall":
            n.position=Vector3(3.78,1.70,5.02)
            B.add(solids,Vector3(.056,0,0),Vector3(.11,1.04,1.94),DARK)
            for j in 14:
                B.add(solids,Vector3(-.022,0,(j-6.5)*.121),Vector3(.055,.91,.041),COPPER)
            B.add(solids,Vector3(-.15,-.40,0),Vector3(.29,.13,1.92),EDGE)
            for i in 5:
                var z := (i-2)*.317
                ART.bar(solids,Vector3(-.08,-.21,z-.048),Vector3(-.08,.14,z+.073),.066,EDGE)
                B.add(solids,Vector3(-.10,.17,z+.075),Vector3(.091,.093,.11),DARK)
            B.add(lights,Vector3(-.058,.48,0),Vector3(.060,.057,1.82),GOLD)
        "banner":
            n.position=Vector3(3.80,1.80,5.08)
            B.add(solids,Vector3(.022,0,0),Vector3(.13,.83,1.92),DARK)
            for s in [-1.,1.]:
                B.add(lights,Vector3(-.074,s*.34,0),Vector3(.043,.035,1.75),CYAN)
                B.add(solids,Vector3(-.024,0,s*.91),Vector3(.096,.71,.11),COPPER)
            var mark := Label3D.new()
            mark.text="NEON FOUNDRY\nR A C I N G"
            mark.font_size=62
            mark.pixel_size=.00261
            mark.modulate=GOLD
            mark.position=Vector3(-.066,0,0)
            mark.rotation.y=-PI*.5
            n.add_child(mark)
        "pad":
            n.position=Vector3(0,0,-.46)
            for s in [-1.,1.]:
                B.add(solids,Vector3(s*1.075,.045,0),Vector3(.16,.08,3.22),DARK)
                for j in 8:
                    B.add(lights,Vector3(s*1.07,.095,(j-3.5)*.392),Vector3(.087,.026,.30),CYAN)
        "plinth":
            n.position=Vector3(-4.07,.04,3.33)
            B.add(solids,Vector3(0,.11,0),Vector3(.78,.22,.66),DARK)
            B.add(solids,Vector3(0,.49,0),Vector3(.58,.67,.49),COPPER)
            B.add(solids,Vector3(0,.89,0),Vector3(.71,.16,.61),EDGE)
            B.add(lights,Vector3(.301,.65,0),Vector3(.048,.091,.43),GOLD)
            for a in [-1.,1.]:
                ART.bar(solids,Vector3(.0,.93,a*.18),Vector3(0,1.30,a*.081),.11,EDGE)
            B.add(lights,Vector3(0,1.33,0),Vector3(.238,.08,.28),CYAN)
            if physical:
                var body := StaticBody3D.new()
                n.add_child(body)
                B.solid(body,Vector3(0,.44,0),Vector3(.71,.89,.61))
    B.build(n,solids,"Garage furniture")
    B.build(n,lights,"Accent lighting",true)
    return n
