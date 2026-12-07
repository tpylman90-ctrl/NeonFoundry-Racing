extends RefCounted
## A clockwise-in-world-view loop along four authentic Trinity road segments.
## X/Z coordinates, not camera poses: this is driven by the normal craft.
const START := Vector2(1050.0,2750.0)
const CENTER := Vector2(925.0,2800.0)
const CORNERS := [Vector2(1050,2900),Vector2(800,2900),Vector2(800,2700),Vector2(1050,2700)]
const CORNER_LEAD := 16.0
const CRUISE := 30.0
const TURN := 11.5

var points := PackedVector2Array()
var marks := PackedFloat32Array()
var turn_starts := PackedFloat32Array()
var turn_ends := PackedFloat32Array()
var cursor := 0
var progress := 0.0
var cross_track := 0.0
var worst_cross_track := 0.0
var finished := false

func _init() -> void:
	_push(START)
	for i in CORNERS.size():
		var corner: Vector2 = CORNERS[i]
		var before: Vector2 = START if i==0 else CORNERS[i-1]
		var after: Vector2 = START if i==CORNERS.size()-1 else CORNERS[i+1]
		var enter := corner+corner.direction_to(before)*CORNER_LEAD
		var leave := corner+corner.direction_to(after)*CORNER_LEAD
		_line(enter)
		turn_starts.append(marks[-1])
		for j in range(1,13):
			var t := float(j)/12
			_push(enter.lerp(corner,t).lerp(corner.lerp(leave,t),t))
		turn_ends.append(marks[-1])
	_line(START)

func _line(p: Vector2) -> void:
	var first := points[-1]
	var count := maxi(1,ceili(first.distance_to(p)/2.5))
	for i in range(1,count+1): _push(first.lerp(p,float(i)/count))

func _push(p: Vector2) -> void:
	marks.append(0.0 if points.is_empty() else marks[-1]+points[-1].distance_to(p))
	points.append(p)

func reset() -> void:
	cursor=0
	progress=0.0
	cross_track=0.0
	worst_cross_track=0.0
	finished=false

func length() -> float: return marks[-1]

func corners_done() -> int:
	var result := 0
	for edge: float in turn_ends:
		result += int(progress>=edge)
	return result

func control(at: Vector3, heading: Vector3, speed: float) -> Vector2:
	var p := Vector2(at.x,at.z)
	var best := INF
	var found := progress
	var new_cursor := cursor
	# Do not jump to the finish segment at the coincident start line.
	for i in range(maxi(0,cursor-2),mini(points.size()-1,cursor+17)):
		var a := points[i]
		var b := points[i+1]
		var q := Geometry2D.get_closest_point_to_segment(p,a,b)
		var d := p.distance_squared_to(q)
		if d < best:
			best=d
			found=marks[i]+a.distance_to(q)
			new_cursor=i
	cross_track=sqrt(best)
	worst_cross_track=maxf(worst_cross_track,cross_track)
	if found>=progress:
		progress=found
		cursor=new_cursor
	finished=progress>=length()-1.1 and p.distance_to(START)<=4.0 and corners_done()==4
	var target_d := minf(length(),progress+clampf(speed*.46,4.5,12.0))
	var target_idx := cursor
	while target_idx+1<marks.size()-1 and marks[target_idx+1]<target_d: target_idx+=1
	var aim := points[target_idx].lerp(points[target_idx+1],inverse_lerp(marks[target_idx],marks[target_idx+1],target_d))
	var forward := Vector2(heading.x,heading.z).normalized()
	var steer := clampf(forward.angle_to(p.direction_to(aim))*2.65,-1.0,1.0)
	var pace := CRUISE
	for i in turn_starts.size():
		if progress>turn_ends[i]+4.0: continue
		var to_turn := maxf(0.0,turn_starts[i]-progress-6.0)
		pace=minf(pace,sqrt(TURN*TURN+2.0*8.2*to_turn))
		break
	return Vector2(steer,pace)
