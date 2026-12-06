extends RefCounted
## Five authorable frontage kits. All pieces fit inside the v32 reservation.
## Street metal/wood uses the existing district batches; signs share one opaque atlas.
const B := preload("res://scripts/world/city_batch.gd")
const ATLAS := preload("res://assets/city/street_detail/district_signs.jpg")
const CANVAS := [Color("#9d5637"),Color("#596843"),Color("#70546b"),Color("#3f6469"),Color("#58646f")]
const STRIPE := [Color("#d4b382"),Color("#cfbea0"),Color("#c99278"),Color("#bdb59a"),Color("#bcc2ac")]
const RUBBER := Color("#333738")
const STEEL := Color("#657574")
const METAL := Color("#434d4b")
const OAK := Color("#816248")
const SAND := Color("#d4c8a9")
const DANGER := Color("#d6a755")
const FOLIAGE := Color("#67764b")
static var print_mat: StandardMaterial3D

static func add_lot(p: Dictionary,d: Dictionary,deep_form:bool=false) -> void:
    var w: float=p.width
    var h: float=p.depth
    var q: Vector2=p.inward
    var v: Vector2=p.center
    var b := Basis(Vector3(q.y,0,-q.x),Vector3.UP,Vector3(q.x,0,q.y))
    var o := Vector3(v.x,0.,v.y)
    var district: int=p.district
    var seed: int=p.seed
    var mode: int=p.style
    var canvas: Color=CANVAS[district]
    var accent: Color=STRIPE[district]
    var bands := 4 if w>=30. else (3 if w>=23. else 2)
    var pitch := w*.94/bands
    var front := -h*.4
    # Common civic edge: expansion joints and paired reflector posts, never in the road.
    for side: float in [-1.,1.]:
        var x := side*w*.41
        _part(d,b,o,Vector3(x,.48,front+.40),Vector3(.14,.80,.14),METAL)
        _part(d,b,o,Vector3(x,.77,front+.40),Vector3(.15,.09,.15),SAND)
        _part(d,b,o,Vector3(x,.87,front+.40),Vector3(.12,.07,.12),RUBBER)
        _part(d,b,o,Vector3(x*.65,.236,front),Vector3(.035,.008,.42),RUBBER)
    if mode==2:
        _part(d,b,o,Vector3(0,.126,-h*.02),Vector3(2.9,.04,h*.79),SAND.darkened(.11))
        _part(d,b,o,Vector3(-w*.36,1.18,front+.64),Vector3(.12,2.18,.13),METAL)
        _placard(d,b,o,Vector3(-w*.36,1.86,front+.51),Vector2(2.35,.63),23+posmod(seed,2),canvas)
        for side: float in [-1.,1.]:
            var x := side*w*.31
            for slat in 4:
                _part(d,b,o,Vector3(x,.69,h*.19+slat*.15),Vector3(2.86,.061,.09),OAK.lightened(slat*.028))
            for i in 3:
                _part(d,b,o,Vector3(x+(i-1)*minf(w*.077,1.35),.70,-h*.16),Vector3(.50,.23,.48),FOLIAGE.lightened(.09*i),Basis(Vector3.UP,i*.31))
            _part(d,b,o,Vector3(x-side*1.95,.57,h*.19),Vector3(.41,.91,.39),canvas.darkened(.14))
            _part(d,b,o,Vector3(x-side*1.95,1.04,h*.19),Vector3(.47,.10,.43),METAL)
        return
    if mode==3:
        # Riveted fascia, panel divisions, shelter route board, slatted benches and timetable.
        _part(d,b,o,Vector3(0,3.79,-h*.367+.60),Vector3(w*.82,.39,.13),canvas)
        _placard(d,b,o,Vector3(0,3.62,-h*.38+.27),Vector2(minf(5.60,w*.40),.72),25+district,canvas)
        for i in 5:
            var x := (i-2)*w*.139
            _part(d,b,o,Vector3(x,1.86,h*.35-.10),Vector3(.075,2.42,.10),METAL)
            _part(d,b,o,Vector3(x,.82,h*.14),Vector3(w*.082,.10,.52),OAK.lightened(i*.026))
        for side: float in [-1.,1.]:
            var x := side*w*.34
            _part(d,b,o,Vector3(x,1.35,-h*.193),Vector3(.065,2.48,.15),STEEL)
            _placard(d,b,o,Vector3(x,1.63,-h*.193-.13),Vector2(1.6,.91),25+district,canvas.darkened(.16))
            _part(d,b,o,Vector3(x*.76,.134,front+.24),Vector3(w*.102,.028,.44),DANGER)
            _part(d,b,o,Vector3(x,4.23,h*.06),Vector3(.09,.13,h*.64),STEEL)
        return
    for n in bands:
        var x := (n-(bands-1)*.5)*pitch
        var displacement := float(posmod(seed+n*7,4))*.43
        var z := h*.17+(minf(displacement,h*.075-.24) if deep_form else displacement)
        var face := z-h*.255
        var high := (6.9 if mode==4 else 5.1)+float(posmod(seed+n*13,5))*.52
        var variant := posmod(seed+n*23,4)
        var tone := canvas.lerp(accent,float(variant)*.14)
        var pattern := posmod(seed+n*7,4)
        var recess := (.84+pattern*.09 if mode!=1 else .34+pattern*.10) if deep_form else -.063
        var pipe_z := face-.20
        # Building services and shadows trapped in the reveals.
        _part(d,b,o,Vector3(x-pitch*.393,high*.49,pipe_z),Vector3(.104,high*.85,.104),STEEL.darkened(.14))
        for t in 3:
            _part(d,b,o,Vector3(x-pitch*.393,1.32+t*.97,pipe_z),Vector3(.16,.064,.17),METAL)
        if mode==1:
            _placard(d,b,o,Vector3(x,3.62,face-.205),Vector2(pitch*.68,.64),21 if district==3 else 20,tone)
            var bay := x+pitch*.30
            if n==bands-1:
                _placard(d,b,o,Vector3(bay,1.82,face-.259),Vector2(1.03,.43),22,tone)
            _part(d,b,o,Vector3(bay,1.24,face-.15),Vector3(.27,2.21,.12),DANGER.darkened(.22))
            for i in 4:
                var band := Basis(Vector3.BACK,.5)
                _part(d,b,o,Vector3(bay,.42+i*.43,face-.226),Vector3(.23,.08,.019),RUBBER,band)
            # Scuffed pallet, three strapped crates and a dock ramp edge.
            if n%2==0:
                _crate(d,b,o,Vector3(x-pitch*.19,.109,front+.93),Vector3(1.30,.58,1.05),variant)
            else:
                _crate(d,b,o,Vector3(x+pitch*.23,.109,front+1.03),Vector3(1.14,.89,.91),variant)
            _part(d,b,o,Vector3(x,.116,face-1.26),Vector3(pitch*.71,.029,.14),DANGER)
        else:
            var title := 30+posmod(seed+n,2) if mode==4 else district*4+posmod(seed+n,4)
            _placard(d,b,o,Vector3(x,3.18 if mode==4 else 3.97,face-.24),Vector2(pitch*.72,.56 if mode==4 else .82),title,tone)
            # Opaque upper window reveals, mullions, threshold and a lever handle.
            var is_home := mode==4
            _part(d,b,o,Vector3(x+pitch*.21,.139,face-.31),Vector3(1.01,.14,.46),SAND.darkened(.18))
            _part(d,b,o,Vector3(x+(pitch*.21+.39 if deep_form else pitch*.28),1.16,face+recess-.168),Vector3(.16,.059,.082),DANGER.darkened(.20))
            _part(d,b,o,Vector3(x-pitch*.17,1.81,face-.18),Vector3(.061,2.36,.021),METAL)
            _part(d,b,o,Vector3(x-pitch*.17,1.42,face-.19),Vector3(pitch*.43,.07,.025),METAL)
            _part(d,b,o,Vector3(x-pitch*.17,.54,face-.22),Vector3(pitch*.45,.14,.29),SAND.darkened(.26))
            if is_home:
                _part(d,b,o,Vector3(x,4.00,face-.28),Vector3(pitch*.67,.15,.42),SAND.darkened(.21))
                _part(d,b,o,Vector3(x+pitch*.10,6.21,face-.092),Vector3(pitch*.33,.77,.141),METAL)
                _part(d,b,o,Vector3(x+pitch*.10,6.21,face-.175),Vector3(pitch*.29,.68,.030),Color("#4d6267"))
            elif variant!=2:
                _awning(d,b,o,Vector3(x,3.52,face-.79),pitch*.86,tone,accent,variant)
            else:
                _part(d,b,o,Vector3(x,3.52,face-.93),Vector3(pitch*.89,.17,.80),METAL)
                _part(d,b,o,Vector3(x,2.91,face-.47),Vector3(.21,.36,.21),SAND)
        if n%2==0:
            _part(d,b,o,Vector3(x+pitch*.21,high+.22,z+.70),Vector3(.57,.31,.58),STEEL)
            _part(d,b,o,Vector3(x+pitch*.21,high+.43,z+.70),Vector3(.67,.11,.69),METAL)

