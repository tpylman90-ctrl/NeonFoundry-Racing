extends RefCounted
const P := preload("res://scripts/world/metro_plan.gd")
const B := preload("res://scripts/world/city_batch.gd")
const ROADSIDE := preload("res://scripts/world/hollow_creek_roadside.gd")
const SIGN_COLOR := Color("#e3d2ac")
const HOUSE := [Color("#d8c3a0"),Color("#b9bbad"),Color("#a89c79"),Color("#87a3a0"),Color("#c8ac92"),Color("#aeb3ab")]
const TRIM := [Color("#6b7664"),Color("#435c63"),Color("#8e6554"),Color("#454f53")]
const UNDER := Color("#373a35")
const GLASS := Color("#4a656d")
const WOOD := Color("#947350")
static var wheel:CylinderMesh

static func reserved(p:Vector2,pad:=0.)->bool:
    for park in P.TRAILER_PARKS:
        if park.bounds.grow(pad).has_point(p): return true
    return false

static func plan(metro:Node3D)->Array:
    var out:Array=[]
    for j in P.TRAILER_PARKS.size():
        var park:Dictionary=P.TRAILER_PARKS[j]
        var line:=P.path(park.loop,true)
        var used:Array[Vector2]=[]
        var meters:=0.
        var next:=26.
        var count:=0
        for i in range(1,line.size()-1):
            var a:=line[i-1]
            var b:=line[i]
            meters+=a.distance_to(b)
            if meters<next or i<3 or i>line.size()-4: continue
            next=meters+(23. if j==0 else 26.)
            var tangent:=line[mini(i+2,line.size()-1)]-line[maxi(i-2,0)]
            tangent=tangent.normalized()
            for s:float in [ -1.,1. ]:
                if s>0. and (i+j)%3==0: continue
                var o:=Vector2(-tangent.y,tangent.x)*s
                var setback:=18.9+float((count*7)%3)
                var center:=b+o*setback
                if not park.bounds.grow(-10.).has_point(center) or reserved_build(metro,center,tangent,o): continue
                var crowded:=false
                for p in used:
                    if p.distance_to(center)<17.9:
                        crowded=true
                        break
                if crowded: continue
                used.append(center)
                var lead:=b+o*(setback*.58)
                out.append({"park":j,"id":count,"at":center,"edge":b,"lead":lead,"side":o,"tangent":tangent,"key":Vector2i((center/P.TILE).floor())})
                count+=1
    return out

static func reserved_build(metro:Node3D,p:Vector2,a:Vector2,b:Vector2)->bool:
    for x:float in [-7.5,7.5]:
        for z:float in [-4.,4.]:
            var q:=p+a*x+b*z
            if P.water(q) or metro.clearance(q)<6.:
                return true
    return false

static func part(out:Array,p:Vector3,basis:Basis,offset:Vector3,dim:Vector3,tone:Color)->void:
    B.add(out,p+basis*offset,dim,tone,basis)

