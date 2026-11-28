# NEBULA 0.9.3 evidence

Captured on the development PC on 2026-11-28 with Godot 4.7.2.stable.official.ed1daf0bf,
GL Compatibility, Windows x64. The probe used `user://nebula_093_probe_saves`; the standalone run
used a throw-away `%APPDATA%` under `D:\NEBULA-build-test`. No real player save was read or written.

The probe was run against the final source state: `PIXEL_SIZE=0.007`, `SPRITE_Y=0.961`, where the
lowest opaque foot row (251) sits on the capsule foot at world Y≈`0.00082` and the idle row (247)
sits at ≈`0.02882`.

## Files

| File | What it shows |
|---|---|
| `probe093-full.json` | Full probe: viewport, player/capsule/sprite Y, 780-frame motion with 12 jumps, three seam drops, chapter grounding, pause/settings/journal state, and all eight puzzle panel/goal rects. |
| `probe093-1366x768.json`, `probe093-1600x900.json`, `probe093-1920x1061.json` | The same UI/puzzle measurements at those window sizes (1920×1061 is the host maximum). |
| `probe093-physics-idle.png` | Chapter 1 player at rest: visible feet on the floor line, not sunk. |
| `probe093-pause.png` | Pause during the chapter intro; only the dimmed world is behind the panel, with no chapter card. |
| `probe093-pause-1280x720.png` … `-1920x1061.png` | Pause at 1280×720, 1366×768, 1600×900 and 1920×1061. |
| `probe093-settings-1280x720.png` … `-1920x1061.png` | Settings overlay over pause at four sizes. `probe093-settings.png` is the 1280 base capture. |
| `probe093-journal-1280x720.png` … `-1920x1061.png` | Journal overlay over pause at four sizes. `probe093-journal.png` is the 1280 base capture. |
| `probe093-power-routing-*.png` | Rotate-grid host with the goal line, 4×3 grid, focus border and buttons at four sizes. |
| `probe093-light-spectrum-*.png` | Light-mix host at four sizes. |
| `probe093-puzzle-*.png` | All eight puzzle hosts at 1280×720: airlock-code, array-alignment, echo-calibration, irrigation-flow, light-spectrum, memory-weave, power-routing, resonance-sync. |
| `menu-standalone.png` | Extracted final 0.9.3 ZIP outside the repo, normal launch, footer `NEBULA 0.9.3-rc1 · GODOT 4.7.2`. |
| `windowed-tests.log` | Full Godot windowed suite output: 208 checks, 0 failures. |
| `web-tests.log` | Full Playwright output: 79 passed. |

## Capture notes

- Probe images are written from the running viewport, so they show exactly what the UI renders.
- The host display cannot hold a 1920×1080 client window. Requesting `1920x1080` produced a
  **1920×1061** window; the project's 1920×1080 logical viewport still applied and the 1004×760
  puzzle panel fit. No 1920×1080 screenshot is claimed.
- The pause screenshot is deliberately taken after the chapter intro starts, because the intro
  tween was the cause of the title reappearing over the pause dimmer.
- The probe script was a temporary diagnostic harness and is not part of the product or export.
- The standalone menu was captured with `PrintWindow` (client area only) after launching the
  extracted final `NEBULA.exe`; the image is 1280×720 with no window chrome.

## Not in this folder

Human pause/gamepad/puzzle playthrough recordings, clean-machine launch, a 1920×1080 physical
screenshot, and an exported-build full playthrough were not produced. See
`reports/NEBULA_0.9.3_BUILD_REPORT.md` for the remaining human checklist.
