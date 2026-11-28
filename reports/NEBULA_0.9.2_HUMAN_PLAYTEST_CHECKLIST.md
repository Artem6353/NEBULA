# NEBULA 0.9.2 — Human Playtest Checklist

**Build under test:** `NEBULA-windows-0.9.2-rc1.zip`, 47,789,424 bytes, SHA-256
`2a8352e4af1a30b1bf18ec402fe4529481d834664ea9f2315a5a5c4e93e70b72`  
**Executable:** 119,088,776 bytes, SHA-256
`812053f178b817ff4afe5cc3fcd9cf5578de382ff0621d8550fd038f370ba9ec`  
**Date opened:** 2026-11-28  
**Status of every human item below: `NOT RUN`.** No item may be marked `PASS` until a person has
executed it on this exact artifact and attached evidence. Automated tests are not a substitute.

## 0. How to use this document

1. Copy this file to a working checklist (or edit a branch copy). Do not pre-fill results.
2. For each row, replace `Actual` and `Evidence` only after observing the behavior.
3. Allowed statuses: `NOT RUN`, `PASS`, `FAIL`, `BLOCKED`, `N/A` with a reason.
4. On `FAIL`, attach the screenshot/log, reproduction steps, expected/actual, and severity.
5. Keep the original artifact and record its hash before and after the session.
6. Do not test against a rebuilt or modified EXE and report it as this candidate.

## 1. Preflight (human)

| ID | Check | Expected | Actual | Status | Evidence |
|---|---|---|---|---|---|
| P-01 | Confirm ZIP and EXE SHA-256 against the values above | Both match exactly | | NOT RUN | |
| P-02 | Extract to a path outside the repository | Four files only; no `tests/`, `.pck`, source or save files | | NOT RUN | |
| P-03 | Use a fresh Windows user/profile or move `%APPDATA%\Godot\app_userdata\NEBULA- Echoes of the Lost Signal` aside | Game starts with no existing saves/settings | | NOT RUN | |
| P-04 | Back up any existing save folder before testing recovery | Copy exists and is restorable | | NOT RUN | |
| P-05 | Record machine, Windows build, GPU/driver, display resolution and refresh rate | Values recorded | | NOT RUN | |
| P-06 | Set the game to 1280×720 windowed, then 1920×1080; check UI scale | No clipping; text readable; HUD/menus anchored | | NOT RUN | |
| P-07 | Check audio output and volume; set a comfortable level | Menu/game audio audible; no clipping or silence | | NOT RUN | |
| P-08 | Connect a gamepad (XInput preferred) and confirm Windows sees it | Device listed; no third-party remapper required | | NOT RUN | |
| P-09 | Create `reports/evidence/0.9.2/human/` (or an external folder) for screenshots/logs | Folder exists; filenames follow IDs below | | NOT RUN | |

## 2. Evidence capture and reproduction instructions

**Screenshots**

- Play windowed at 1280×720. Capture only the game client (PrintWindow or a window-region snip), not
  the desktop, browser or chat. Full-screen 1920×1080 is acceptable for UI-scale checks if noted.
- Name files `<ID>_<pass|fail>_<short>.png`, for example `C1-02_pass_power-routing.png`.
- For a failure, include one screenshot immediately before the action and one after the failed state.
  Do not stage a screenshot that hides the failure.

**Logs**

- Launch from PowerShell with a log path, for example:
  `Start-Process .\NEBULA.exe -ArgumentList '--log-file','D:\qa\nebula-playtest.log'`.
