extends RefCounted
const DATA := preload("res://scripts/market/catalog.gd")
var running := false
var stage := 0
var remaining := 0.
var last := Vector2.ZERO

func start(pos: Vector2) -> bool:
    if running or pos.distance_to(DATA.PLACES.courier.position)>15.:
        return false
    running = true
    stage = 0
    remaining = DATA.DELIVERY_SECONDS
    last = pos
    return true

func abort() -> void:
    running = false
    stage = 0
    remaining = 0.

func target() -> Vector2:
    return DATA.DELIVERY[stage] if running else DATA.PLACES.courier.position

func tick(pos: Vector2, dt: float, wallet) -> String:
    if not running:
        return ""
    remaining -= maxf(dt,0.)
    if remaining<=0.:
        abort()
        return "Delivery expired. No credits awarded."
    var gate: Vector2 = DATA.DELIVERY[stage]
    var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(gate,last,pos)
    var step_length := last.distance_to(pos)
    last = pos
    if step_length>12. or nearest.distance_to(gate)>12.0 or step_length<.029:
        return ""
    if stage < DATA.DELIVERY.size()-1:
        stage += 1
        return "Gate cleared. Next: "+DATA.DELIVERY_NAMES[stage]
    if not wallet.earn(DATA.REWARD):
        abort()
        return "Couldn’t save reward. Retry the delivery."
    abort()
    return "Delivery complete · +%d CR"%DATA.REWARD
