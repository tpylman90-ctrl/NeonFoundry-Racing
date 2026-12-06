extends RefCounted
const HOME := preload("res://scripts/housing/home_catalog.gd")
var id:=""
var gates:=PackedVector2Array()
var gate:=0
var elapsed:=0.
var running:=false

func arm(key:String)->bool:
    if running or not HOME.RACES.has(key): return false
    var line:=HOME.route(key)
    if line.size()<12: return false
    id=key
    gates.clear()
    for i in 8:
        gates.append(line[roundi((line.size()-1)*float(i)/7.)])
    gate=0
    elapsed=0.
    return true

func clear()->void:
    id=""
    gates.clear()
    gate=0
    elapsed=0.
    running=false

func next()->Vector2:
    return gates[gate] if gate<gates.size() else Vector2.ZERO

func text()->String:
    if id.is_empty(): return ""
    var title:String=HOME.RACES[id].name
    if not running: return title+" · Follow the gold map pin to the start"
    return "%s   %d/%d   %.0fs left"%[title,gate,gates.size(),maxf(0.,float(HOME.RACES[id].limit)-elapsed)]

func tick(p:Vector2,delta:float,profile:RefCounted)->String:
    if id.is_empty(): return ""
    var spec:Dictionary=HOME.RACES[id]
    if running:
        elapsed+=delta
        if elapsed>float(spec.limit):
            clear()
            return "Time expired. Repost the run from either home's race feed."
    elif p.distance_to(gates[0])<=17.:
        running=true
        gate=1
        return ""
    if not running or p.distance_to(gates[gate])>17.:
        return ""
    gate+=1
    if gate<gates.size(): return ""
    var paid:bool=profile.record_street_run(id,elapsed)
    var message:="%s finished · +%d CR. Your cup is ready to display."%[spec.name,spec.reward] if paid else "Race finished. Couldn’t save the reward."
    clear()
    return message
