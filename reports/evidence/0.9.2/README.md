# 0.9.2-rc1 evidence

All files are local evidence for the reports in `reports/`. None is a marketing asset.

| File | Provenance |
|---|---|
| `menu-standalone.png` | Extracted release ZIP, isolated `%APPDATA%`, 1280×720 client captured with `PrintWindow`; version `0.9.2-rc1` visible. |
| `chapter-1-continue.png` | Exported release build, loaded a 0.9.2 autosave, chapter 1 `dock-a`; cropped to the 1280×720 game client. Desktop/browser pixels removed. |
| `legacy-chapter-2.png` | Same release build loading a preserved 0.9.1 autosave at chapter 2 `hydro-atrium`; cropped to the game client. |
| `perf-uncapped.json` | Frame probe from the exported measurement build with `--disable-vsync`; menu, chapter 1 idle/pulse, chapters 2/3, journal. |
| `perf-vsync-requested.json` | JSON reports `vsync=1`; the renderer still presented an uncapped rate. Exact launch flags were not independently recorded, so this is not a verified presentation-lock test. |
| `art-contact.png` | Contact sheet of the 10 location plates and 9 portrait cards used for the visual art audit; not a substitute for opening the editable sources. |
| `hardware.json` | `Win32_*` facts captured on the target PC. |

Test/probe harnesses live under `game/tests/` and are excluded from the release export. Raw logs live outside
the repository in `D:\NEBULA-build-test\`; the important results are quoted in the reports.

These screenshots prove launch/load rendering only. They do **not** prove a human completed a chapter,
solved a puzzle, used the journal/inventory, or saw an ending.
