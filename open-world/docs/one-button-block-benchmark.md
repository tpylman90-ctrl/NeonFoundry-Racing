# One-button block benchmark (v60)

From the main menu tap **Block Benchmark**. The real Free Drive craft drives
the same 1.067 km northbound Trinity route automatically, Original blocks
first and Merged blocks second. Stream Baked, daylight, Near shadows, Adaptive
detail, City Kit On, and the chase camera are fixed for both runs. No steering
or throttle input is required or accepted during the run. Budget about a
minute, depending on the phone.

The benchmark uses in-place route resets and ignores loading and the short
parked settle interval. If interrupted by app backgrounding, if the route
doesn't complete, or if the test cannot verify the intended block mode, it
shows an interruption notice rather than publishing a partial comparison.
Cancel stops the automatic drive.

The result screen shows average FPS from complete observed frame intervals,
p95, p99, the worst frame, intervals at least 33 ms, sampled median draw calls,
and actual merged blocks loaded. These are gameplay frame intervals, not GPU
timings. Copy Results copies the comparison table as text. Run Again repeats
the same order; prefer repeated comparisons if the result is close. This is
an initial A/B, not a thermal or order-balanced benchmark.

Free Drive, Graphics Tests, and the story button remain available. The
benchmark is a separate Free Drive mode; it does not write campaign saves.
The headless check opens the real menu option, finishes both runs, validates
the report and tests cancel/return. A headless run is not Android performance
data.
