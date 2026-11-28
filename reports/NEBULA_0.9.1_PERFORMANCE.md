# NEBULA 0.9.1 — Performance

- **Audit date:** 2026-11-28
- **Environment:** Windows, Godot 4.7.2 stable, NVIDIA GeForce GTX 1050, OpenGL 3.3 Compatibility renderer
- **Scope:** game startup/loading, node counts, shutdown cleanliness, static website load and transfer size
- **Limitation:** these are local measurements, not production field data and not a sustained FPS profile

## Godot measurements

Measured with a temporary headless probe that started the main scene and entered each chapter. Values are two samples from the same run; they show consistency, not a statistical distribution.

| Scene | Time to reach state (ms) | Node count |
| --- | ---: | ---: |
| Main menu | 679.2 / 684.7 | — |
| Chapter 1 | 178.8 / 184.8 | 508 |
| Chapter 2 | 141.4 / 141.6 | 503 |
| Chapter 3 | 155.8 / 158.4 | 606 |

Observations:

- Menu startup is under 0.7 s; incremental chapter load is under 0.2 s on this machine.
- Node counts stay in the 500–606 range, with no growth across the chapter sequence.
- Headless shutdown produced no ObjectDB leaked-instance report. The regular 179-check suite also exits cleanly.

**Not measured:** frame time, GPU time, draw calls, memory high-water mark, shader compilation, 1080p/1440p/4K sustained FPS, controller latency, or performance on minimum-spec hardware. Do not turn the load numbers into an FPS claim.

## Website measurements

Collected from the local static export with a desktop 1440×900 viewport, no network throttling, using `performance` timing plus LCP/CLS observation. Local transfer is uncompressed, so these numbers are not production CDN numbers.

| Page | DCL (ms) | Load (ms) | LCP (ms) | CLS | Resources | Transfer | JS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `/ru/` | 32.1 | 212.3 | 284 | 0 | 43 | 997 KB | 457 KB |
| `/en/` | 80.2 | 85.6 | 152 | 0 | — | 976 KB | 457 KB |
| `/ru/chapters/` | 51.3 | 51.4 | 140 | 0 | — | 1,028 KB | — |
| `/ru/downloads/` | 51.3 | 69.2 | 104 | 0 | — | 984 KB | — |
| `/ru/chapters/docking-ring/` | 49.6 | 68.1 | 128 | 0 | 46 | 1,909 KB | — |

All sampled pages had **CLS 0**. LCP is within a few hundred milliseconds locally, but LCP on a cold mobile connection will be dominated by image transfer, not HTML.

### Static export size

| Category | Bytes |
| --- | ---: |
| Total export | 14,715,095 |
| JavaScript | 587,912 |
| CSS | 30,121 |
| Images | 8,948,787 |
| HTML | 1,152,669 |
| Files | 237 |

Nine portrait PNGs are approximately 780 KB each. The export has **no WebP/AVIF** variants and **no responsive `srcset`**; Next images are configured `unoptimized: true` because the site is a static export.

### Game art inventory

| Type | Count | Bytes |
| --- | ---: | ---: |
| `.blend` | 1 | 144,536 |
| `.xcf` | 3 | 536,185 |
| PNG | 57 | 28,190,150 |
| GLB | 10 | 628,432 |

## Findings

| ID | Severity | Finding | Status |
| --- | --- | --- | --- |
| P-01 | Medium | No sustained gameplay frame-time/FPS profile exists; load timings alone cannot prove 60 FPS or minimum-spec performance. | Open, blocked by time/tooling |
| P-02 | Medium | Chapter and detail pages transfer roughly 1–1.9 MB locally, driven by full-size PNGs; mobile/cold-cache cost will be higher. | Open optimization |
| P-03 | Low | No responsive image variants or modern formats; `unoptimized: true` is intentional for static export but leaves bandwidth on the table. | Open |
| P-04 | Low | Nine ~780 KB portraits dominate the image budget; generating smaller variants would improve the worst pages first. | Open |
| P-05 | Informational | Godot load times and node counts are stable on the audit machine; no leak signal. | Verified |

## Recommendations, in order

1. Profile a real 10-minute play session with the Godot profiler on the target GPU and a minimum-spec machine; record frame-time percentiles, draw calls, and memory.
2. Generate 480/960/1440 px WebP or AVIF portrait variants and use `srcset`/`sizes`; prioritize the nine portraits and chapter plates.
3. Add a lightweight performance budget to CI or a local check (page transfer and largest image), so future content does not silently grow the site.
4. Re-measure on a throttled mobile profile and a cold cache before calling the website mobile-ready.
5. Keep the static export configuration explicit; if image optimization is enabled later, verify it still works with `output: export`.

## Performance verdict

No measured blocking performance defect on the audit machine. Website pages are heavier than necessary because of unoptimized art, and the game has no sustained FPS evidence. **Performance is not a 1.0 blocker by itself, but it is not signed off.**
