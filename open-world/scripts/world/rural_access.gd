extends RefCounted
## Minor access lanes follow terrain and never enter the paved route index.
const METRO := preload("res://scripts/world/metro_plan.gd")
const GRAVEL := preload("res://assets/city/materials/gravel.png")
const HALF := 2.72
const REACH := 146.0
static var dirt_material:StandardMaterial3D

static func nearest(p:Vector2,paths:Array) -> float:
    var gap:=INF
    for lane:Dictionary in paths:
        var line:PackedVector2Array=lane.line
        if not (lane.bounds as Rect2).grow(6.).has_point(p): continue
        for j in range(1,line.size()):
            gap=minf(gap,p.distance_to(Geometry2D.get_closest_point_to_segment(p,line[j-1],line[j])))
    return gap

static func select(lots:Array,roads:Array,area:Rect2,surface:Callable,clearance:Callable,obstacles:Array,already:Array=[]) -> Array:
    var paths:Array=[]
    for lot:Dictionary in lots:
        var p:Vector2=lot.p
        var rect:Rect2=lot.rect
        var candidates:Array=[]
        for road:Array in roads:
            if road[3]: continue # No private driveways directly onto a freeway or guarded road.
            var a:Vector2=road[0]
            var b:Vector2=road[1]
            var span:=a.distance_to(b)
            if span<2.8: continue
            var dir:Vector2=(b-a)/span
            var best:=clampf((p-a).dot(dir),1.25,span-1.25)
            var q:=a+dir*best
            var gap:=q.distance_to(p)-float(road[2])*.5
            if gap<REACH and gap>5. and area.has_point(q):
                candidates.append([gap,q,dir,float(road[2])*.5])
        candidates.sort_custom(func(a:Array,b:Array)->bool: return a[0]<b[0])
        var result:Dictionary={}
        for j in mini(candidates.size(),15):
            var r:Array=candidates[j]
            var q:Vector2=r[1]
            var road_dir:Vector2=r[2]
            var normal:=Vector2(-road_dir.y,road_dir.x)
            if (p-q).dot(normal)<0.: normal=-normal
            var front:Vector2=lot.get("front",Vector2.ZERO)
            var faces:Array=[Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]
            faces.sort_custom(func(a:Vector2,b:Vector2)->bool:
                return (q-p).normalized().dot(a)+front.dot(a)*.52>(q-p).normalized().dot(b)+front.dot(b)*.52)
            for face:Vector2 in faces:
                var ext:=absf(face.x)*rect.size.x*.5+absf(face.y)*rect.size.y*.5
                var finish:=p+face*(ext+4.55)
                var start:=q+normal*(float(r[3])-.78)
                if float(clearance.call(start)) < -1.75: continue
                if float(clearance.call(finish)) < HALF+.3: continue
                var length:=start.distance_to(finish)
                if length<5.2 or length>REACH: continue
                var k1:=start+normal*minf(14.,length*.28)
                var k2:=finish+face*minf(12.,length*.23)
                var line:=PackedVector2Array()
                var count:=ceili(length/1.9)+2
                var good:=true
                var bounds:=Rect2(start,Vector2.ZERO)
                var height:=float(surface.call(start))
                for i in count+1:
                    var t:=float(i)/count
                    var xy:=start.bezier_interpolate(k1,k2,finish,t)
                    var edge:=float(clearance.call(xy))
                    if not area.has_point(xy) or METRO.water(xy) or (i>0 and edge < lerpf(-.72,HALF+.15,minf(1.,start.distance_to(xy)/6.5))):
                        good=false
                        break
                    # Sparse access, not a tangle of roads through each other or nearby trees/buildings.
                    for block:Rect2 in obstacles:
                        if block.grow(HALF+.8).has_point(xy):
                            good=false
                            break
                    if not good or nearest(xy,paths)<HALF*2.+.65 or nearest(xy,already)<HALF*2.+.65:
                        good=false
                        break
                    var h:=float(surface.call(xy))
                    if i>0 and absf(h-height)>line[-1].distance_to(xy)*.235+.015:
                        good=false
                        break
                    height=h
                    bounds=bounds.expand(xy)
                    line.append(xy)
                if good:
                    result={"line":line,"bounds":bounds,"site":p,"entry":start}
                    break
            if not result.is_empty(): break
        if not result.is_empty(): paths.append(result)
    return paths

