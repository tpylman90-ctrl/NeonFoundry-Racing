extends RefCounted
const PLAN := preload("res://scripts/world/region_plan.gd")
const LIMIT := 180.
const WINDOW := 15.
var gates := PLAN.race_gates()
var running := false
var stage := 0
var seconds := 0.

func start() -> void:
    running=true
    stage=0
    seconds=0.

func abort() -> void:
    running=false
    stage=0

func target() -> Vector2:
    return gates[stage] if running else PLAN.START

func tick(p: Vector2,delta: float,profile) -> String:
    if not running:
        return ""
    seconds+=delta
    if seconds>LIMIT or p.x > -1130. or p.y<350. or p.y>920.:
        abort()
        return "Redline trial ended. Restart at the grid."
    if p.distance_to(target())>WINDOW:
        return ""
    stage+=1
    if stage<gates.size():
        return ""
    running=false
    var saved: bool=profile.record_redline(seconds)
    return "Redline lap %.2fs%s" % [seconds,"  •  Personal best" if saved else ""]
