extends RefCounted
## Monotonic presentation-loop observations: excludes shop/suspend gaps and
## deliberately does not treat process delta or the display refresh as GPU time.
const CAPACITY := 240
const MIN_SAMPLES := 32
var samples := PackedFloat32Array()
var cursor := 0
var previous_us := -1
var warm_frames := 0
var backend := ""

func reset(warm := 24) -> void:
    samples.resize(0)
    cursor=0
    previous_us=-1
    warm_frames=warm

func suspend() -> void:
    previous_us=-1

func sample_at(now_us: int) -> void:
    var before := previous_us
    previous_us=now_us
    if before<0 or now_us<=before:
        return
    if warm_frames>0:
        warm_frames-=1
        return
    var ms := float(now_us-before)/1000.
    if samples.size()<CAPACITY:
        samples.append(ms)
    else:
        samples[cursor]=ms
        cursor=(cursor+1)%CAPACITY

func frame_percentiles() -> Vector2:
    if samples.size()<MIN_SAMPLES:
        return Vector2.ZERO
    var ordered := samples.duplicate()
    ordered.sort()
    return Vector2(ordered[ceili(ordered.size()*.50)-1],ordered[ceili(ordered.size()*.95)-1])

func caption() -> String:
    if backend.is_empty():
        var driver := RenderingServer.get_current_rendering_driver_name()
        backend="OpenGL" if driver.begins_with("opengl") else (driver.capitalize() if not driver.is_empty() else "Renderer?")
    var r := DisplayServer.screen_get_refresh_rate() if DisplayServer.get_name()!="headless" else -1.
    var refresh := "%d Hz"%roundi(r) if r>0.0 else "Hz unknown"
    var cap := str(Engine.max_fps) if Engine.max_fps>0 else "off"
    var q := frame_percentiles()
    var frame := "   ·   p50/p95 %.1f/%.1f ms"%[q.x,q.y] if q.y>0. else "   ·   collecting frame times"
    return "%s   ·   %s   ·   app cap %s%s"%[backend,refresh,cap,frame]
