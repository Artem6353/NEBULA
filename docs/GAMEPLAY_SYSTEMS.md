# NEBULA — Gameplay Systems

Spoiler warning: section 6 contains complete puzzle solutions.

## 1. Core loop

```text
enter a compartment
  → read the room (lights, water, power, sound)
  → scan with Echo Pulse
  → solve one systems puzzle
  → restore a subsystem
  → receive a crew trace (artifact / log / dialogue)
  → unlock the next compartment
```

The game has no combat, inventory weight, currency or fail state. Failure is informational: a
puzzle reports what is wrong and lets the player retry immediately.

## 2. Structure and pacing

| Chapter | Zone | Beats | Rooms | Puzzles | Target time |
|---|---|---|---|---|---|
| I | Docking Ring | 4 | 3 | 3 | 20–30 min |
| II | Hydroponics | 4 | 3 | 3 | 20–30 min |
| III | Signal Core | 4 | 3 | 2 | 20–30 min |

Total target: 60–120 minutes. The number is a design target, not an externally measured average;
the build was played internally, not timed in a controlled study.

Chapter transitions are checkpoint-based. Solving the final beat's puzzle opens the route to the
next chapter; the transition is a scripted fade, not a loading screen with a progress bar.

## 3. Controls (defaults)

| Action | Keyboard | Gamepad |
|---|---|---|
| Move | A / D or ← / → | Left stick, D-pad |
| Jump | Space | A / south button |
| Interact | E | X / west button |
| Echo Pulse | Q | Y / north button |
| Inventory | I | Back / select |
| Journal | J | LB / shoulder |
| Pause / back | Esc | Start / menu |

All eight actions can be rebound in Settings → Controls. Keyboard and gamepad events are stored
separately, so rebinding a key does not remove the controller binding. Bindings persist in
`user://settings.cfg` and are applied at boot.

## 4. Echo Pulse

- Kai carries **2 charges**; a pulse spends one.
- The pulse expands from the player, revealing hidden artifacts and memory traces for a short window.
  It does not open doors; doors are opened by puzzle solves or story flags.
- Charges refill at resonance nodes (interactable pylons); there is no passive regeneration.
- Empty pulse gives an error cue and a HUD flash; it never blocks progress permanently because
  nodes are placed before every required scan.
- The reveal radius is fixed at 13 world units in this release. A third charge / wider radius was
  designed but not shipped; there is no upgrade UI or upgrade system.

## 5. Progression systems

### Artifacts
12 collectible traces: crew tags, tapes, a fork, a seed packet, a child's drawing, a maintenance
key, and similar. Each has an icon, a short description and a journal entry. Collection is
optional for completion but fills the archive and changes several dialogue lines.

### Journal
The journal has three views: chronology (story logs in order), artifacts (grid of found items),
and crew (9 character dossiers, locked until met). New entries are marked; reading a log sets a
flag so it is not re-counted.

### Dialogue
Dialogue is a bottom panel with speaker name, portrait, typewriter text and 1–3 choices where
relevant. Space/E advances; Esc closes. Choices set flags and can change later lines, but do not
gate the ending. Subtitles are always on for spoken cues; the setting controls ambient captioning.

### Chapter state
Each chapter JSON declares rooms, props, interactables, doors, puzzle placements and checkpoints.
`LevelBuilder` instantiates the room; `main.gd` wires interaction. A door opens only when its
linked puzzle id is in `GameState.solved_puzzles` (or its flag is set).

## 6. Puzzle solutions

All solutions are derivable from in-game text. The table is for QA and docs, not shown in-game.

| # | Puzzle | Solution | Tolerance / notes |
|---|---|---|---|
| 1 | Power routing | From source (bottom-left): **N, N, E, E, S, S, E** to the airlock bus | each tile starts one quarter-turn off target; one click per tile |
| 2 | Airlock code | **2941** (shift 1 = 2, shift 2 = 9, shift 3 = 4, shift 4 = 1) | exact |
| 3 | Echo calibration | Low **72**, mid **38**, high **91** | ±3 per band |
| 4 | Growth spectrum | R **210**, G **236**, B **120** | ±12 per channel |
| 5 | Valve network | Press the main diagonal: **top-left, centre, bottom-right** | each press toggles itself + four orthogonal neighbours |
| 6 | Memory weave | **Wave → Fork → Ring → Seed → Wave** (indices 0,3,1,2,0) | 620 ms reveal, 260 ms gap |
| 7 | Array alignment | From starts: inner **4 right**, middle **4 right**, outer **3 right** (targets 2, 5, 6 of 8) | exact positions |
| 8 | Resonance sync | Press **3 times** as the marker crosses the centre window | period 1.7 s, window 0.26 s |

