# NEBULA 0.9.3 build report

**Version:** `0.9.3-rc1`  
**Windows file/product version:** `0.9.3.0`  
**Branch:** `fix/nebula-0.9.3-gameplay-physics-ui`  
**Base:** verified 0.9.2 commit `9a8fd80915217ed0bfbc37bfdbd3932573cda23c`  
**Engine:** Godot 4.7.2.stable.official.ed1daf0bf, GL Compatibility, Windows x64.

This is a local candidate build, not a 1.0 release and not a deployment. Nothing was pushed,
published, merged or uploaded.

## 1. Final artifacts

### NEBULA-windows-0.9.3-rc1.zip

| Field | Value |
|---|---|
| Path | `builds/NEBULA-windows-0.9.3-rc1.zip` |
| Size | **47,791,862 bytes** |
| SHA-256 | **`A13A8F3ECF34B2F6B01AB59DF3FA65700D56B5088ADF81B5E7002DD6DABE9CB2`** |
| Entries | `NEBULA.exe`, `LICENSE.md`, `ASSET_ATTRIBUTION.md`, `README.txt` |
| Extraction test | extracted with `Expand-Archive`; executable hash matches the source EXE |
| Launch test | extracted EXE `--headless --quit-after 5` in an isolated `%APPDATA%`: **exit 0** |

### NEBULA.exe

| Field | Value |
|---|---|
| Path | `builds/windows-0.9.3/NEBULA.exe` |
| Size | **119,091,352 bytes** |
| SHA-256 | **`719F27FF57FC17F67A91D4F31CE6374EA07E356DD73AE567B93D16277AAC37FE`** |
| PE machine | `0x8664` (x86-64) |
| FileVersion | `0.9.3.0` |
| ProductVersion | `0.9.3.0` |
| Test/probe payload | no `test_runner`, `probe093` or `res://tests` strings |

The preset embeds the PCK. `game/export_presets.cfg` excludes `tests/*`, so the regression runner
and temporary probes are not shipped.

### Immutable 0.9.2 artifacts

These were not rebuilt or overwritten. Hashes re-read after the 0.9.3 work:

| Artifact | Size | SHA-256 |
|---|---:|---|
| `builds/windows-0.9.2/NEBULA.exe` | 119,088,776 | `812053f178b817ff4afe5cc3fcd9cf5578de382ff0621d8550fd038f370ba9ec` |
| `builds/NEBULA-windows-0.9.2-rc1.zip` | 47,789,424 | `2a8352e4af1a30b1bf18ec402fe4529481d834664ea9f2315a5a5c4e93e70b72` |

## 2. Build commands

```powershell
$godot = "$env:USERPROFILEDesktopGodotGodot_v4.7.2-stable_win64_console.exe"
& $godot --headless --path game --export-release "Windows Desktop" `
  "D:\NEBULA\builds\windows-0.9.3\NEBULA.exe"

# Stage the four package files, then:
Compress-Archive -Path "D:\NEBULA\builds\package-0.9.3-rc1\*" `
  -DestinationPath "D:\NEBULA\builds\NEBULA-windows-0.9.3-rc1.zip" -CompressionLevel Optimal
```

The export exited 0. The extract and launch test used
`D:\NEBULA-build-test\0.9.3-extracted-final` and an isolated
`%APPDATA%` at `D:\NEBULA-build-test\0.9.3-appdata-final-zip`.

## 3. Verification matrix

