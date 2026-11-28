# NEBULA 0.9.3 gameplay fixes

**Candidate:** 0.9.3-rc1  
**Branch:** `fix/nebula-0.9.3-gameplay-physics-ui`  
**Base:** verified 0.9.2 commit `9a8fd80915217ed0bfbc37bfdbd3932573cda23c`  
**Engine:** Godot 4.7.2.stable.official.ed1daf0bf, GL Compatibility, Windows x64

This is a stabilization candidate, not a 1.0 release. No gameplay feature, level, puzzle or ending
was added. The three owner-reported areas were reproduced, traced to code, fixed, and covered by
regression checks. Automated checks do not replace human playtesting.

## 1. Result summary

| Area | Owner symptom | Root cause found | Status |
|---|---|---|---|
| Player/floor | Character falls through or visibly sinks below the floor | The capsule collision was correct; the `Sprite3D` used `pixel_size=0.027` and `y=0.92`, putting the opaque feet ~2.39 m below the capsule foot. This read as sinking/falling. | Fixed and measured; no physical fall-through reproduced |
| Pause | Resume does not respond; Escape/settings leave the wrong screen; title behind pause | Empty overlay host intercepted the pointer; Settings did not consume Escape; chapter-intro tween kept running while paused | Fixed and regression-tested |
| Puzzles | Goal text clipped; rotate-grid not usable by keyboard/gamepad; duplicate labels; timing drifts | Hidden autowrap label reported a 1672 px minimum height; tiles were click-only; label concatenation duplicated single letters; timing used wall clock | Fixed; all eight puzzle hosts fit |

## 2. Player grounding

### Root cause

`game/scripts/player/player.gd` built a 192×256 sprite frame with:

```gdscript
const PIXEL_SIZE := 0.027
_sprite.position = Vector3(0, 0.92, 0.05)
```

At 0.027 world units per pixel, one 256 px frame is **6.912 m** tall behind a **1.8 m** capsule.
The lowest opaque row in the idle frame is row 247, so the old foot was at:

```text
0.92 + (256/2 - 247) * 0.027 = -2.293 m local
player.y (-0.099) + (-2.293)  = -2.392 m world
```

The floor is at world Y=0 and the capsule bottom was at world Y≈0.0008. The renderer, not the
physics body, was below the floor. That explains the “sinking” report and can look like a fall
because the visible body is several metres behind the collider.

### Fix

```gdscript
const PIXEL_SIZE := 0.007
const SPRITE_Y := 0.961
_sprite.position = Vector3(0, SPRITE_Y, 0.05)
```

The frame is now 1.792 m tall. The **lowest** opaque row across all frames is row 251; at `0.961`
that row maps to local Y `0.100` and world Y≈`0.00082`, exactly the capsule bottom, so no animation
frame clips through the floor. The current idle frame (row 247) maps to local Y `0.128` and world
Y≈`0.0288`, about 2.9 cm above the floor (roughly one 720p pixel). The collision capsule, layer/mask,
gravity, jump impulse and movement speed are unchanged.

Measurements and the full audit are in `reports/NEBULA_0.9.3_PHYSICS_AUDIT.md`.

## 3. Pause, Settings and Journal

### 3.1 Resume click was swallowed

**Root cause:** `HUD._overlay_host` was created with `MOUSE_FILTER_STOP`. When empty it still covered
the pause layer, so a real pointer click landed on the host instead of `Продолжить`. The button only
worked when activated with keyboard/gamepad or when a test emitted `pressed`.

**Fix:** the host starts as `MOUSE_FILTER_IGNORE`; any real panel (Settings, Journal) is itself
full-rect and `MOUSE_FILTER_STOP`, so it still blocks input while open.

### 3.2 Escape from Settings closed pause underneath it

**Root cause:** `SettingsPanel._unhandled_input` returned immediately when not rebinding, so it never
consumed `pause`. `HUD._unhandled_input` then ran `close_pause()` while the Settings child remained.
Result: unpaused game with a Settings overlay on top.

**Fix:** Settings consumes the pause action, closes itself and marks input handled when it is not
awaiting a rebind. HUD now has a `_close_top_overlay()` fallback that closes Settings or Journal first
and keeps the tree paused. Journal already consumed Escape; the fallback makes the behavior explicit.

### 3.3 Chapter intro faded in over the pause dimmer

**Root cause:** `show_chapter_card()` started a tween on the always-processing HUD. `open_pause()`
set the card's alpha to 0, but the still-running tween faded it back to 1 over the dimmer during the
0.8 s intro.

**Fix:** the intro tween is stored in `_chapter_tween`; opening pause kills it before hiding the card.
The regression test opens pause during an intro, waits 0.9 s and requires alpha < 0.01.

### 3.4 Focus was lost and styling was inconsistent

- Settings and Journal Close buttons take focus when the panel opens.
- Closing either panel returns focus to the pause button that opened it.
- HUD and main menu now apply `UITheme.make_theme()`; Settings and Journal inherit the same surfaces,
  buttons and typography.

### 3.5 Verified pause state transitions

| Check | Observed |
|---|---|
| Pause opens | tree paused, pause visible |
| Resume by real pointer at 1280×720 | pause hidden, `paused=false` |
| Settings open | tree paused, overlay present |
| Escape in Settings | Settings closed, pause still visible, tree still paused, focus back on Settings |
| Journal open | tree paused, overlay present |
| Escape in Journal | Journal closed, pause still visible, tree still paused |
| Empty overlay host | `MOUSE_FILTER_IGNORE` |
| Chapter intro behind pause | card alpha 0 after 0.9 s |

## 4. Puzzle mechanics and layout

### 4.1 Goal line was clipped

