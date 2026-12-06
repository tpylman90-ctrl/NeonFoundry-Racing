extends SceneTree
const WORLD := preload("res://scripts/world/practice_world.gd")
const URBAN := preload("res://scripts/world/urban_assembly.gd")
const TRACK := [Vector2(0,10.70), Vector2(0,28), Vector2(0,172), Vector2(0,348), Vector2(-165,348),
    Vector2(-355,348),Vector2(-355,172),Vector2(-165,172),Vector2(0,172),Vector2(0,348),Vector2(0,540),
    Vector2(170,540),Vector2(345,540)]
const STEP := .826
const SPEED := 49.56

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var world := WORLD.new()
    world.urban_enabled="--candidate" in OS.get_cmdline_user_args()
    var started := Time.get_ticks_usec()
    root.add_child(world)
    var startup := (Time.get_ticks_usec()-started)*.001
    var peaks := {"resident":0,"new_batches":0,"new_surfaces":0,"new_triangles":0}
    var place_count := 0
    var kinds := {}
    var attachments: Array[float]=[]
    var cached_counts := {}
    for block in world.block_data.values():
        for item in block.urban:
            kinds[item[0]]=item[2]
            place_count+=1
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
                var venue: Node3D=resident.get_node_or_null("UrbanKit")
                if venue==null: continue
                for inst in venue.find_children("*","MeshInstance3D",true,false):
                    n+=1
                    var mesh: Mesh=inst.mesh
                    if str(inst.name).begins_with("Venue") or str(inst.name).begins_with("Anchor"):
                        touched[str(inst.name)]=true
                    surfaces += mesh.get_surface_count()
                    if not cached_counts.has(mesh):
                        var triangles := 0
                        for surface in mesh.get_surface_count():
                            var a := mesh.surface_get_arrays(surface)
                            triangles += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX]!=null else a[Mesh.ARRAY_VERTEX].size())/3
                        cached_counts[mesh]=triangles
                    total_tris += int(cached_counts[mesh])
            peaks.new_batches=maxi(peaks.new_batches,n)
            peaks.new_surfaces=maxi(peaks.new_surfaces,surfaces)
            peaks.new_triangles=maxi(peaks.new_triangles,total_tris)
            await process_frame
    attachments.sort()
    var p95 := attachments[ceili(attachments.size()*.95)-1] if not attachments.is_empty() else 0.
    var result := {"mode":"candidate" if world.urban_enabled else "baseline","renderer":"headless CPU / no GPU timings",
        "startup_ms":startup,"samples":attachments.size(),"p95_attach_ms":p95,"peak_attach_ms":world.peak_attach_ms,
        "crossings":world.crossings,"late":world.late_crossings,"peak":peaks,"assets_on_map":kinds.size(),
        "total_placements":place_count,"assets_on_route":touched.size()}
    print("URBAN_BENCH ",JSON.stringify(result))
    if world.urban_enabled:
        print("URBAN_BANK ",JSON.stringify({"meshes":URBAN.bank.keys(),"scans":URBAN.scan_bank.keys(),"lot_counts":kinds}))
    var passed: bool=world.late_crossings==0 and peaks.resident<=12 and (not world.urban_enabled or (kinds.size()==17 and touched.size()>=9 and place_count==17 and URBAN.scan_bank.size()==4 and URBAN.bank.size()==17))
    world.queue_free()
    await process_frame
    quit(0 if passed else 1)