static func visual_floor(p:Vector2,area:Rect2,dims:Vector2,ground:Callable)->float:
    # Match the two triangles of the existing terrain mesh, including its diagonal.
    var delta:=area.size/dims
    var grid:=(p-area.position)/delta
    var cell:=(grid.floor()).clamp(Vector2.ZERO,dims-Vector2.ONE)
    var uv:=(grid-cell).clamp(Vector2.ZERO,Vector2.ONE)
    var q:=area.position+cell*delta
    var a:=float(ground.call(q))
    var b:=float(ground.call(q+Vector2(delta.x,0.)))
    var c:=float(ground.call(q+Vector2(0.,delta.y)))
    if uv.x+uv.y<=1.:
        return a+(b-a)*uv.x+(c-a)*uv.y-.105
    var d:=float(ground.call(q+delta))
    return d+(b-d)*(1.-uv.y)+(c-d)*(1.-uv.x)-.105

static func mount(host:Node3D, paths:Array, surface:Callable,terrain:Callable) -> void:
    mount_sliced(host,paths,surface,terrain)

static func surface_material()->StandardMaterial3D:
    if dirt_material==null:
        dirt_material=StandardMaterial3D.new()
        dirt_material.albedo_texture=GRAVEL
        dirt_material.vertex_color_use_as_albedo=true
        dirt_material.roughness=.99
        dirt_material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    return dirt_material

static func mount_sliced(host:Node3D, paths:Array, surface:Callable,terrain:Callable,pacer:Node=null) -> void:
    if paths.is_empty(): return
    var v:=PackedVector3Array()
    var uv:=PackedVector2Array()
    var n:=PackedVector3Array()
    var ix:=PackedInt32Array()
    var colors:=PackedColorArray()
    const WIDTH := [-1.,-.74,-.42,0.,.42,.74,1.]
    const SOIL := [Color("#756940"),Color("#af916b"),Color("#987955"),Color("#b4a07a"),Color("#987955"),Color("#af916b"),Color("#756940")]
    for lane:Dictionary in paths:
        var line:PackedVector2Array=lane.line
        var base:=v.size()
        for j in line.size():
            if pacer != null and pacer.due(): await pacer.next_slice
            var heading:=line[maxi(0,j-1)].direction_to(line[mini(j+1,line.size()-1)])
            var side:=Vector2(-heading.y,heading.x)
            for u in WIDTH.size():
                var fraction:float=WIDTH[u]
                var taper:=lerpf(1.27,1.,smoothstep(0.,6.,line[0].distance_to(line[j])))
                var q:=line[j]+side*HALF*fraction*taper
                var land_y:=float(surface.call(q))
                # At the join, the asphalt remains above the gravel. The lane edges sink into the verge.
                var rise:=lerpf(.011,.14,smoothstep(0.,4.,line[0].distance_to(line[j])))
                var distance:=line[0].distance_to(line[j])
                var floor_y:=float(terrain.call(q))+.047
                if u==0 or u==WIDTH.size()-1:
                    rise-=.065
                    floor_y-=.012
                var level:=land_y+rise
                if distance>2.6:
                    level=maxf(level,floor_y)
                v.append(Vector3(q.x,level,q.y))
                uv.append(q*.42)
                n.append(Vector3.UP)
                var tint:Color=SOIL[u]
                colors.append(tint.lerp(Color("#b6a581"),.065*(1.+sin(q.x*.11+q.y*.09))))
                if j==line.size()-1 or u==WIDTH.size()-1: continue
                var a:=base+j*WIDTH.size()+u
                ix.append_array([a,a+1,a+WIDTH.size(),a+1,a+1+WIDTH.size(),a+WIDTH.size()])
    # Godot's front-face winding, matched to the road ribbon.
    for i in range(0,ix.size(),3):
        var flip:=ix[i+1]
        ix[i+1]=ix[i+2]
        ix[i+2]=flip
    var arr:=[]
    arr.resize(Mesh.ARRAY_MAX)
    arr[Mesh.ARRAY_VERTEX]=v
    arr[Mesh.ARRAY_NORMAL]=n
    arr[Mesh.ARRAY_TEX_UV]=uv
    arr[Mesh.ARRAY_COLOR]=colors
    arr[Mesh.ARRAY_INDEX]=ix
    var mesh:=ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
    mesh.surface_set_material(0,surface_material())
    var node:=MeshInstance3D.new()
    node.name="Rural access lanes"
    node.mesh=mesh
    node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    host.add_child(node)