static func _awning(d: Dictionary,b: Basis,o: Vector3,p: Vector3,w: float,tone: Color,accent: Color,variant: int) -> void:
    var pitch:=Basis(Vector3.RIGHT,-.31)
    var segments:=7
    for i in segments:
        var x := (i-3)*w/segments
        var fabric := accent if (i+variant)%2==0 and variant!=3 else tone
        _part(d,b,o,p+Vector3(x,0,0),Vector3(w/segments+.003,.085,1.09),fabric,pitch)
        _part(d,b,o,p+Vector3(x,-.19,-.52),Vector3(w/segments+.003,.17,.065),fabric.darkened(.08))
    for side: float in [-1.,1.]:
        _part(d,b,o,p+Vector3(w*.47*side,-.20,.10),Vector3(.05,.055,.81),METAL,Basis(Vector3.RIGHT,.32))

static func _crate(d: Dictionary,b: Basis,o: Vector3,p: Vector3,size: Vector3,variant: int) -> void:
    var tone := OAK.lerp(STEEL,variant*.17)
    _part(d,b,o,p+Vector3(0,.072,0),Vector3(size.x+.12,.14,size.z+.08),OAK.darkened(.28))
    _part(d,b,o,p+Vector3(0,size.y*.5+.14,0),size,tone)
    for s: float in [-1.,1.]:
        _part(d,b,o,p+Vector3(s*size.x*.36,size.y*.5+.16,-size.z*.51),Vector3(.073,size.y,.064),SAND.darkened(.42))
    for i in 3:
        _part(d,b,o,p+Vector3(0,.24+(i+1)*(size.y-.17)*.22,-size.z*.505),Vector3(size.x*.82,.024,.035),tone.darkened(.26))

