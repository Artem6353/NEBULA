# NEBULA 0.9.2 — Windows Build Report

**Candidate:** `0.9.2-rc1`  
**Build date:** 2026-11-28 18:31 local  
**Source:** branch `quality/nebula-0.9.2-release-qualification`, based on
`880df0eecad38b9ca13c06d28a2b7a008540c3d6`  
**Engine:** Godot `4.7.2.stable.official.ed1daf0bf`  
**Target:** Windows Desktop x86_64, GL Compatibility renderer  
**Verdict:** Windows build succeeds and launches outside the repository. Clean-machine and human
playtest verification are still outstanding.

## 1. Artifact

| Item | Value |
|---|---|
| Folder | `builds/windows-0.9.2/` |
| Executable | `NEBULA.exe` |
| Executable size | **119,088,776 bytes** |
| Executable SHA-256 | `812053f178b817ff4afe5cc3fcd9cf5578de382ff0621d8550fd038f370ba9ec` |
| File version | `0.9.2.0` |
| Product version | `0.9.2.0` |
| Description | `NEBULA - Echoes of the Lost Signal` |
| Company | `Nebula Project` |
| ZIP | `builds/NEBULA-windows-0.9.2-rc1.zip` |
| ZIP size | **47,789,424 bytes** |
| ZIP SHA-256 | `2a8352e4af1a30b1bf18ec402fe4529481d834664ea9f2315a5a5c4e93e70b72` |
| PCK | Embedded in the EXE |
| Signing | None (unsigned) |

The ZIP contains exactly four files:

| Entry | Uncompressed bytes |
|---|---:|
| `NEBULA.exe` | 119,088,776 |
| `LICENSE.md` | 664 |
| `ASSET_ATTRIBUTION.md` | 4,656 |
| `README.txt` | 429 |

`README.txt` identifies the build as `0.9.2-rc1`, gives the `%APPDATA%` save location and explicitly
says the build has not been verified on a clean machine.

## 2. Export configuration

- Preset: `Windows Desktop`, platform `Windows Desktop`, architecture `x86_64`, embedded PCK.
- `binary_format/embed_pck=true`; no separate `.pck` is needed.
- `application/file_version="0.9.2.0"`, `application/product_version="0.9.2.0"`.
- `exclude_filter="tests/*"`; the test runner and performance probe are not shipped.
- Renderer: `gl_compatibility`, 1920×1080 reference viewport, 1280×720 window, `canvas_items` stretch.
- VSync is requested in project settings.

Command used:

```powershell
& 'C:\Users\artem\Desktop\Godot\Godot_v4.7.2-stable_win64_console.exe' `
  --headless --path 'D:\NEBULA\game' `
  --export-release 'Windows Desktop' 'D:\NEBULA\builds\windows-0.9.2\NEBULA.exe'
```

Packaging command (staging directory already contained only the four intended files):

```powershell
Compress-Archive -Path 'D:\NEBULA\builds\package-0.9.2-rc1\*' `
  -DestinationPath 'D:\NEBULA\builds\NEBULA-windows-0.9.2-rc1.zip' -Force
```

## 3. Build integrity checks

| Check | Result |
|---|---|
| EXE exists and is non-zero | PASS — 119,088,776 bytes |
| EXE PE machine | x86_64 — PE header machine `0x8664` at offset 132 |
| Embedded PCK | PASS — single-file launch works with no adjacent PCK |
| File/product version | PASS — both `0.9.2.0` |
| Test harness excluded | PASS for preset; direct strings search found no `test_runner`/`perf_probe`/`res://tests` markers |
| ZIP entry set | PASS — four intended entries, no source/tests/build junk |
| ZIP hash | Re-measured after packaging; matches `2a8352e4…` |
| Extraction outside repo | PASS — `D:\NEBULA-build-test\final-extracted` |
| Extracted EXE hash | PASS — matches `812053f1…` exactly |
| Headless launch | PASS — `Start-Process … --headless --quit` returned **0** |
| Normal launch | PASS — 1280×720 menu rendered; version footer `0.9.2-rc1`; graceful close returned 0 |
| Clean machine | **NOT RUN** |
| Human playthrough | **NOT RUN** |

The string search is supporting evidence, not a full PCK inventory. The export preset is the
authoritative exclusion mechanism; the first export without it did contain `tests/test_runner.gdc`, so
this was explicitly rechecked after the rebuild.

## 4. Standalone run

1. Extracted the ZIP to `D:\NEBULA-build-test\final-extracted` (outside `D:\NEBULA`).
2. Ran `NEBULA.exe --headless --quit` with an isolated `%APPDATA%`; exit code **0**.
3. Ran the normal EXE with a second isolated `%APPDATA%`; captured the 1280×720 client with
   `PrintWindow` (not a desktop screenshot).
4. Observed the menu, RU copy, `Продолжить` (disabled on the fresh profile), `Новая игра`, and footer
   `NEBULA 0.9.2-rc1 · GODOT 4.7.2`.
5. Closed the main window; process exited **0**.

Evidence: `reports/evidence/0.9.2/menu-standalone.png`.

## 5. Save compatibility check

A preserved 0.9.1 profile (`D:\NEBULA-build-test\appdata-legacy-smoke`) was pointed at the exported
RC. The chapter-2 autosave loaded and rendered `hydro-atrium`; the build wrote a `.bak` and retained
save version 3. Evidence: `reports/evidence/0.9.2/legacy-chapter-2.png`.

This is a successful automated load/render check, **not** a human save/recovery test. The checklist
covers manual saves, autosave, continue, corrupt primary/backup recovery and descending-version
behavior.

## 6. Preserved artifacts (not overwritten)

| Artifact | Size | SHA-256 |
|---|---:|---|
| `builds/NEBULA-windows.zip` (old) | 47,787,595 | `49f08a2c6e27fbaf97571ca852fd1f904095b2b8800cbc05d5c109d73f99f6c7` |
| `builds/windows/` (old export) | preserved | not repacked |
| Recovery ZIP `2026-11-28-1707-nebula-0.9.1-pre-audit.zip` | 125,826,889 | `dae92ca30d21ef6aed7aed5a2409eab2421592b95b8663a33ee8ab2ed26f8407` |
| User-data backup `2026-11-28-1835-appdata-before-0.9.2` | 27 files / 8,762,540 bytes | preserved |

## 7. Reproducibility notes

- The working tree contains the 0.9.2 candidate changes; the exact commit containing this report is
  the branch HEAD reported in the final handoff. The baseline commit is `880df0e…`.
- Godot export templates for 4.7.2 must be installed; this machine used the editor/console binary and
  the installed templates.
- `D:\NEBULA-build-test\perf-release\NEBULA-perf.exe` (119,117,616 bytes) is a **separate**
  measurement build containing the probe. It is not the shipped artifact and must not be distributed.
- The exported game does not include `game/tests/`, the web site, backend, or art sources.

## 8. What is not proven

- Launch on a machine without Godot/Visual C++ runtime or with a different GPU driver.
- SmartScreen/antivirus reputation, installer behavior (there is no installer), or auto-update.
- Human input, all puzzle solutions, all endings, gamepad hot-plug and rebinding.
- Long-session stability, alt-tab/fullscreen behavior, or save corruption on a real power loss.

Those are release gates, not build failures. The artifact itself is real, hashable and runnable.
