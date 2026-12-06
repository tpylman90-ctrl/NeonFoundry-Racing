extends RefCounted
## Height above the local terrain, not relative to altitude at the spawn.
## [max AGL m, max climb m/s, max sink m/s, vertical acceleration m/s², bank degrees]
const TUNING := {
    "E": [0.,0.,0.,0.,9.],    "D": [0.,0.,0.,0.,11.], "C": [5.,4.,4.,8.,17.],
    "B": [24.,8.,8.,13.,24.], "A": [60.,14.,12.,20.,31.],
    "S": [92.,18.,15.,25.,35.], "Exotic": [135.,23.,18.,30.,39.]
}
var rank := "E"
var ceiling := 0.
var climb := 0.
var sink := 0.
var vertical_accel := 0.
var max_bank := 9.
var airborne := false
var target_y := 0.
var vertical_speed := 0.
var roll := 0.
var pitch := 0.
var clock := 0.
var smoothed_steer := 0.
var landing := false

func equip(tier:String) -> void:
    rank=tier if TUNING.has(tier) else "E"
    var a:Array=TUNING[rank]
    ceiling=a[0]
    climb=a[1]
    sink=a[2]
    vertical_accel=a[3]
    max_bank=a[4]
    reset()

func reset() -> void:
    airborne=false
    landing=false
    target_y=0.
    vertical_speed=0.
    roll=0.
    pitch=0.
    clock=0.
    smoothed_steer=0.

func ride_offset(speed:float) -> float:
    if absf(speed)<.3:
        return 0.
    var weight:=smoothstep(.3,8.,absf(speed))
    return weight * (.065+.105*smoothstep(9.,39.,absf(speed))+.025*sin(clock*5.1))

func step(y:float,ground:float,floor_y:float,lift:bool,lower:bool,locked:bool,delta:float) -> float:
    clock+=delta
    if not airborne:
        if not lift or lower or locked or ceiling<=0.:
            return 0.
        airborne=true
        landing=false
        target_y=maxf(y,floor_y)
    var min_y:=floor_y
    var max_y:=maxf(min_y,ground+ceiling)
    if locked or (lower and not lift):
        landing=true
        target_y=move_toward(target_y,min_y,sink*delta)
    elif lift and not lower:
        landing=false
        target_y=minf(max_y,target_y+climb*delta)
    target_y=clampf(target_y,min_y,max_y)
    var error:=target_y-y
    var commanded:=clampf(error*2.8,-sink,climb)
    # Braking distance limits overshoot when the pilot lets go or approaches the surface.
    var braking_speed:=sqrt(2.*vertical_accel*absf(error))
    commanded=clampf(commanded,-braking_speed,braking_speed)
    vertical_speed=move_toward(vertical_speed,commanded,vertical_accel*delta)
    if y>=min_y:
        vertical_speed=maxf(vertical_speed,(min_y-y)/delta)
    if y<=max_y:
        vertical_speed=minf(vertical_speed,(max_y-y)/delta)
    if landing and target_y<=min_y+.055 and y<=min_y+.16 and absf(vertical_speed)<.6:
        airborne=false
        vertical_speed=0.
        landing=false
    return vertical_speed

func impact(normal:Vector3,y:float) -> void:
    if normal.y<-.55 and vertical_speed>0.:
        target_y=minf(target_y,y)
        vertical_speed=0.
    elif normal.y>.55 and vertical_speed<0.:
        # The physics sweep can touch a rooftop or deck. A blocked descent
        # hovers above it rather than snapping below the collider.
        vertical_speed=0.

func tilt(steer:float,speed:float,accel:float,delta:float) -> Vector2:
    smoothed_steer=lerpf(smoothed_steer,steer,1.-exp(-7.5*delta))
    var amount:=smoothstep(.45,16.,absf(speed))
    var limit:=max_bank if airborne else minf(13.,max_bank)
    var bank:float=-deg_to_rad(limit)*smoothed_steer*amount*signf(speed)
    var nose:=clampf(vertical_speed/23.,-.58,.68)*.29 if airborne else .0
    nose-=clampf(accel*.007,-.10,.11)*amount
    nose+=sin(clock*4.1)*.013*amount
    roll=lerpf(roll,bank,1.-exp(-6.0*delta))
    pitch=lerpf(pitch,nose,1.-exp(-6.8*delta))
    return Vector2(pitch,roll)

static func label(tier:String) -> String:
    var meters:=float(TUNING.get(tier,TUNING.E)[0])
    if meters==0.:
        return "Road hover"
    return "%s · %d m ceiling" % ["Skimmer" if tier=="C" else "Powered flight",roundi(meters)]