### Puzzle 1 — Power routing
A 4×3 cable grid. Source is the reserve loop at bottom-left; sink is the airlock bus at bottom-right.
Rotate sections by clicking; the status line reads "Power offline" until a continuous path exists.
The hint describes the intended route, not the number of clicks (there are multiple valid paths).

### Puzzle 2 — Airlock code
Four digits are split across crew records. The in-game hint states the shift order explicitly. A
wrong code clears the entry and plays an error cue; there is no lockout.

### Puzzle 3 — Echo calibration
Three sliders (low/mid/high). The target is a recorded echo; the hint gives the three frequencies.
The status line counts bands within tolerance. Success is automatic when all three are in range.

### Puzzle 4 — Growth spectrum
RGB sliders 0–255. The target swatch is shown next to the current mix. All three channels must be
within ±12; the preview updates live. Success is automatic.

### Puzzle 5 — Valve network
A 3×3 lights-out grid. Each press toggles the pressed cell and its four orthogonal neighbours.
Goal: all nine cells OPEN. The initial pattern requires exactly the main diagonal; the hint says so.
Reset restores the initial pattern.

### Puzzle 6 — Memory weave
Five symbols are shown in sequence, then hidden. Repeat the sequence by clicking symbols. A wrong
entry resets the input and replays the sequence; there is no life counter.

### Puzzle 7 — Array alignment
Three concentric rings, eight positions each. Left/right buttons rotate one step. Align every
marker with the top axis. The hint gives click counts from the initial marks; the status line counts
aligned rings.

### Puzzle 8 — Resonance sync
A marker sweeps left-to-right with a centre window. Press SYNC inside the window; three hits solve.
A miss plays "Phase drift" and does not reset hit count. The window is generous enough for a
keyboard or gamepad press but not for mashing.

## 7. Endings

At the core, ARIA presents the signal's history and three choices:

| Ending | Choice | Outcome (no ranking) |
|---|---|---|
| `transmit` | Send the signal onward | The archive leaves the station; the crew's memory becomes a message without a sender |
| `silence` | Stop the transmission | The station goes quiet; Kai leaves with what he can carry |
| `stay` | Remain and maintain the archive | Kai becomes the next keeper; the signal continues in a different voice |

The choice is recorded in the save and the autosave, and the ending text is shown on a dedicated
panel. No ending is marked canonical; the site describes all three without a "true ending" label.

## 8. Saves

- Three manual slots plus `autosave`.
- JSON at `user://saves/slot_N.json` / `autosave.json`, written to `.tmp` and renamed.
- Save metadata shown in the load menu: chapter, timestamp, play time, artifact/puzzle counts,
  ending.
- Loading a corrupt or future-version save fails cleanly; the file is preserved for diagnosis.
- Settings and key bindings are stored separately in `user://settings.cfg`.
- Cloud saves exist only as an optional backend schema; the game does not sync to a server.

## 9. Settings and accessibility

| Setting | Values | Effect |
|---|---|---|
| Language | RU / EN | reloads UI strings and content text |
| Text scale | 1.0 / 1.15 / 1.3 | scales UI theme font sizes |
| Subtitles | on/off | dialogue and cue captions |
| Reduced motion | on/off | disables camera shake, pulse bloom and long transitions |
| Fullscreen | on/off | window mode |
| Master / Music / SFX / Ambience / UI | 0–1 | five audio buses |

Accessibility measures: keyboard-only menus, explicit focus, 16 px minimum body text, high-contrast
cyan/amber on dark panels, no color-only puzzle state (labels + counts accompany color), no timed
dialogue choices, and a pause that freezes gameplay.

## 10. Difficulty and failure

- No death, no damage, no timer except the optional timing puzzle.
- Hints are always available from the puzzle footer; using a hint has no cost.
- Every puzzle can be reset without leaving the console.
- The timing puzzle tolerates misses; the sequence puzzle replays the pattern.
- The game does not scale puzzle difficulty; the only accessibility adjustment is text/motion/audio.

## 11. Known gameplay limitations

- Puzzle difficulty was tuned by internal play only; no external balance data exists.
- The station is linear; there is no hub, side route or alternate puzzle solution tracking.
- Inventory is a collection viewer, not a usable-item system.
- Dialogue choices set flags but do not branch the ending.
- The controller was tested with a standard XInput layout, not with every vendor's mapping.
- No achievements, cloud sync, photo mode or new-game-plus.