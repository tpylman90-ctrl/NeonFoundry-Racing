extends RefCounted
## Bounded reuse of fully detached geometry tiles. Nothing in this pool renders
## or participates in physics until it is mounted back under its normal parent.
var capacity: int
var entries := {}
var recent: Array[Vector2i] = []
var hits := 0
var peak := 0

func _init(limit: int) -> void:
    capacity=limit

func take(key: Vector2i) -> Node3D:
    if not entries.has(key):
        return null
    var result: Node3D=entries[key]
    entries.erase(key)
    recent.erase(key)
    hits+=1
    return result

func put(host: Node3D,key: Vector2i,node: Node3D) -> void:
    host.remove_child(node)
    entries[key]=node
    recent.append(key)
    while recent.size()>capacity:
        var oldest: Vector2i=recent.pop_front()
        entries[oldest].free()
        entries.erase(oldest)
    peak=maxi(peak,entries.size())

func purge() -> void:
    for node in entries.values():
        node.free()
    entries.clear()
    recent.clear()
