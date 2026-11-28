# NEBULA 0.9.2 — Runtime Performance

**Date:** 2026-11-28  
**Game build measured:** separate release export `D:\NEBULA-build-test\perf-release\NEBULA-perf.exe`
(119,117,616 bytes) containing `game/tests/perf_probe.tscn`. **Not the shipped artifact.**  
**Renderer:** Godot 4.7.2 `gl_compatibility`, window 1280×720  
**Machine:** Intel Core i5-8400 (6C/6T), 17,034,219,520 bytes RAM, NVIDIA GeForce GTX 1050 2 GB,  
Windows 10 Home Single Language 19045, NVIDIA driver 31.0.15.5186  
**Verdict:** the sampled scenes have large 60 FPS headroom on this machine. This is not a universal
hardware guarantee, a memory certification, or proof of a VSync presentation lock.

## 1. Method

The probe runs a real release export, drives the game into each scene, waits for rendering to settle,
then records per-frame times for a fixed window. It samples: menu, chapter 1 idle, chapter 1 with an
Echo Pulse reveal, chapter 2 idle, chapter 3 idle, and the journal. It does not sample every puzzle,
the finale, or combat/particle-heavy moments (the game has no combat).

- Frame time = engine frame delta; P50/P95/P99 are computed from all frames in the window.
- `max_ms` is the worst single frame, including shader/pipeline warm-up.
- Draw calls, nodes and objects are engine counters at the sample point.
- Two runs: uncapped (no VSync) and with VSync requested (`vsync=1` in the project settings).
- Raw evidence: `reports/evidence/0.9.2/perf-uncapped.json`, `perf-vsync-requested.json`, `hardware.json`.

**Instrumentation caveat:** the probe build is not byte-identical to the shipped EXE. It adds a test
scene and probe script, excluded from the release. Rendering settings and content are the same, but
the measurements describe the probe build, not a profiler attached to the shipped binary.

## 2. Uncapped results

| Scene | Avg FPS | P50 ms | P95 ms | P99 ms | Max ms | Draw calls | Nodes |
|---|---:|---:|---:|---:|---:|---:|---:|
| Menu | 2,451.4 | 0.387 | 0.497 | 0.657 | 1.389 | 21 | 36 |
| Chapter 1 idle | 722.7 | 1.389 | 1.852 | 2.083 | 2.408 | 110 | 508 |
| Chapter 1 + Echo Pulse | 645.5 | 1.667 | 1.852 | 2.083 | **16.205** | 114 | 510 |
| Chapter 2 idle | 879.3 | 1.113 | 1.389 | 1.389 | 2.045 | 104 | 503 |
| Chapter 3 idle | 879.5 | 1.102 | 1.389 | 1.667 | 2.327 | 107 | 606 |
| Journal | 883.0 | 1.105 | 1.389 | 1.389 | 2.350 | 119 | 649 |

At a 60 FPS budget of **16.667 ms**, the worst P95 in this table is 1.852 ms (11.1% of the budget);
the worst single frame is 16.205 ms (97.2% of one 60 FPS frame). That single pulse frame is close to
the budget and is the only sample above 3 ms; it is consistent with one-time effect/shader work rather
than sustained load, but it was not profiled per subsystem.

`process_ms` is reported by the probe (e.g. 3.189 ms in chapter 1 idle) and is not used as a frame-time
claim because it can include work outside the rendered frame and does not reconcile with the measured
delta. The frame-delta distribution above is the primary evidence.

## 3. VSync-requested results

| Scene | Avg FPS | P95 ms | Max ms |
|---|---:|---:|---:|
| Menu | 2,415.7 | 0.526 | 1.174 |
| Chapter 1 idle | 852.6 | 1.389 | 2.579 |
| Chapter 1 + Echo Pulse | 846.2 | 1.389 | 13.721 |
| Chapter 2 idle | 871.4 | 1.389 | 2.348 |
| Chapter 3 idle | 893.5 | 1.389 | 2.360 |
| Journal | 838.3 | 1.389 | 2.255 |

The JSON reports `vsync: 1`, yet the renderer still presents 838–894 FPS in chapters. This machine's
NVIDIA driver/control panel may override the requested mode, or the launch environment may not have
applied it. **Do not claim a verified 60 Hz presentation lock or tear-free output.** The evidence
supports frame-time headroom, not presentation behavior.

## 4. Interpretation

- **Strong:** 104–119 draw calls, 503–649 nodes and 1.1–1.7 ms median frames in the heavy scenes.
  A 60 FPS target has an order of magnitude of headroom on this GPU/CPU at 1280×720.
- **Watch:** the 16.2 ms pulse spike. It does not break 60 FPS in this sample, but a slower GPU or a
  cold shader cache could turn it into a visible hitch. Re-test after a fresh launch and on the
  minimum-spec machine.
- **Not measured:** 1920×1080 gameplay, 4K, GPU memory, system RAM in use, long-session leaks,
  shader compilation on first run, alt-tab, or the finale. The menu's 21 draw calls are not
  representative of gameplay.
- **No memory claim:** `static_memory_mb` reports `0.0` in this release build, so the probe's memory
  field is unusable. No memory budget is asserted.

## 5. Acceptance against the 60 FPS target

| Criterion | Result |
|---|---|
| Sustained chapter frame time below 16.67 ms | **PASS in samples** — worst P95 1.852 ms |
| No single frame over 16.67 ms | **PASS in samples** — worst 16.205 ms; very close |
| 1080p gameplay measured | **NOT RUN** — 1280×720 only |
| VSync/presentation verified | **NOT RUN** — high rates despite request |
| Memory measured | **NOT RUN** — monitor returned 0.0 |
| Long session / all puzzles / finale | **NOT RUN** |

These are sampled results, not a blanket 60 FPS certification for all hardware or all scenes.

## 6. Reproduction

```powershell
# measurement build only; not shipped
& 'D:\NEBULA-build-test\perf-release\NEBULA-perf.exe' --disable-vsync
# wait for the probe to write:
# %APPDATA%\Godot\app_userdata\NEBULA- Echoes of the Lost Signal\perf_probe.json
```

Run once per mode, close only after the JSON contains the `journal` sample (the probe writes at the
end). The exact launch flags for the VSync run must be recorded with the JSON; the evidence here does
not independently confirm the presentation mode.

## 7. Conclusion

Performance is a strength of this candidate on the target desktop: the sampled gameplay scenes are
far below the 16.67 ms 60 FPS budget, with a single near-budget pulse spike. The claim stops there.
Before 1.0, repeat at 1920×1080, on a cold start and on minimum-spec hardware, verify VSync behavior,
and add a real memory measurement.
