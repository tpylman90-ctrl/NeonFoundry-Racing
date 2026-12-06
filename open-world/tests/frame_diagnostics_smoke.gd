extends SceneTree
const PROBE := preload("res://scripts/world/frame_diagnostics.gd")

func _initialize() -> void:
    var probe := PROBE.new()
    var now := 2000
    probe.sample_at(now)
    for i in range(240):
        now+=50000 if i%10==0 else 33333
        probe.sample_at(now)
    assert(probe.frame_percentiles().is_equal_approx(Vector2(33.333,50.)))
    assert(probe.samples.size()==probe.CAPACITY)
    probe.suspend()
    now+=2000000
    probe.sample_at(now)
    assert(probe.frame_percentiles().is_equal_approx(Vector2(33.333,50.)))
    probe.reset(0)
    probe.sample_at(now)
    for j in range(267):
        now+=16667
        probe.sample_at(now)
    assert(probe.samples.size()==probe.CAPACITY)
    assert(probe.frame_percentiles().is_equal_approx(Vector2(16.667,16.667)))
    assert(probe.caption().contains("p50/p95"))
    print("FRAME_DIAGNOSTICS_SMOKE: PASS | monotonic p50/p95, pause discard, bounded ring and HUD")
    quit()