static func _part(d: Dictionary,b: Basis,o: Vector3,p: Vector3,size: Vector3,tone: Color,local := Basis.IDENTITY) -> void:
    B.add(d.detail,o+b*p,size,tone,b*local)

static func _placard(d: Dictionary,b: Basis,o: Vector3,p: Vector3,size: Vector2,tile: int,tone: Color) -> void:
    _part(d,b,o,p+Vector3(0,0,.014),Vector3(size.x+.09,size.y+.055,.055),tone.darkened(.30))
    d.streetscape_signs.append([o+b*(p+Vector3(0,0,-.035)),b.x,b.y,size,tile])

static func bake_signs(signs: Array) -> ArrayMesh:
    if signs.is_empty():
        return null
    if print_mat==null:
        print_mat=StandardMaterial3D.new()
        print_mat.albedo_texture=ATLAS
        print_mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
        print_mat.roughness=.79
        print_mat.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
        print_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
        print_mat.emission_enabled=true
        print_mat.emission_texture=ATLAS
        print_mat.emission=Color.WHITE
        print_mat.emission_energy_multiplier=.10
    var draw := SurfaceTool.new()
    draw.begin(Mesh.PRIMITIVE_TRIANGLES)
    draw.set_material(print_mat)
    for row in signs:
        var pos: Vector3=row[0]
        var right: Vector3=row[1]
        var up: Vector3=row[2]
        var size: Vector2=row[3]
        var tile: int=row[4]
        var uv0 := Vector2(float(tile%4)/4.,floorf(float(tile)/4.)/8.)+Vector2(.008,.008)
        var uv1 := uv0+Vector2(.234,.109)
        for corner in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
            draw.set_normal(up.cross(right))
            draw.set_uv(Vector2(lerpf(uv0.x,uv1.x,corner.x),lerpf(uv0.y,uv1.y,corner.y)))
            draw.add_vertex(pos+right*(size.x*(corner.x-.5))+up*(size.y*(.5-corner.y)))
    return draw.commit()
