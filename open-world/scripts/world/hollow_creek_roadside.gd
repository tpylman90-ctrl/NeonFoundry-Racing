extends RefCounted
## Original CC0 community kit, streamed with the owning plot, not spawned per frame.
const SIGN := preload("res://assets/city/hollow_creek_roadside/park_entrance_sign.tscn")
const PALLET := preload("res://assets/city/hollow_creek_roadside/salvage_parts_pallet.tscn")
const CHEST := preload("res://assets/city/hollow_creek_roadside/rolling_tool_chest.tscn")
const MAIL := preload("res://assets/city/hollow_creek_roadside/mailbox_cluster.tscn")
const UTILITY := preload("res://assets/city/hollow_creek_roadside/utility_pedestal.tscn")

static func place(host: Node3D, scene: PackedScene, at: Vector2, height: float, facing: Vector2) -> Node3D:
	var node := scene.instantiate() as Node3D
	node.position = Vector3(at.x, height, at.y)
	node.rotation.y = atan2(facing.x, facing.y)
	for mesh in node.find_children("*", "GeometryInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(node)
	return node

static func entrance(host: Node3D, p: Vector2, toward: Vector2, ground: Callable) -> void:
	place(host, SIGN, p, ground.call(p), toward)
	var beside := Vector2(toward.y, -toward.x)
	var q := p + beside * 4.1
	place(host, MAIL, q, ground.call(q), toward)
	q = p + beside * 6.1 - toward * 1.0
	place(host, UTILITY, q, ground.call(q), toward)

static func salvage(host: Node3D, ground: Callable) -> void:
	var q := Vector2(-4634.2, 2469.9)
	place(host, PALLET, q, ground.call(q), Vector2.LEFT)
	q = Vector2(-4620.8, 2482.8)
	place(host, CHEST, q, float(ground.call(q)) + .025, Vector2.LEFT)
