extends RefCounted
## Visual articulation only. Contact and input are handled by the drive session.
const NONE := 0
const APPROACH := 1
const SETTLE := 2
const LANDED := 3
const REJECT_SPEED := 2.0
const SOLE_CLEARANCE := .018
const MAX_RELIEF := .24
const CORNERS := [Vector2(-.55,-.90), Vector2(.55,-.90), Vector2(-.55,.90), Vector2(.55,.90), Vector2.ZERO]

var ready := false
var state := NONE
var down := 0.0
var held := false
var seat_y := 0.0
var refusal := ""
var refusal_time := 0.0
var animation: AnimationPlayer
var duration := 0.0
var hinges: Array[Node3D] = []
var shoes: Array[Node3D] = []
var stamp := -1.0

func attach(root: Node3D, rig: String) -> void:
	ready = false
	animation = null
	hinges.clear()
	shoes.clear()
	if rig in ["fieldhand", "bramble"]:
		animation = root.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if animation != null and animation.has_animation("LandingGear_Stow"):
			duration = animation.get_animation("LandingGear_Stow").length
			animation.play("LandingGear_Stow")
			animation.pause()
			ready = true
	elif rig == "b2":
		for suffix in ["Front_L","Front_R","Rear_L","Rear_R"]:
			var hip := root.find_child("LandingHip_" + suffix, true, false) as Node3D
			var foot := root.find_child("LandingFoot_" + suffix, true, false) as Node3D
			if hip == null or foot == null: break
			hinges.append(hip)
			shoes.append(foot)
		ready = hinges.size() == 4
	reset()

func reset() -> void:
	state = NONE
	held = false
	refusal = ""
	refusal_time = 0.0
	down = 0.0
	stamp = -1.0
	pose()

func reject(why: String) -> void:
	state = NONE
	refusal = why
	refusal_time = 3.0

func tick_visual(delta: float) -> void:
	refusal_time = maxf(refusal_time - delta, 0.0)
	var target := 1.0 if state >= SETTLE else 0.0
	down = move_toward(down, target, delta / 1.2)
	pose()

func pose() -> void:
	if not ready or stamp == down: return
	stamp = down
	if is_instance_valid(animation):
		animation.seek(duration * (1.0 - down), true)
	else:
		# Compress the original articulated linkage along travel; compensate the
		# nested shoe so its physical thickness stays constant.
		var stroke := lerpf(.39, 1.0, smoothstep(0.0,1.0,down))
		for i in hinges.size():
			hinges[i].scale.y = stroke
			shoes[i].scale.y = 1.0 / stroke

static func terrain_ok(heights: PackedFloat32Array) -> bool:
	if heights.size() != CORNERS.size(): return false
	var lo := INF
	var hi := -INF
	for h: float in heights:
		lo = minf(lo,h)
		hi = maxf(hi,h)
	return hi - lo <= MAX_RELIEF