- If the exported build does not create that file, copy the Godot user log from
  `%APPDATA%\Godot\app_userdata\NEBULA- Echoes of the Lost Signal\logs\` (if present) and note the path.
- For a crash, record the Windows Event Viewer entry, the exact last action, and whether the process
  wrote a `.bak`/save file.

**Reproduction block (required for every FAIL)**

```text
ID: <checklist id>
Build SHA-256: 812053f178b817ff4afe5cc3fcd9cf5578de382ff0621d8550fd038f370ba9ec
OS / GPU / driver:
Steps: 1) ... 2) ... 3) ...
Expected:
Actual:
Frequency: once / every time / after N minutes
Screenshot(s):
Log:
Save/profile used:
```

**Rules**

- Use a copied/isolated save profile for destructive recovery tests; never test corruption on the
  only copy of a real save.
- A row is `PASS` only after the listed action was performed on this exact build and the evidence is
  attached. Automated test output does not count.
- If a step cannot be run, use `BLOCKED` and state why; do not guess `PASS`.

## 3. Launch and new game


| ID | Action | Expected | Actual | Status | Evidence |
|---|---|---|---|---|---|
| N-01 | Launch `NEBULA.exe` from the extracted folder | Window opens at 1280×720; no missing DLL/PCK error | | NOT RUN | |
| N-02 | Observe the main menu | RU copy by default, `Новая игра`, `Загрузить`, `Настройки`, `Авторы`, `Выход`; version `0.9.2-rc1` | | NOT RUN | |
| N-03 | Select `Новая игра` | A short transition into chapter 1; no exception/black screen | | NOT RUN | |
| N-04 | Confirm the opening objective/HUD | Chapter 1 objective visible; Kai controllable; Echo charges visible | | NOT RUN | |
| N-05 | Open pause immediately and return | Pause opens/closes without losing input or duplicating HUD | | NOT RUN | |
| N-06 | Quit from the menu and relaunch | Process exits cleanly; relaunch reaches menu without a crash dialog | | NOT RUN | |

## 4. Kai movement and camera

| ID | Action | Expected | Actual | Status | Evidence |
|---|---|---|---|---|---|
| M-01 | Walk left/right with `A`/`D` and arrow keys | Smooth horizontal movement; facing/flip is correct | | NOT RUN | |
| M-02 | Jump with `Space` while standing and moving | Jump arc is consistent; no stuck-in-floor or double jump | | NOT RUN | |
| M-03 | Walk into walls, door frames and level edges | Collision holds; no clipping through geometry or falling out | | NOT RUN | |
| M-04 | Walk under low ceilings and onto platforms | No unexpected head collision; land on intended surfaces | | NOT RUN | |
| M-05 | Traverse a full room and return | Camera follows without jitter; no visible pop | | NOT RUN | |
| M-06 | Hold a direction against a closed door, then open it | Kai does not tunnel through; movement resumes after opening | | NOT RUN | |
| M-07 | Alt-tab away/back while idle and while moving | Focus returns; no runaway input or frozen character | | NOT RUN | |
| M-08 | Play for at least 10 minutes continuously | No memory/visual degradation, input loss or crash | | NOT RUN | |

## 5. Interactions and world state

| ID | Action | Expected | Actual | Status | Evidence |
|---|---|---|---|---|---|
| I-01 | Walk near a terminal/console | Interaction prompt appears only in range; prompt names the action | | NOT RUN | |
| I-02 | Press `E` | Interaction triggers once; prompt clears; no repeated activation while held | | NOT RUN | |
| I-03 | Interact with a door/airlock | Door opens/closes with correct animation/sound; collision updates | | NOT RUN | |
| I-04 | Interact with a resonance node | Charge refills to 2; node state visibly changes; no infinite refill exploit | | NOT RUN | |
| I-05 | Interact with a pickup/artifact | Item is collected once; HUD/journal reflects it; it does not respawn | | NOT RUN | |
| I-06 | Try to interact with a locked/inactive object | Clear refusal/feedback; no silent no-op or progression break | | NOT RUN | |
| I-07 | Leave and re-enter a room | Previously opened doors/collected items retain state | | NOT RUN | |

## 6. Echo Pulse

| ID | Action | Expected | Actual | Status | Evidence |
|---|---|---|---|---|---|
| E-01 | Press `Q` with 2 charges | Pulse expands from Kai; HUD charges drop to 1 | | NOT RUN | |
| E-02 | Observe the reveal | Hidden traces/artifacts within radius 13 become visible for ~4 seconds | | NOT RUN | |
| E-03 | Press `Q` again immediately | Second charge is spent; no third charge | | NOT RUN | |
| E-04 | Press `Q` with 0 charges | Error cue/HUD flash; no negative charge; no crash | | NOT RUN | |
| E-05 | Refill at a node, then pulse | Charges return to 2; pulse works again | | NOT RUN | |
| E-06 | Pulse near a required hidden object | Object is discoverable/interactable only in the intended window | | NOT RUN | |
| E-07 | Pulse repeatedly during movement/jump | Visual effect follows Kai; no stuck overlay or frame-time collapse | | NOT RUN | |
| E-08 | Check that pulse does **not** open doors | Doors stay closed; only puzzle/story flags open them | | NOT RUN | |

## 7. Chapter 1 — Docking Ring (3 puzzles)

| ID | Action | Expected | Actual | Status | Evidence |
|---|---|---|---|---|---|
| C1-01 | Enter chapter 1 and reach `dock-a` | Correct chapter title/location plate; objective matches the power-ring task | | NOT RUN | |
| C1-02 | Solve **Power routing** (`power-routing`, rotate-grid) | Correct cable path connects source to sink; console marks solved; door/flag opens | | NOT RUN | |
| C1-03 | Solve **Inner airlock code** (`airlock-code`, sequence-entry) | Correct 4-digit code accepted; wrong code rejects without lockout/softlock | | NOT RUN | |
| C1-04 | Solve **Echo calibration** (`echo-calibration`, sliders) | All three bands within tolerance; solved state persists | | NOT RUN | |
| C1-05 | Complete the chapter transition | Trigger fires once; chapter 2 loads; no duplicate trigger/replay | | NOT RUN | |
| C1-06 | Save/reload during chapter 1 | Puzzle/door/artifact state survives; objective does not regress | | NOT RUN | |

## 8. Chapter 2 — Hydroponics (3 puzzles)

| ID | Action | Expected | Actual | Status | Evidence |
|---|---|---|---|---|---|
| C2-01 | Enter chapter 2 and reach `hydro-atrium` | Correct chapter/location; objective mentions light, water and memory fragments | | NOT RUN | |
| C2-02 | Solve **Growth spectrum** (`light-spectrum`, light-mix) | RGB recipe matches the chart; solved feedback; no stuck sliders | | NOT RUN | |
| C2-03 | Solve **Irrigation flow** (`irrigation-flow`, valve-network) | Valves route water to the target; solved state and flow visual update | | NOT RUN | |
| C2-04 | Solve **Memory weave** (`memory-weave`, sequence-match) | Correct sequence accepted; wrong sequence resets cleanly | | NOT RUN | |
| C2-05 | Complete the chapter transition | Chapter 3 loads exactly once; no missing trigger | | NOT RUN | |
| C2-06 | Save/reload during chapter 2 | All three puzzle states and collected memory fragments survive | | NOT RUN | |

## 9. Chapter 3 — Signal Core (2 puzzles) and finale approach

| ID | Action | Expected | Actual | Status | Evidence |
|---|---|---|---|---|---|
| C3-01 | Enter chapter 3 and reach the core area | Correct chapter/location; finale objective visible | | NOT RUN | |
| C3-02 | Solve **Array alignment** (`array-alignment`, rotate-rings) | Rings align to targets; console/door state updates | | NOT RUN | |
| C3-03 | Solve **Resonance sync** (`resonance-sync`, timing) | Three centred hits accepted; failure is recoverable, no softlock | | NOT RUN | |
| C3-04 | Reach the finale trigger | Finale dialogue/choice appears; no earlier-trigger duplication | | NOT RUN | |
| C3-05 | Save/reload immediately before the finale | State is coherent; finale remains reachable | | NOT RUN | |

## 10. Dialogue, story logs, journal and inventory

| ID | Action | Expected | Actual | Status | Evidence |
|---|---|---|---|---|---|
| D-01 | Trigger a dialogue/story log | Speaker/text matches the location; advance/close works; no overlapping lines | | NOT RUN | |
| D-02 | Re-read a collected log from the journal | Same text; read state persists; no duplicate entries | | NOT RUN | |
| D-03 | Check RU/EN text in dialogue and UI | Both languages render; no missing keys, mojibake or overflow | | NOT RUN | |
| J-01 | Open journal with `J` | Journal opens over gameplay; input is captured correctly | | NOT RUN | |
| J-02 | Navigate journal sections and close | Navigation is responsive; `J`/`Esc` closes; gameplay resumes | | NOT RUN | |
| J-03 | Read objectives, logs and puzzle hints | Content is present, scrollable and not cut off | | NOT RUN | |
| V-01 | Open inventory with `I` | Inventory opens; collected artifacts are listed with correct counts | | NOT RUN | |
| V-02 | Inspect an artifact, then close | Detail view is readable; close returns to gameplay; no duplicate pickup | | NOT RUN | |
| V-03 | Collect a new artifact and reopen inventory | New item appears; old items remain; empty state is sensible | | NOT RUN | |

## 11. Save, continue and recovery

| ID | Action | Expected | Actual | Status | Evidence |
|---|---|---|---|---|---|
| S-01 | Save to manual slot 1, quit to menu, load slot 1 | Exact position/chapter/puzzle/artifact/journal state restored | | NOT RUN | |
| S-02 | Save to slot 2 and slot 3 with different progress | Slots do not overwrite each other; timestamps/labels distinguish them | | NOT RUN | |
| S-03 | Let autosave run, then quit and choose Continue | Autosave resumes at the latest checkpoint, not a stale slot | | NOT RUN | |
| S-04 | Delete one manual slot from the menu | Confirmation appears; only that slot is removed; others remain | | NOT RUN | |
| S-05 | Corrupt the primary save while a `.bak` exists (isolated profile) | Game recovers from `.bak` and warns; no crash | | NOT RUN | |
| S-06 | Corrupt both primary and backup | Game fails closed with a clear message; does not load arbitrary data | | NOT RUN | |
| S-07 | Remove the save folder entirely, then launch | Fresh profile/menu; no crash; new game works | | NOT RUN | |
| S-08 | Load a preserved 0.9.1 save | Chapter/objective/artifacts load; save is upgraded or safely handled | | NOT RUN | |
| S-09 | Save, kill the process, relaunch, Continue | Last committed save is intact; no half-written primary | | NOT RUN | |

## 12. Pause, settings and input

| ID | Action | Expected | Actual | Status | Evidence |
|---|---|---|---|---|---|
| Q-01 | Press `Esc` during play | Pause menu opens; gameplay is frozen; no input leaks through | | NOT RUN | |
| Q-02 | Resume from pause | Returns to the same position/state; no duplicate HUD or stuck audio | | NOT RUN | |
| Q-03 | Change master/music/SFX volumes | Values apply immediately and survive a restart | | NOT RUN | |
| Q-04 | Change language RU↔EN | All visible UI/dialogue updates; no missing glyphs or layout break | | NOT RUN | |
| Q-05 | Rebind a keyboard action in Settings → Controls | New key works; old key stops; setting persists after restart | | NOT RUN | |
| Q-06 | Rebind a gamepad action | New button works; keyboard binding is not erased; persists | | NOT RUN | |
| Q-07 | Open pause during dialogue/pulse/journal | No overlapping modal state or softlock; close order is sane | | NOT RUN | |
| Q-08 | Quit from pause and relaunch | Settings saved; no crash on shutdown | | NOT RUN | |

## 13. Keyboard coverage

| ID | Action | Expected | Actual | Status | Evidence |
|---|---|---|---|---|---|
| K-01 | Complete a traversal and two puzzles using keyboard only | All actions reachable without mouse | | NOT RUN | |
| K-02 | Use arrows, `A/D`, `Space`, `E`, `Q`, `I`, `J`, `Esc` | Every default binding works as documented | | NOT RUN | |
| K-03 | Hold keys and press combinations during movement | No stuck keys or contradictory actions | | NOT RUN | |
| K-04 | Change keyboard layout/focus, then return | Input still maps to physical keys; no dead keyboard | | NOT RUN | |

## 14. Gamepad coverage

| ID | Action | Expected | Actual | Status | Evidence |
|---|---|---|---|---|---|
| G-01 | Navigate the main menu with D-pad/stick and confirm | Focus is visible; no mouse needed; no double-activation | | NOT RUN | |
| G-02 | Move/jump with left stick/D-pad and south button | Movement/jump match keyboard behavior | | NOT RUN | |
| G-03 | Interact, pulse, inventory, journal and pause with documented buttons | All actions work; button glyphs/prompts are correct | | NOT RUN | |
| G-04 | Rebind one gamepad button, then use it in play | New binding works and survives restart | | NOT RUN | |
| G-05 | Unplug the controller during play, then reconnect | No crash; keyboard remains usable; reconnect restores input | | NOT RUN | |
| G-06 | Play for 10 minutes with the controller | No drift-induced movement, stuck vibration or dropped input | | NOT RUN | |

## 15. Finale and all three endings

| ID | Action | Expected | Actual | Status | Evidence |
|---|---|---|---|---|---|
| F-01 | Complete the finale sequence | Finale triggers once; dialogue/choice is understandable; no missing trigger | | NOT RUN | |
| F-02 | Choose **Transmit** (`transmit`) | Distinct ending text/visual/audio; ending autosave written; returns to a stable state | | NOT RUN | |
| F-03 | Choose **Silence** (`silence`) | Distinct ending; no reused/empty text; autosave written | | NOT RUN | |
| F-04 | Choose **Stay** (`stay`) | Distinct ending; no reused/empty text; autosave written | | NOT RUN | |
| F-05 | Reload after each ending and check the journal/ending record | Correct ending recorded; no duplicate or wrong ending | | NOT RUN | |
| F-06 | Try to skip/cancel the finale choice | No softlock; a deliberate choice is required or cancel is handled | | NOT RUN | |

## 16. Clean-machine and release checks

| ID | Check | Expected | Actual | Status | Evidence |
|---|---|---|---|---|---|
| R-01 | Run the ZIP on a second Windows machine with no Godot/repo | Launch, new game and save work | | NOT RUN | |
| R-02 | Run from a path with spaces/non-ASCII characters | No path-related failure | | NOT RUN | |
| R-03 | Test offline/without network | No network dependency, telemetry prompt or blocked launch | | NOT RUN | |
| R-04 | Check Windows Defender/SmartScreen behavior | Known warning documented; no false malware claim | | NOT RUN | |
| R-05 | Repeat the full critical path after a reboot | Saves/settings persist; no first-run-only bug | | NOT RUN | |

## 17. Result summary (fill only after execution)

| Metric | Value |
|---|---|
| Tester / date | |
| Machine / OS / GPU / driver | |
| Build hash verified | |
| Total executed | |
| Pass / Fail / Blocked | |
| Highest-severity failure | |
| Save files preserved? | |
| Recommendation | |

**Sign-off:** a release owner must review every `FAIL`, reproduce it on the same hash and decide
whether it blocks 0.9.2. This document does not certify 1.0.