static func build(host:Node3D,rows:Array,metro:Node3D)->void:
    if rows.is_empty(): return
    var pavers:Array=[]
    var shell:Array=[]
    var roof:Array=[]
    var detail:Array=[]
    var glaze:Array=[]
    var wheels:Array=[]
    var hull:=StaticBody3D.new()
    hull.name="Trailer footprints"
    host.add_child(hull)
    for lot:Dictionary in rows:
        var q:Vector2=lot.at
        var s:Vector2=lot.side
        var t:Vector2=lot.tangent
        # Z faces away from road; right-hand frame is rotated consistently across both shoulders.
        var basis:=Basis(Vector3(s.y,0.,-s.x),Vector3.UP,Vector3(s.x,0.,s.y))
        var y:float=metro.land_source.drive_ground(q)
        var at:=Vector3(q.x,y,q.y)
        var id:int=lot.id
        var n:int=lot.park
        var l:=10.1+float((id*7+n)%4)*.91
        var w:=3.08+float((id*5+n)%3)*.35
        var hi:=2.56+float((id+n)%3)*.21
        var body:Color=HOUSE[(id*3+n*2)%HOUSE.size()]
        var accent:Color=TRIM[(id+n)%4]
        var bottom:=.61 if id%4!=0 else .76
        # The road-to-pad driveway is itself continuous with the loop rather than a floating lot.
        var entry:Vector2=lot.edge+s*4.32+t*(1.35 if id%2==0 else -1.35)
        var finish:=q-s*(w*.5+1.09)+t*(1.35 if id%2==0 else -1.35)
        var count:=maxi(2,ceili(entry.distance_to(finish)/1.9))
        for j in count:
            var a:=entry.lerp(finish,float(j)/count)
            var b:=entry.lerp(finish,float(j+1)/count)
            var a3:=Vector3(a.x,metro.land_source.drive_ground(a)+.02,a.y)
            var b3:=Vector3(b.x,metro.land_source.drive_ground(b)+.02,b.y)
            var up:Vector3=(b3-a3).normalized()
            var side:=Vector3.UP.cross(up).normalized()
            var frame:=Basis(side,up.cross(side),up)
            B.add(pavers,(a3+b3)*.5,Vector3(4.48,.075,a3.distance_to(b3)+.035),Color("#978d73"),frame)
        part(pavers,at,basis,Vector3(0.,.014,0.),Vector3(l+1.05,.10,w+.80),Color("#979083"))
        part(shell,at,basis,Vector3(0.,bottom+hi*.50,0.),Vector3(l,hi,w),body)
        part(shell,at,basis,Vector3(0.,bottom+.23,0.),Vector3(l+.07,.22,w+.07),accent)
        part(roof,at,basis,Vector3(0.,bottom+hi+.13,0.),Vector3(l+.27,.25,w+.32),accent.darkened(.16))
        B.solid(hull,at+Vector3.UP*(bottom+hi*.5),Vector3(l,hi,w),basis)
        if (id+n)%3==0:
            for s0:float in [-1.,1.]:
                var tilted:=basis*Basis(Vector3.RIGHT,s0*.146)
                part(roof,at,tilted,Vector3(0,bottom+hi+.40,s0*w*.28),Vector3(l+.34,.16,w*.59),accent)
        for s0:float in [-1.,1.]:
            for i in 3:
                var cx:=((float(i)-1.)*.293*l)
                if i==1 and s0<0.: continue
                part(glaze,at,basis,Vector3(cx,bottom+hi*.58,s0*(w*.5+.029)),Vector3(1.31,.75,.091),GLASS)
                part(detail,at,basis,Vector3(cx,bottom+hi*.37,s0*(w*.5+.10)),Vector3(1.49,.081,.20),accent)
            for block in [-.35,.34]:
                part(detail,at,basis,Vector3(block*l,bottom*.45,s0*w*.30),Vector3(.47,bottom,.53),UNDER)
            for m in [-.88,.18]:
                var wp:=at+basis*Vector3(m,.37,s0*w*.36)
                wheels.append(Transform3D((basis*Basis(Vector3.RIGHT,PI*.5)),wp))
        part(detail,at,basis,Vector3(-.48,bottom+hi*.49,-w*.501),Vector3(1.05,hi*.82,.096),accent.darkened(.24))
        for j in 3:
            var z:float=-w*.5-.22-.24*j
            var height:=bottom*(1.-float(j)*.26)
            part(detail,at,basis,Vector3(-.49,height*.5,z),Vector3(1.59,height,.31),WOOD)
        if id%2==0:
            part(roof,at,basis,Vector3(-.74,bottom+hi*.90,-w*.5-1.02),Vector3(l*.50,.098,2.24),accent)
            for x:float in [-l*.245,l*.245]:
                part(detail,at,basis,Vector3(x-.74,(bottom+hi*.90)*.5,-w*.5-2.06),Vector3(.092,bottom+hi*.90,.096),WOOD)
        part(detail,at,basis,Vector3(l*.52,.43,0.),Vector3(.43,.11,1.05),UNDER)
        part(detail,at,basis,Vector3(l*.552,.37,0.),Vector3(.84,.103,.134),UNDER)
        if id%3==0:
            part(detail,at,basis,Vector3(-l*.61,.51,w*.43),Vector3(.72,.98,.60),Color("#6c7b70"))
            part(detail,at,basis,Vector3(-l*.61,1.03,w*.43),Vector3(.79,.081,.69),accent)
    B.build(host,pavers,"Trailer gravel drives",false,"ground")
    B.build(host,shell,"Trailer siding")
    B.build(host,roof,"Trailer roof and porch canopies")
    B.build(host,detail,"Steps, skirting and trailer fittings")
    B.build(host,glaze,"Opaque trailer windows",false,"architectural_glass")
    if wheel==null:
        wheel=CylinderMesh.new()
        wheel.top_radius=.348
        wheel.bottom_radius=.348
        wheel.height=.23
        wheel.radial_segments=9
        wheel.rings=0
        var paint:=StandardMaterial3D.new()
        paint.albedo_color=UNDER
        paint.roughness=.96
        wheel.material=paint
    var mult:=MultiMesh.new()
    mult.transform_format=MultiMesh.TRANSFORM_3D
    mult.mesh=wheel
    mult.instance_count=wheels.size()
    for i in wheels.size(): mult.set_instance_transform(i,wheels[i])
    var set_:=MultiMeshInstance3D.new()
    set_.name="Trailer axles"
    set_.multimesh=mult
    set_.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    host.add_child(set_)

static func entrance(host:Node3D,park:Dictionary,metro:Node3D)->void:
    var line:=P.path(park.entry,true)
    var p:=line[4]
    var dir:=line[3].direction_to(line[5])
    var right:=Vector2(dir.y,-dir.x)
    p+=right*12.5
    if park.code == "HC":
        ROADSIDE.entrance(host, p, p.direction_to(line[4]), metro.land_source.drive_ground)
        return
    var y:float=metro.land_source.drive_ground(p)
    var pos:=Vector3(p.x,y,p.y)
    var shapes:Array=[]
    for side:float in [-1.,1.]:
        B.add(shapes,pos+Vector3(side*2.48,1.28,0.),Vector3(.256,2.56,.257),WOOD)
    B.add(shapes,pos+Vector3.UP*2.48,Vector3(5.82,1.04,.19),Color("#426057"))
    B.build(host,shapes,"Park entrance sign")
    var text:=Label3D.new()
    text.text=park.name
    text.position=pos+Vector3(0,2.48,-.12)
    text.rotation.y=PI
    text.font_size=72
    text.pixel_size=.009
    text.modulate=SIGN_COLOR
    text.outline_size=2
    host.add_child(text)
