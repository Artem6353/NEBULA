# NEBULA — Game Design Document

## 1. High concept

A rescue engineer is stranded on a station that has been transmitting a signal for seventeen years.
He restores its systems, listens to a crew that no longer exists, and decides what the signal should
become. Hybrid 2.5D: real 3D architecture, 2D character animation, 2D interface.

## 2. Pillars

1. **The station is a mechanism, not a ruin.** Every area is on standby, not destroyed: lights work,
   water flows, plants grow. Horror comes from continued operation, not from decay.
2. **Memory is material.** Logs, terminals and echo fragments are physical traces that can be
   scanned, routed and replayed. The player handles memory the way an engineer handles current.
3. **No combat, no filler.** Tension comes from systems, distance and decisions. Every puzzle changes
   station state and is referenced afterwards.
4. **The ending is a question.** Three endings, none graded. The game asks what to do with a message
   whose authors are gone.

## 3. Player fantasy

"I am the only person who can hear this, and I know how to fix what is carrying the voice."

## 4. Core loop

Explore a compartment → read the state (light, water, power, sound) → scan with Echo Pulse →
solve a systems puzzle → restore a subsystem → receive a story fragment → unlock the next door.

## 5. Structure

| Chapter | Zone | Systems restored | Puzzles | Beat |
|---|---|---|---|---|
| I | Docking Ring | ring power, inner airlock, resonance | power routing, airlock code, echo calibration | learning the station, first memory |
| II | Hydroponics | life support, growth spectrum, water network | light spectrum, valve network, memory weave | the crew as people, the cost of Mnemosyne |
| III | Signal Core | array, resonance core, final choice | array alignment, resonance sync | the truth, the decision |

Target duration 60–120 minutes; each chapter 20–35 minutes.

## 6. Mechanics

### Movement
Left/right, jump, interaction, Echo Pulse, inventory, journal, pause. Keyboard and gamepad bindings,
remappable. Side view, fixed camera with soft follow and room framing.

### Echo Pulse
Charge-based scan (2 charges; full recharge at resonance nodes). Reveals hidden artifacts, energy
lines and memory echoes. It does **not** open doors in this release; doors are opened by puzzle
solves or story flags. There is no upgrade system: two charges and a fixed 13-unit radius.

### Puzzles
Eight instances across eight mechanics families, all sharing a contract: readable state, explicit goal,
non-punishing failure, short success acknowledgement, control returned to the player.

| # | Puzzle | Mechanic | Input |
|---|---|---|---|
| 1 | Power routing | rotate grid buses | click/turn |
| 2 | Airlock code | sequence entry | digits from logs |
| 3 | Echo calibration | three-band sliders | match target |
| 4 | Growth spectrum | RGB mix | match spectrum |
| 5 | Valve network | toggle network | reach all rows |
| 6 | Memory weave | sequence memory | repeat pattern |
| 7 | Array alignment | rotate rings | align markers |
| 8 | Resonance sync | timed press | hit three pulses |

### Progression
Chapter unlocks, artifacts (12), story logs (14), journal chronology. No ability upgrades or skill
tree are implemented in this release.

### Saves
Three slots + autosave, checkpoint-based; stores chapter, position, puzzle states, inventory,
journal flags, settings. JSON in `user://saves`, atomic write, version field, corruption fallback.

## 7. Presentation

- 3D: modular Blender kit (wall, floor, beam, door, terminal, pylon, crate, hydro row), PBR-ish
  materials, baked-feel lighting, fog, emissive strips.
- 2D: original character sprite (idle, walk, jump, scan, interact), 2D HUD, icons, panels.
- Audio: original procedural ambient bed and UI/puzzle cues generated for the project.

## 8. Accessibility

Text size (S/M/L), subtitles, reduced motion/effects toggle, channel volumes, remappable keys,
contrast-checked palette, keyboard-only menu navigation, readable font at 16 px minimum.

## 9. Content boundaries

All names, text, art and audio are original. No franchise references. No fake statistics anywhere
in the game or the site.