| Area | Command / evidence | Result |
|---|---|---|
| Godot headless | `node tools/test-game.mjs` | **208 checks, 0 failures** |
| Godot windowed 1280×720 | `test_scene.tscn` via Godot CLI | **208 checks, 0 failures**, three consecutive runs |
| Godot test log | `reports/godot-tests.log` | full pass output saved |
| Windowed log | `reports/evidence/0.9.3/windowed-tests.log` | `RESULT: PASS` |
| Content graph | inside Godot suite | 3 chapters, 8 puzzles, 12 artifacts, 14 logs, 10 locations, 9 characters |
| Localization | inside Godot suite | 149 keys, RU/EN parity, 97 literal references |
| Backend | `npm test` in `backend/` | **20/20** |
| Web typecheck | `npm run typecheck` | exit 0 |
| Web build | `npm run build` | 37 static pages, exit 0 |
| Web Playwright | `npx playwright test` | **79/79** |
| Website checksum | built `/en/downloads/` | contains final size and SHA-256 |
| EXE version | PE version resource | `0.9.3.0` |
| EXE exclusions | binary string scan | no test/probe strings |
| ZIP extraction | `Expand-Archive` | four files, EXE hash matches |
| ZIP launch | isolated `%APPDATA%` | exit 0 |
| Standalone menu | `PrintWindow` client capture | 1280×720, footer `NEBULA 0.9.3-rc1 · GODOT 4.7.2` |

## 4. Version consistency

| File | Value |
|---|---|
| `game/project.godot` | `0.9.3-rc1` |
| `game/data/game.json` | `0.9.3-rc1` |
| `content/game.json` | `0.9.3-rc1` |
| `web/content/game.json` | `0.9.3-rc1` |
| `web/content/build.json` | `0.9.3-rc1`, ZIP size/hash above |
| `backend/package.json` + lock | `0.9.3-rc1` |
| `web/package.json` + lock | `0.9.3-rc1` |
| `game/export_presets.cfg` | file/product `0.9.3.0` |
| Executable | `0.9.3.0` |

## 5. What the build test does and does not prove

**Does prove:**

- The project exports without an export error.
- The ZIP contains exactly the four intended files and extracts.
- The extracted executable starts in a clean, isolated user-data directory and exits cleanly.
- Test and probe code is absent from the shipped executable.
- The menu/version and checksum on the website match this artifact.

**Does not prove:**

- A human can complete all three chapters in this executable. The suite drives the source project,
  not the packaged PCK.
- Clean-machine launch on a machine without Godot/Node and a GPU driver comparable to the target.
- A physical 1920×1080 test (the development host caps at 1920×1061).
- Pause, Settings, Journal, gamepad traversal, puzzle readability or timing feel with a person.
- 1.0 release readiness. This is a focused stabilization candidate.

## 6. Remaining human QA

1. Launch the extracted ZIP on a clean Windows x64 machine; confirm no missing DLL/PCK, menu, audio.
2. Play all three chapters to an ending, including saving/loading and app restart.
3. Pause/Resume/Settings/Journal with mouse and gamepad; remap controls; check focus.
4. Solve all eight puzzles without test hooks at 1280×720 and 1920×1080; check translated text and
   timing feel.
5. Walk, jump and ride the floor seams throughout; look specifically for any remaining foot clipping.
6. Confirm the 0.9.3 candidate is acceptable as a candidate; do not describe it as 1.0-ready.

## 7. Evidence index

`reports/evidence/0.9.3/` contains:

- `probe093-full.json` — player, 780-frame motion, seams, pause state, eight puzzle rectangles;
- `probe093-1920x1061.json`, `probe093-1600x900.json`, `probe093-1366x768.json`;
- `probe093-physics-idle.png`, pause, settings, journal at four sizes;
- all eight puzzle captures and the four-size power/light captures;
- `menu-standalone.png` — final executable client capture;
- `windowed-tests.log`, `web-tests.log`;
- `README.md` with capture methodology and limitations.

## 8. Repository state

- Branch: `fix/nebula-0.9.3-gameplay-physics-ui`
- Base: `9a8fd80915217ed0bfbc37bfdbd3932573cda23c`
- Final commit: the branch HEAD after this report; see the final response for the exact SHA.
- Build artifacts are untracked/ignored and are not part of the commit.
- No force push, merge, PR, deployment, main change or remote service change was performed.
