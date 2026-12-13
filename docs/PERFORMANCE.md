# Performance log

## 0.1.0 — 2026-12-12

Environment: Apple Silicon Mac, macOS 26.6.2, Xcode 27.2, Swift 6.4.2.

| Metric | Result | Method |
|---|---|---|
| Debug application bundle | 3.6 MiB (approx.) | `du -sh` on the locally bundled arm64 build |
| Debug executable | 3,735,840 bytes | `stat -f %z` on the final compiled executable |
| Cold start, RSS, idle CPU | Not measured | Requires an unrestricted Instruments/system process session |
| Large documents, tabs, trees | Not measured | Benchmark with representative projects before public release |

These results are from the initial debug build, not a Release benchmark or an Instruments run. Do not infer resource efficiency from bundle size alone.

## Planned benchmark
- Cold launch to first usable window: five runs, median and range.
- Idle CPU and memory (empty window, open project, 1/10 MB files, 10/100 tabs).
- Large trees and external event bursts; split preview rendering latency.
- Use Instruments Time Profiler, Allocations and System Trace; record configuration and OS.
