# NEBULA 0.9.3 puzzle QA

**Candidate:** 0.9.3-rc1  
**Scope:** the eight puzzle mechanics and the shared puzzle frame, not a new puzzle design pass.  
**Branch:** `fix/nebula-0.9.3-gameplay-physics-ui`.

Automated checks instantiate and solve every mechanic, verify layout and input routing, and capture
the host at four window sizes. They do **not** prove that a human finds every clue readable or every
mechanic intuitive; that remains human QA.

## 1. Defects reproduced and fixed

| # | Defect | Root cause | Fix |
|---|---|---|---|
| P1 | Goal line clipped in every puzzle | Hidden autowrap hint label had no width; at width 0 its minimum height was 1672 px, compressing the header until the goal had only 15 px | Hint minimum width 900 px; goal minimum 900×24, 16 px paper text; panel minimum 1004×760 |
| P2 | Rotate-grid was mouse-only | `PipeTile` had no focus mode and only handled mouse buttons; no focus neighbours or initial focus | Tiles are focusable, have amber focus borders and pointer cursor, activate on click/Enter/Space/gamepad A, and are wired in a 4×3 focus graph with `focus_first()` |
| P3 | Light-mix showed duplicated single-letter labels, e.g. `R  R` | Header always appended the key even when it equaled the label | Append the key only when it differs from the label, case-insensitive |
| P4 | Timing marker moved while paused / after a hitch | Phase came from `Time.get_ticks_msec()` wall clock | Accumulate frame `delta`, wrap with `fmod`, reset `_elapsed` on reset |

No additional defect was reproduced in sequence-entry, sliders, valve-network, sequence-match or
rotate-rings beyond the shared goal clipping. Their existing solvability tests still pass.

## 2. Shared frame layout

The panel is a full-screen dim plus a centered `PanelContainer`:

```text
panel minimum: 1004 × 760 logical
title: 32 px cyan
brief: 18 px paper, wrap, 900 px minimum width
goal: 16 px paper, wrap, 900 × 24 minimum
content: 920 × 420 expand
hint: hidden, autowrap, 900 px minimum width
footer: Hint / Reset / spacer / Close
```

At 1280×720 physical (1920×1080 logical) every host measured:

| Rect | Value (logical) |
|---|---|
| Panel | `[458, 160, 1004, 760]` |
| Goal | `[500, 316, 920, 24]` |
| Goal combined minimum | `[900, 24]` |

At 1366×768 and 1600×900 the logical layout is unchanged. At the host maximum 1920×1061 the panel
measured `[475, 160, 1004, 760]` and still fit; the project's logical viewport remains 1920×1080.
The panel's bottom is 920 logical, leaving 160 logical px above and 160 below in a 1080-high design.

### Why the old goal was clipped

```text
Hidden hint at width 0, autowrap: minimum height 1672 px
VBox header therefore demanded 1672 px of vertical space
Goal label was compressed to 15 px
Panel minimum was 700 px, below the content's real minimum
```

Giving the hidden hint a 900 px width makes its minimum height one line, so the header and goal get
their natural height even while the hint is invisible.

## 3. All eight mechanics

| Puzzle id | Chapter | Mechanic | Host opens | Mechanic instantiated | Recorded solved |
|---|---|---|---|---:|---:|
| power-routing | 1 | rotate-grid | yes | yes | yes |
| airlock-code | 1 | sequence-entry | yes | yes | yes |
| echo-calibration | 1 | sliders | yes | yes | yes |
| light-spectrum | 2 | light-mix | yes | yes | yes |
| irrigation-flow | 2 | valve-network | yes | yes | yes |
| memory-weave | 2 | sequence-match | yes | yes | yes |
| array-alignment | 3 | rotate-rings | yes | yes | yes |
| resonance-sync | 3 | timing | yes | yes | yes |

Each host check requires the host to fill the viewport, the mechanic to be an instance of the
expected class, and `GameState.is_solved(id)` after the test solution. The data comes from
`game/data/puzzles.json`; the canonical `content/puzzles.json` is in sync.

## 4. Rotate-grid input and focus

The 4×3 grid is wired left/right/up/down with wrap-free neighbours. The first tile takes focus on
open. Tests cover:

| Check | Result |
|---|---|
| First tile takes keyboard focus | pass |
| Enter rotates the focused tile exactly once | pass |
| Right arrow moves focus to the next tile | pass |
| Gamepad A rotates the focused tile exactly once | pass |
| Click path remains available | existing pointer activation preserved |

The focus border is amber and only drawn while focused; the tile also sets a pointing-hand cursor.
Activation accepts mouse left, Enter, Space, `ui_accept` and explicit `JOY_BUTTON_A`; the explicit
gamepad button avoids depending on a user's remap of `ui_accept` for this puzzle.

**Residual risk:** `puzzle_base.focus_first()` is a no-op and only rotate-grid overrides it. The
other seven puzzles remain usable by mouse and their existing keyboard handling, but this candidate
does not claim a complete gamepad focus path for every puzzle. That needs human controller QA.

## 5. Light-mix labels

The header now compares normalized label/key text:

```text
label "R", key "R"        -> "R"
label "Красный", key "R"  -> "Красный  R"
```

The regression checks that channel headers do not contain a duplicated single-letter token while
localized names still show their key.

## 6. Timing

```gdscript
_elapsed = fmod(_elapsed + delta, cycle)
```

- The marker advances by simulation delta, not wall time.
- Pausing freezes it with the rest of the tree.
- `reset_puzzle()` sets `_elapsed = 0`, so the next cycle starts at the beginning.
- The test advances fixed deltas, checks the phase, resets, and checks the rewind; a separate test
  accepts three centred hits.

## 7. Verification record

| Check | Result |
|---|---|
| Headless suite | **208 checks, 0 failures** |
| Windowed suite 1280×720 | **208 checks, 0 failures**; three consecutive runs |
| Goal height | 24 px; combined minimum 900×24 |
| Panel fit at 1280, 1366, 1600, 1920×1061 | all pass |
| All eight hosts | open, fill viewport, instantiate expected mechanic, record solved |
| Rotate-grid keyboard/gamepad | pass |
| Light-mix duplicate labels | pass |
| Timing delta/reset | pass |

## 8. Human QA still required

- Solve each puzzle normally, without test hooks, at 1280×720 and one larger size.
- Check clue readability, contrast and translated text in all eight briefs/hints.
- Traverse every puzzle with a real gamepad; only rotate-grid has an explicit initial focus.
- Confirm timing feels fair at 30, 60 and 144 Hz and after alt-tab/pause.
- Confirm rotate-grid source/sink semantics against design; the implementation still uses a
  hardcoded 4×3 layout/target that currently matches `content/puzzles.json`.

Automated solvability is not a substitute for those checks.
