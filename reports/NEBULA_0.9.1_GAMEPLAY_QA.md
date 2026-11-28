# NEBULA 0.9.1 — Gameplay QA

- **Build under test:** source tree on `quality/nebula-0.9.1-independent-audit` (base `4b15e44`)
- **Engine:** Godot 4.7.2 stable, headless where stated
- **Scope:** new game, three chapters, eight mechanics, transitions, finale/endings, Echo Pulse, saves, journal, controls, menu
- **Result:** automated flow **PASS**; human/exported-build playthrough **not performed**

## Content graph

| Chapter | Setting | Puzzles | Exit / ending |
| --- | --- | --- | --- |
| `chapter-1` | Docking Ring | 3 | Transition to chapter 2 |
| `chapter-2` | Hydroponics | 3 | Transition to chapter 3 |
| `chapter-3` | Signal Core | 2 | Finale with 3 ending choices |

Total: 3 chapters, 8 puzzle instances, 8 distinct mechanics, 3 endings (`transmit`, `silence`, `stay`).

## End-to-end flow verified

The headless smoke test starts a new game, moves the player with real input actions, interacts with a terminal and an artifact, fires and recharges Echo Pulse, opens and rebuilds the journal, solves every chapter's puzzles, checks doors follow puzzle state, triggers chapter 1→2 and 2→3, opens the finale, confirms three clickable choices, selects the first ending, checks its flag and autosave, then selects the other two endings.

| Step | Check | Result |
| --- | --- | --- |
| New game | player, world, HUD spawn; chapter state set | PASS |
| Movement | `move_right` moves the player > 0.25 units | PASS |
| Terminal | dialogue opens; log recorded | PASS |
| Artifact | Echo reveal is 4.00 s; artifact collected | PASS |
| Echo Pulse | consumes one charge; node recharge restores maximum | PASS |
| Journal | two tabs; artifact list exists; rebuild is idempotent | PASS |
| Chapter 1 | 3 puzzles solved; door state follows puzzle; transition to 2 | PASS |
| Chapter 2 | 3 puzzles solved; transition to 3 | PASS |
| Chapter 3 | 2 puzzles solved; finale reachable | PASS |
| Finale | 3 choices rendered as clickable buttons | PASS |
| Endings | all 3 selectable; flag written; autosave exists | PASS |

## Mechanics exercised

| Mechanic | Instance(s) | Automated check |
| --- | --- | --- |
| `rotate-grid` | Chapter 1 | target layout connects power to the bus; solved state reported |
| `sequence-entry` | Chapter 1 | correct code accepted |
| `sliders` | Chapter 1 | bands align and solve |
| `light-mix` | Chapter 2 | target spectrum solves |
| `valve-network` | Chapter 2 | solvable configuration exists |
| `sequence-match` | Chapter 2 | correct sequence accepted |
| `rotate-rings` | Chapter 3 | rings align to targets |
| `timing` | Chapter 3 | three centred hits accepted |

These checks exercise puzzle logic and every host instantiation. They do not replace manual mouse/touch/gamepad interaction with each puzzle's visual affordances.

## Saves and recovery

| Scenario | Expected | Result |
| --- | --- | --- |
| Manual save to slot 2 | file written, loads all progress | PASS |
| Extra save fields | cannot override core progress | PASS |
| Second save | previous good save is backed up | PASS |
| Corrupt primary | recovers from backup; primary repaired | PASS |
| Missing primary | recovers from backup | PASS |
| Both files corrupt | load fails closed; live state unchanged | PASS |
| Corrupt slot advertised? | no | PASS |
| Delete slot | removes primary, backup, temp | PASS |
| Invalid slot | rejected | PASS |
| Unwritable root | save fails without crashing | PASS |
| Version 2 save | loads; missing fields default safely; old file cleaned | PASS |
| Malformed field | rejected and cleaned up | PASS |

Autosave is present at chapter entry, puzzle completion, artifact pickup, and ending selection; the ending path explicitly checks `SaveManager.has_save(AUTOSAVE)`.

## UI, input and accessibility observation

- Menu, pause, dialogue, journal, settings, and puzzle overlays now use full-rect anchors with offsets, not anchors-only presets on zero-sized nodes.
- Pause/ending/dialogue focus handling was improved; the suite verifies binding persistence, not screen-reader output.
- Keyboard and gamepad bindings survive a settings save and reapply after restart in the test harness.
- The menu now localizes station/credits/slots and requires a second click before deleting a save.
- Localization parity is 149 keys per locale; all puzzle UI strings resolve.
- The game is Windows-only; no mobile game build exists. Mobile/touch QA applies to the website, not the game.

## Defects found in this pass and fixed

1. **Chapter 2 could not advance to chapter 3** because both chapters used the final trigger id `chapter-end`. Fixed with `chapter-1-end` and `chapter-2-end`; uniqueness is now tested.
2. **Puzzle overlay opened at zero size/top-left** because `set_anchors_preset(FULL_RECT)` was called before the host had a size. Fixed with `set_anchors_and_offsets_preset`; host size ≥ 640×360 is now asserted.
3. **Startup settings error** when `settings.cfg` had no `[bindings]` section. Fixed with `has_section` guards.
4. **Keyboard/gamepad bindings were lost** when any setting changed, and gamepad binds were never saved. Fixed by merging settings and persisting `[joy_bindings]`; five regression checks pass.
5. **Journal null/queued-child bug** could break journal rendering. Fixed; open/rebuild checks pass.
6. **Echo Pulse reveal was 16/14 s** while docs promised 4 s. Fixed to one 4.0 s constant.

## Residual QA gaps

- No human playthrough of the exported Windows binary; all flow evidence is headless source execution.
- No actual gamepad hardware test; binding persistence is simulated through `InputMap`.
- Puzzle visual affordances, font readability, colour-blind readability, and audio mix were not subjectively playtested.
- Old saves with the legacy `trigger_chapter-end` flag are compatible but can re-fire chapter 1's final trigger when replaying; this is non-destructive and does not block chapter 2→3.

## QA verdict

**PASS for automated source-level gameplay and save reliability. NOT a release sign-off.** A human complete run and an exported-build run remain mandatory before 1.0.