**Root cause:** the hidden hint label used `AUTOWRAP_WORD_SMART` with no width. At width 0 its
minimum height was **1672 px**. The VBox header was compressed to satisfy that minimum; the goal
label received only **15 px** of height and was clipped. The 700 px panel minimum was also below the
content's real minimum.

**Fix:**

- hint label gets `custom_minimum_size = Vector2(900, 0)`;
- goal row gets `Vector2(900, 24)`, 16 px paper text (was 14 px muted);
- panel minimum is `1004×760`, title 32 px, brief 18 px.

All eight hosts now report panel rect `[458,160,1004,760]` at 1280×720 and goal rect
`[500,316,920,24]`. At the host maximum 1920×1061 the panel is `[475,160,1004,760]` and still
fits.

### 4.2 Rotate-grid had no keyboard/gamepad path

**Root cause:** `PipeTile` was a plain `Control` with no focus mode and only handled mouse buttons;
there was no focus graph and no initial focus.

**Fix:** tiles are `FOCUS_ALL`, show a pointing-hand cursor and amber focus border, activate on
click, Enter/Space and gamepad A, and are connected in a 4×3 neighbour graph. `focus_first()` gives
the first tile focus when the host spawns. Tests cover focus, Enter, Right-arrow movement and a
synthetic gamepad A press.

### 4.3 Light-mix duplicated single-letter channel labels

**Root cause:** the header always rendered `label + "  " + key`, so a channel with label `R` and key
`R` displayed `R  R`.

**Fix:** append the key only when it differs from the label (case-insensitive). Localized names still
show their key, e.g. `Красный  R`.

### 4.4 Timing puzzle used wall-clock time

**Root cause:** `_process` computed progress from `Time.get_ticks_msec()`. Pausing, a frame hitch or
a window stall moved the marker even though the game was not simulating.

**Fix:** accumulate `delta` into `_elapsed`, wrap with `fmod`, and reset `_elapsed` on
`reset_puzzle()`. The test advances by fixed deltas, resets, and verifies the phase rewinds.

## 5. Changed files

| File | Change |
|---|---|
| `game/scripts/player/player.gd` | Sprite scale/position grounding |
| `game/scripts/ui/hud.gd` | Overlay mouse filter, pause guards, overlay close fallback, theme, intro tween kill, focus restore |
| `game/scripts/ui/settings_panel.gd` | Escape consumption, initial focus |
| `game/scripts/ui/journal_panel.gd` | Initial focus |
| `game/scripts/ui/main_menu.gd` | Shared theme, 0.9.3 fallback version |
| `game/scripts/puzzles/puzzle_host.gd` | Panel/goal/hint sizing, first focus |
| `game/scripts/puzzles/puzzle_base.gd` | No-op `focus_first()` hook |
| `game/scripts/puzzles/rotate_grid_puzzle.gd` | Focus, keyboard/gamepad activation, focus graph |
| `game/scripts/puzzles/light_mix_puzzle.gd` | Duplicate label fix |
| `game/scripts/puzzles/timing_puzzle.gd` | Delta-based phase |
| `game/tests/test_runner.gd` | 0.9.3 regressions for all-frame grounding, spawn/seams, pause input, overlay focus and puzzle layout |
| Version files | `0.9.3-rc1`; Windows file/product version `0.9.3.0` |
| `web/content/levels/*` | Regenerated with the unique end-trigger IDs already in `content/` |

## 6. Verification executed

| Check | Result |
|---|---|
| Headless Godot suite, `node tools/test-game.mjs` | **208 checks, 0 failures** |
| Windowed Godot suite, 1280×720 | **208 checks, 0 failures**, three consecutive runs; real pointer Resume and synthetic gamepad A included |
| Full probe, 780 physics frames + 12 jumps | 0 samples below Y=-0.5; minimum Y=-0.09990; ends on floor |
| Chapter grounding 1/2/3 | all at Y=-0.09918, `on_floor=true`, idle foot world Y=0.02882; all-frame minimum 0.00082 |
| Content validation | 3 chapters, 8 puzzles, 12 artifacts, 14 logs, 3 levels |
| Locales | 149 keys, 97 literal references, parity OK |
| Backend tests | 20/20 |
| Web typecheck/build | pass, 37 static pages |
| Web Playwright | 79/79 |
| Exported EXE version | `0.9.3.0`; test/probe strings absent |
| Standalone extraction/launch | exit 0; menu shows `NEBULA 0.9.3-rc1 · GODOT 4.7.2` |

## 7. Not verified / remaining human QA

- Human pause, Settings, Journal and gamepad traversal at 1280×720 and above.
- Human solve of all eight puzzles without test hooks; the automated checks instantiate, lay out and
  record each puzzle but do not prove a person finds every solution intuitive.
- A continuous three-chapter playthrough on the exported EXE. The suite transitions chapters in
  source, not from the ZIP.
- Clean-machine launch and a physical 1920×1080 display test (host maximum is 1920×1061).
- The rotate-grid still uses a hardcoded 4×3 layout/target; it matches the current
  `content/puzzles.json`, but editing that config will not change the puzzle.

## 8. Tools and skills used

- **MCP:** none. No Godot, GIMP, Blender or GitHub MCP server was available or called.
- **Skills loaded:** `skills-router`, `universal-project-orchestrator`, `godot-architect`,
  `godot-debugging`, `godot-gameplay`, `godot-ui`, `accessibility`,
  `verification-before-completion`, `docs-technical-writing`.
- **Execution:** PowerShell 7, Godot 4.7.2 CLI, Node 24 test runners, Playwright, Git. The temporary
  probe harness was used for measurements/screenshots and removed before commit.

This candidate must not be described as 1.0-ready or release-qualified until the human checks above
are actually performed and recorded.
