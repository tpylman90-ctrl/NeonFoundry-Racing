extends RefCounted
const B := preload("res://scripts/world/city_batch.gd")
const ART := preload("res://scripts/world/city_art.gd")
const P := preload("res://scripts/world/city_layout.gd")
const BEAM := Color("#425665")
const DARK := Color("#25323e")
const METAL := Color("#788f9b")
const COPPER := Color("#b36f49")
const GOLD := Color("#ffbe75")
const ICE := Color("#83eef0")

static func gantry(parent: Node3D, at: Vector3, width: float, word: String, subline: String,
        c: Color, yaw: float = 0.) -> void:
    var g := Node3D.new()
    g.name = word.to_pascal_case()
    g.position = at
    g.rotation.y = yaw
    parent.add_child(g)
    var mass: Array = []
    var marks: Array = []
    for s in [-1.,1.]:
        var x := float(s)*width*.5
        B.add(mass,Vector3(x,3.68,0),Vector3(.62,7.36,.58),BEAM)
        B.add(mass,Vector3(x,.38,0),Vector3(1.35,.76,1.16),DARK)
        B.add(mass,Vector3(x,6.89,0),Vector3(1.06,.34,.94),METAL)
        B.add(marks,Vector3(x,5.35,-.34),Vector3(.15,2.0,.11),c)
        B.add(marks,Vector3(x,5.35,.34),Vector3(.15,2.0,.11),c)
        ART.bar(mass,Vector3(x,5.35,0),Vector3(x*.69,7.39,0),.26,COPPER)
    B.add(mass,Vector3(0,7.43,0),Vector3(width+1.10,.34,.55),BEAM)
    B.add(mass,Vector3(0,8.10,0),Vector3(width+1.10,.35,.49),BEAM)
    for i in 13:
        var x := (i-6)*width/13.
        ART.bar(mass,Vector3(x-width/27.,7.48,0),Vector3(x+width/27.,8.09,0),.14,METAL)
    B.add(mass,Vector3(0,7.66,0),Vector3(width*.57,1.41,.73),DARK)
    for s in [-1.,1.]:
        var z := float(s)
        B.add(marks,Vector3(0,8.24,.42*z),Vector3(width*.56,.08,.09),c)
        B.add(marks,Vector3(0,7.09,.42*z),Vector3(width*.56,.08,.09),c)
        _type(g,word,Vector3(0,7.82,.455*z),c,1.0,z)
        _type(g,subline,Vector3(0,7.44,.457*z),Color("#c4d5d8"),.40,z)
    B.build(g,mass,"Structural steel")
    B.build(g,marks,"Illuminated fascia",true)

static func _type(g: Node3D, words: String, p: Vector3, c: Color, size: float, facing: float) -> void:
    var l := Label3D.new()
    l.text = words
    l.font_size = 78
    l.outline_size = 2
    l.pixel_size = .0067*size
    l.modulate = c
    l.position = p
    l.rotation.y = 0. if facing>0 else PI
    l.visibility_range_end = 260.
    g.add_child(l)

static func bridge(parent: Node3D, z: float, is_primary: bool) -> void:
    var structural: Array = []
    var lights: Array = []
    for side in [-1.,1.]:
        var deck := z+float(side)*7.48
        for x in [231.,242.,253.,264.,275.,286.]:
            B.add(structural,Vector3(x,2.,deck),Vector3(.40,4.02,.36),METAL)
            if is_primary:
                B.add(lights,Vector3(x,2.8,deck-float(side)*.19),Vector3(.24,1.25,.08),ICE)
            else:
                B.add(lights,Vector3(x,1.04,deck-float(side)*.19),Vector3(.18,.39,.08),GOLD)
        B.add(structural,Vector3(258.5,4.01,deck),Vector3(56.3,.38,.37),BEAM)
        B.add(structural,Vector3(258.5,1.16,deck),Vector3(56.3,.36,.32),BEAM)
        for i in 5:
            var a := Vector3(231.+i*11,1.16,deck)
            var b := Vector3(242.+i*11,4.01,deck)
            ART.bar(structural,a,b,.25,BEAM)
    if is_primary:
        for x in [230.,287.]:
            for side in [-1.,1.]:
                var lp := Vector3(x,2.92,z+float(side)*7.48)
                B.add(structural,lp,Vector3(.63,5.84,.61),BEAM)
                ART.bar(structural,lp+Vector3.UP*1.2,lp+Vector3(0,2.72,float(side)*-1.65),.24,METAL)
            B.add(structural,Vector3(x,5.75,z),Vector3(.65,.43,15.1),BEAM)
            B.add(lights,Vector3(x,5.53,z),Vector3(.20,.16,14.5),ICE)
    var node := Node3D.new()
    node.name = "Canal superstructure"
    parent.add_child(node)
    B.build(node,structural,"Bridge steel")
    B.build(node,lights,"Bridge markers",true)

static func exchange(parent: Node3D, at: Vector3) -> void:
    var mass: Array = []
    var lights: Array = []
    B.add(mass,at+Vector3.UP*2.26,Vector3(23.1,4.52,19.5),DARK)
    B.add(mass,at+Vector3.UP*4.41,Vector3(22.7,.38,19.0),METAL)
    for story in 6:
        var w := 22.-story*2.30
        var h := 9.0+story*10.
        B.add(mass,at+Vector3.UP*h,Vector3(w,10.03,w*.84),BEAM.lightened(story*.048))
        B.add(mass,at+Vector3.UP*(h+4.72),Vector3(w+.65,.43,(w+.72)*.85),DARK)
        for dx in [-1.,1.]:
            for f in [-.34,.03,.32]:
                B.add(lights,at+Vector3(float(dx)*(w*.5+.03),h+.3,float(f)*w),
                    Vector3(.13,6.2,.42),Color("#df8cce").lerp(ICE,story/10.))
                B.add(lights,at+Vector3(float(f)*w,h+.3,float(dx)*(w*.42+.05)),
                    Vector3(.42,6.2,.13),Color("#df8cce").lerp(ICE,story/10.))
    for i in 3:
        var x := (i-1)*1.25
        B.add(mass,at+Vector3(x,72.+(1-abs(i-1))*4.,0),Vector3(.46,8.0+(1-abs(i-1))*4.,.46),METAL)
        B.add(lights,at+Vector3(x,76.+(1-abs(i-1))*5.,0),Vector3(.56,.45,.52),GOLD)
    var node := Node3D.new()
    node.name = "Exchange signal spire"
    parent.add_child(node)
    B.build(node,mass,"Crown tower")
    B.build(node,lights,"Crown lights",true)
