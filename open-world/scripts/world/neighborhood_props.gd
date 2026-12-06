extends RefCounted
const KIT := preload("res://scripts/world/street_prop_models.gd")
const ACCESS := preload("res://scripts/world/rural_access.gd")
const P := preload("res://scripts/world/metro_plan.gd")
const SHOPS := preload("res://scripts/market/street_shops.gd")
const LIMIT := 40
const POCKETS := [
    ["rack","cycle","parking_meter","hydrant","litter_bin"],
    ["bench","planter","news_box","transit_pole","litter_bin"],
    ["stacked_pallets","cargo_trolley","warehouse_cage","cones","drums"],
    ["trail_marker","tackle_chest","bench","litter_bin","utility_box"]
]
const FRONTAGES := [
    ["cafe_table","a_frame","planter","news_box"],
    ["stacked_pallets","cargo_trolley","drums","warehouse_cage","dock_bumper","hose_reel","cones"],
    ["bench","planter","garden_cart","utility_box"],
    ["transit_pole","parking_meter","rack","litter_bin"],
    ["parcel_locker","garden_cart","planter","utility_box"]
]

static func add(sites:Array,id:String,p:Vector3,yaw:float,seed:int)->bool:
    if sites.size()>=LIMIT: return false
    var radius:float=KIT.MODEL_RADIUS[id]
    for item:Dictionary in sites:
        var q:Vector3=item.p
        if Vector2(p.x-q.x,p.z-q.z).length_squared()<pow(radius+float(KIT.MODEL_RADIUS[item.id])+.17,2.):
            return false
    sites.append({"id":id,"p":p,"yaw":yaw,"variant":posmod(seed,4)})
    return true

static func road_clear(id:String,p:Vector2,clearance:Callable,lanes:Array) -> bool:
    var r:float=KIT.MODEL_RADIUS[id]
    return not P.water(p) and float(clearance.call(p))>r+.55 and ACCESS.nearest(p,lanes)>ACCESS.HALF+r+.50

static func place_walk(sites:Array,metro:Node3D,lanes:Array,m:Vector2,out:Vector2,dir:Vector2,half:float,walk:float,style:int,seed:int,phase:int)->void:
    # Flat back-of-sidewalk space on a segment already checked for intersections.
    var can_shelter:=style==0 and (phase%13==0 or (m.x>1045. and m.x<1055. and absf(m.y-2605.)<6. and out.x>.8))
    var id:String="shelter" if can_shelter else POCKETS[mini(style,3)][posmod(seed,5)]
    var gap:=minf(walk-.95,4.85) if style<=2 else walk+.95
    var p:=m+out*(half+gap)
    if not road_clear(id,p,metro.clearance,lanes): return
    var y:float=metro.land_source.drive_ground(p)+(.27 if style<=2 else -.02)
    var yaw:=atan2(-out.x,-out.y)
    if not add(sites,id,Vector3(p.x,y,p.y),yaw,seed): return
    var next:=p+dir*3.
    var follow:="transit_pole" if can_shelter else ("cycle" if id=="rack" else "")
    if not follow.is_empty() and road_clear(follow,next,metro.clearance,lanes):
        var next_h:float=metro.land_source.drive_ground(next)+.27
        add(sites,follow,Vector3(next.x,next_h,next.y),yaw if can_shelter else yaw+PI*.18,seed+1)

static func frontage(sites:Array,lots:Array,blocks:Array,bounds:Rect2,land:Callable,clearance:Callable,lanes:Array,freight:bool,downtown:bool)->void:
    for i in lots.size():
        if not freight and not downtown and i%3!=0: continue
        if sites.size()>=18: return
        var lot:Dictionary=lots[i]
        var p:Vector2=lot.p
        var rect:Rect2=lot.rect
        var head:Vector2=lot.front
        var tangent:=Vector2(-head.y,head.x)
        var seed:=posmod(floori(p.x)*19+floori(p.y)*27,813)
        if downtown and seed%3==0: head=-head
        var ids:Array=FRONTAGES[1 if freight else (0 if downtown else 4)]
        var primary:String=ids[seed%ids.size()]
        for j in range(2 if freight or downtown else 1):
            var id:String=primary if j==0 else ids[(seed+j*2)%ids.size()]
            var q:=p+head*(rect.size.y*.5+2.9)+tangent*float(j*2-1)*minf(rect.size.x*.33,4.6)
            if not bounds.grow(-2.).has_point(q) or not road_clear(id,q,clearance,lanes): continue
            var safe:=true
            for block:Rect2 in blocks:
                if block.grow(float(KIT.MODEL_RADIUS[id])+.28).has_point(q):
                    safe=false
                    break
            if not safe: continue
            var h:=float(land.call(q))
            add(sites,id,Vector3(q.x,h-.04,q.y),atan2(head.x,head.y),seed+j)

static func driveways(sites:Array,lanes:Array,land:Callable,clearance:Callable,other_lanes:Array=[]) -> void:
    for j in lanes.size():
        if sites.size()>=LIMIT: break
        var lane:Dictionary=lanes[j]
        var line:PackedVector2Array=lane.line
        if line.size()<10: continue
        var site:Vector2=lane.site
        var seed:=posmod(floori(site.x*13.+site.y*7.),973)
        if seed%11>=6: continue
        var i:=mini(9,line.size()-3)
        var dir:=line[i-1].direction_to(line[i+1])
        if dir.is_zero_approx(): continue
        var outward:=Vector2(-dir.y,dir.x)
        var primary:String=["mailbox","fence_end","address_post","culvert","irrigation_valve","water_trough","trail_marker"][seed%7]
        var second:String=["fence_end","mailbox","tackle_chest","mailbox"][posmod(seed/7,4)]
        for side:float in [-1.,1.]:
            var id:=primary if side<0. else second
            var q:=line[i]+outward*side*(ACCESS.HALF+float(KIT.MODEL_RADIUS[id])+.95)
            if not road_clear(id,q,clearance,lanes) or ACCESS.nearest(q,other_lanes)<ACCESS.HALF+float(KIT.MODEL_RADIUS[id])+.5: continue
            var h:=float(land.call(q))
            var yaw:=atan2(dir.x,dir.y) if id=="fence_end" else atan2(-dir.x,-dir.y)
            add(sites,id,Vector3(q.x,h-.08,q.y),yaw,seed+int(side))

static func city(sites:Array,infill:Array,roads:Array)->void:
    for lot:Dictionary in infill:
        var p:Vector2=lot.center
        var d:Vector2=lot.inward
        var lateral:=Vector2(-d.y,d.x)
        var ids:Array=FRONTAGES[lot.style]
        var seed:=int(lot.seed)
        for j in 2:
            var id:String=ids[posmod(seed+j*3,ids.size())]
            var opposite:float=-1. if j==0 else 1.
            var q:=p-d*(float(lot.depth)*.5+1.62)+lateral*opposite*(float(lot.width)*.30)
            var r:float=KIT.MODEL_RADIUS[id]
            if not SHOPS.outside_shops(Vector3(q.x,0,q.y),r,r): continue
            var clear:=true
            for road:Dictionary in roads:
                var near:=Geometry2D.get_closest_point_to_segment(q,road.a,road.b)
                if q.distance_to(near)<float(road.width)*.5+r+.5:
                    clear=false
                    break
            if clear: add(sites,id,Vector3(q.x,.06,q.y),atan2(-d.x,-d.y),seed+j)
