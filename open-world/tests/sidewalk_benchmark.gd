extends SceneTree
const WORLD := preload("res://scripts/world/practice_world.gd")
const SIDEWALK := preload("res://scripts/world/sidewalk_collection.gd")
const TRACK := [Vector2(0,10.70), Vector2(0,28), Vector2(0,172), Vector2(0,348), Vector2(-165,348),
    Vector2(-355,348),Vector2(-355,172),Vector2(-165,172),Vector2(0,172),Vector2(0,348),Vector2(0,540),
    Vector2(170,540),Vector2(345,540)]
const STEP := .826
const SPEED := 49.56

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var world := WORLD.new()
    world.sidewalk_enabled="--candidate" in OS.get_cmdline_user_args()
    var started := Time.get_ticks_usec()
    root.add_child(world)
    var startup := (Time.get_ticks_usec()-started)*.001
    var peaks := {"resident":0,"new_batches":0,"new_surfaces":0,"new_triangles":0}
    var place_count := 0
    var kinds := {}
    var attachments: Array[float]=[]
    var cached_counts := {}
    for block in world.block_data.values():
        for key in block.sidewalk:
            kinds[key]=true
            place_count+=block.sidewalk[key].size()
    var touched := {}
    for k in range(TRACK.size()-1):
        var from:Vector2=TRACK[k]
        var to:Vector2=TRACK[k+1]
        var div := ceili(from.distance_to(to)/STEP)
        var dir := (to-from).normalized()
        for i in range(div+1):
            var p := from.lerp(to,float(i)/div)
            world.last_attach_ms = 0.
            world.update_streaming(Vector3(p.x,0,p.y),Vector3(dir.x,0,dir.y)*SPEED)
            if world.last_attach_ms>0.:
                attachments.append(world.last_attach_ms)
            peaks.resident=maxi(peaks.resident,world.resident.size())
            if i%8!=0: continue
            var n := 0
            var surfaces := 0
            var total_tris := 0
            for resident in world.resident.values():
                for inst in resident.get_children():
                    if not inst is MultiMeshInstance3D or not inst.name.begins_with("Sidewalk_"):
                        continue
                    n+=1
                    var mesh: Mesh=inst.multimesh.mesh
                    touched[inst.name]=true
                    surfaces += mesh.get_surface_count()
                    if not cached_counts.has(mesh):
                        var triangles := 0
                        for surface in mesh.get_surface_count():
                            var a := mesh.surface_get_arrays(surface)
                            triangles += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX]!=null else a[Mesh.ARRAY_VERTEX].size())/3
                        cached_counts[mesh]=triangles
                    total_tris += int(cached_counts[mesh])*inst.multimesh.instance_count
            peaks.new_batches=maxi(peaks.new_batches,n)
            peaks.new_surfaces=maxi(peaks.new_surfaces,surfaces)
            peaks.new_triangles=maxi(peaks.new_triangles,total_tris)
            await process_frame
    attachments.sort()
    var p95 := attachments[ceili(attachments.size()*.95)-1] if not attachments.is_empty() else 0.
    var result := {"mode":"candidate" if world.sidewalk_enabled else "baseline","renderer":"headless CPU / no GPU timings",
        "startup_ms":startup,"samples":attachments.size(),"p95_attach_ms":p95,"peak_attach_ms":world.peak_attach_ms,
        "crossings":world.crossings,"late":world.late_crossings,"peak":peaks,"assets_on_map":kinds.size(),
        "total_placements":place_count,"assets_on_route":touched.size()}
    print("SIDEWALK_BENCH ",JSON.stringify(result))
    var passed: bool=world.late_crossings==0 and peaks.resident<=12 and (not world.sidewalk_enabled or (kinds.size()==8 and touched.size()==8 and place_count>=16))
    world.queue_free()
    await process_frame
    quit(0 if passed else 1)
