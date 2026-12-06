extends RefCounted
## One surface and one fence batch per tile. Lawns conform to terrain, and
## each fence keeps the driveway or parking apron open. No new physics bodies.
const SHORE:=preload("res://scripts/world/metro_shore.gd")
const A:=preload("res://scripts/world/rural_access.gd")
const B:=preload("res://scripts/world/city_batch.gd")
const VERGE:=preload("res://scripts/world/metro_verges.gd")
const SHADER:=preload("res://assets/city/metro_lawn.gdshader")
const GRASS:=preload("res://assets/city/materials/grass.png")
static var surface:ShaderMaterial

static func material()->ShaderMaterial:
    if surface==null:
        surface=ShaderMaterial.new()
        surface.shader=SHADER
        surface.set_shader_parameter("turf",GRASS)
    return surface

static func allowed(q:Vector2,metro:Node3D,paths:Array,half:float)->bool:
    return metro.clearance(q)>half and SHORE.distance(q)>12. and A.nearest(q,paths)>A.HALF+half

static func point(q:Vector2,metro:Node3D,bounds:Rect2)->Vector3:
    return Vector3(q.x,metro.visual_ground(q,bounds)+.055,q.y)

static func part(parts:Array,a:Vector3,b:Vector3,h:float,w:float,color:Color)->void:
    var length:=a.distance_to(b)
    if length<.01: return
    var along:=(b-a)/length
    var side:=Vector3.UP.cross(along).normalized()
    B.add(parts,(a+b)*.5,Vector3(w,h,length+.025),color,Basis(side,along.cross(side),along))

static func build(metro:Node3D,host:Node3D,bounds:Rect2,homes:Array,paths:Array,blocked:Array,pacer:Node=null)->Array:
    var geo:=[PackedVector3Array(),PackedVector3Array(),PackedInt32Array(),PackedColorArray()]
    var parts:Array=[]
    var yards:Array=[]
    for home:Dictionary in homes:
        var place:Vector2=home.p
        var shell:Rect2=home.rect
        var style:=posmod(int(place.x*13.+place.y*7.),5)
        var lot:=shell.grow(4.8+float(style)*.7).intersection(bounds.grow(-1.6))
        if lot.size.x<17. or lot.size.y<15.: continue
        var conflict:=false
        for rect:Rect2 in blocked:
            if rect!=shell and lot.grow(.8).intersects(rect):
                conflict=true
                break
        if conflict: continue
        var origin:=lot.position
        var grass:Color=[Color("#597642"),Color("#698348"),Color("#65754a"),Color("#7a834d"),Color("#526e43")][style]
        var color:=Color("#aa9270") if style<2 else Color("#564d3c")
        if style==4: color=Color("#c4bd9f")
        var cells:=0
        var div:=Vector2i(ceili(lot.size.x/4.),ceili(lot.size.y/4.))
        var size:=lot.size/Vector2(div)
        for iz in div.y:
            if pacer != null and pacer.due(): await pacer.next_slice
            for ix in div.x:
                var p:=origin+Vector2(ix,iz)*size
                if shell.encloses(Rect2(p,size)): continue
                var q:=p+size
                if not allowed((p+q)*.5,metro,paths,1.5): continue
                if not allowed(p,metro,paths,.45) or not allowed(q,metro,paths,.45): continue
                var a:=point(p,metro,bounds)
                var b:=point(Vector2(q.x,p.y),metro,bounds)
                var c:=point(Vector2(p.x,q.y),metro,bounds)
                var d:=point(q,metro,bounds)
                var cover:=grass.darkened(.065+.09*sin(p.x*.29+p.y*.24))
                # Match Godot front-face winding at both terrain triangles.
                VERGE.quad(geo,a,b,c,d,cover)
                cells+=1
        if cells<1: continue
        yards.append(lot)
        var corners:=[origin,Vector2(lot.end.x,origin.y),lot.end,Vector2(origin.x,lot.end.y)]
        for side in 4:
            var q:Vector2=corners[side]
            var e:Vector2=corners[(side+1)%4]
            var count:=ceili(q.distance_to(e)/4.25)
            for j in count:
                if pacer != null and pacer.due(): await pacer.next_slice
                var a:=q.lerp(e,float(j)/count)
                var b:=q.lerp(e,float(j+1)/count)
                var mid:=(a+b)*.5
                if not allowed(a,metro,paths,1.45) or not allowed(b,metro,paths,1.45) or not allowed(mid,metro,paths,1.85): continue
                var va:=point(a,metro,bounds)
                var vb:=point(b,metro,bounds)
                if absf(va.y-vb.y)>a.distance_to(b)*.35: continue
                if style<3:
                    for y:float in [.31,.73]:
                        part(parts,va+Vector3.UP*y,vb+Vector3.UP*y,.108,.094,color)
                else:
                    part(parts,va+Vector3.UP*.51,vb+Vector3.UP*.51,.83,.095,color)
                    part(parts,va+Vector3.UP*.976,vb+Vector3.UP*.976,.072,.138,color.lightened(.16))
                B.add(parts,va+Vector3.UP*.48,Vector3(.16,.97,.17),color.darkened(.12))
    var fence:=B.build(host,parts,"Neighborhood fences")
    if fence!=null: fence.visibility_range_end=410.
    if not yards.is_empty():
        host.set_meta("neighborhood_yards",yards)
        host.set_meta("yard_fences",parts.size())
    return geo
