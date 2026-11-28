# NEBULA 0.9.3 physics audit

**Focus:** character–floor collision and visual grounding.  
**Build:** 0.9.3-rc1, Godot 4.7.2, GL Compatibility, Windows x64.  
**Branch:** `fix/nebula-0.9.3-gameplay-physics-ui`  
**Base:** `9a8fd80915217ed0bfbc37bfdbd3932573cda23c`.

## 1. Bottom line

The collision capsule was already resting on the floor; **the sprite was not**. The old sprite scale
put the visible feet about **2.39 m below the capsule**, which is what a player sees as sinking or
falling through the deck. No physical fall-through was reproduced in 780 frames of motion, 12 jumps
or three floor-seam drops. The renderer/collider mismatch is fixed; physical tunnelling is not
claimed to be reproduced or disproved for every possible frame rate or future level.

## 2. Collision setup (unchanged)

| Property | Value |
|---|---|
| Body | `CharacterBody3D` |
| Collision shape | `CapsuleShape3D`, radius `0.34`, height `1.6` |
| Shape position | local Y `0.9` |
| Capsule bottom | local Y `0.1` (world Y≈`0.00082` at rest) |
| Collision layer / mask | layer 2 / mask 1 |
| Floor bodies | `StaticBody3D`, layer 1, top world Y `0` |
| Gravity | `26.0` |
| Jump velocity | `9.4` |
| Speed | `6.4` |
| Floor snap | `0.35` |

None of these values changed in 0.9.3. The fix is deliberately limited to the sprite transform so
that movement, jump height and collision response remain the 0.9.2 behavior.

## 3. Root cause of the visual offset

Old code:

```gdscript
const PIXEL_SIZE := 0.027
_sprite.position = Vector3(0, 0.92, 0.05)
```

Frame geometry is 192×256 px. With `pixel_size=0.027` one frame is:

```text
256 * 0.027 = 6.912 m tall
```

The lowest opaque row of the idle frame is row 247. The sprite's local foot was therefore:

```text
0.92 + (256/2 - 247) * 0.027
= 0.92 - 3.213
= -2.293 m
```

At the player's resting Y of `-0.09918`, the visible foot was at:

```text
-0.09918 + (-2.293) = -2.392 m
```

The capsule bottom was at `0.000824`. The visible foot was **2.393 m lower than the capsule**, below
a floor whose top is Y=0. The character is rendered mostly under the floor, while the invisible
capsule still collides normally. This matches “visually sinks below the floor” far better than a
physics tunneling report, and no collision failure was found.

## 4. Fix

```gdscript
const PIXEL_SIZE := 0.007
const SPRITE_Y := 0.961
_sprite.position = Vector3(0, SPRITE_Y, 0.05)
```

- Frame height is now `256 * 0.007 = 1.792 m`, close to the 1.8 m capsule.
- The **lowest** opaque foot row across the animation set is row 251. Placing `SPRITE_Y=0.961`
  puts that row at local Y `0.100`, exactly the capsule bottom, so no animation frame penetrates the
  floor.
- The current idle frame (row 247) sits at world Y `0.02882`, which is about **2.9 cm above the
  floor** and **2.8 cm above the capsule bottom**. At 1280×720 the character is roughly 67 px tall,
  so this is about one pixel and is not visible as a hover. The previous `0.947` value aligned the
  idle row and let the walk/idle toe row 251 clip ~1.3 cm below the floor; the extra 1.4 cm removes
  that clipping at the cost of one pixel of idle clearance.

Foot-row measurements (alpha > 0.05, every frame checked):

| Animation | Frames | Lowest rows | Lowest foot world Y at rest |
|---|---:|---|---:|
| idle | 4 | 247, 251, 251, 247 | 0.00082 |
| walk | 6 | 247, 251, 247, 247, 251, 247 | 0.00082 |
| jump | 2 | 231, 231 | 0.14082 |
| scan | 4 | 247, 251, 251, 247 | 0.00082 |
| interact | 2 | 247, 247 | 0.02882 |

The jump/scan/interact rows are higher because those poses lift the feet; only the minimum across
each animation matters for floor penetration. The all-frame regression requires the lowest foot
world Y to stay above `-0.002`.

## 5. Current measurements

Full probe at 1280×720 after `main._start_new_game()`:

| Metric | Value |
|---|---:|
| Player global Y | -0.09918 |
| `on_floor` | true |
| Capsule bottom local | 0.10000 |
| Capsule bottom world | 0.000824 |
| Sprite `pixel_size` | 0.007 |
| Sprite local Y | 0.961 |
| Current frame / foot row | 3 / 247 |
| Current foot world | 0.028824 |
| Floor top | 0.000000 |
| Current foot above floor | 0.028824 m |

Section 4's all-frame minimum uses row 251 and is `0.000824`, i.e. the capsule bottom. Thus the
lowest possible rendered foot is 0.8 mm above the floor, within the physics solver's resting
penetration, and no frame is below it.

## 6. Dynamic tests

### 6.1 Walk and jump

The suite walks and jumps for 150 physics frames; the probe runs 780 physics frames with 12 jump
attempts across chapter 1.

| Metric | Probe result |
|---|---:|
| Frames | 780 |
| Jump attempts | 12 |
| Minimum Y | -0.0999899 |
| Maximum Y | 1.679264 |
| Frames below Y=-0.5 | 0 |
| End Y | -0.0991755 |
| End `on_floor` | true |
| End X | 11.99 |

The player is stopped by the sealed far door, so “end X=11.99” is a level boundary, not a fall.

### 6.2 Floor seams

The test teleports to the seam positions at Y=1.4, zeroes velocity, waits 0.45 s, and checks
`is_on_floor()`:

| X | Y after drop | On floor |
|---:|---:|---|
| -12.01 | -0.09918 | true |
| 0.00 | -0.09918 | true |
| 11.99 | -0.09918 | true |

A drop from 1.4 m reaches the floor in about 0.34 s at gravity 26, so 0.45 s includes a margin. The
test suite repeats this at three seams and requires `y > -0.5`.

### 6.3 Chapters

| Chapter | Player Y | On floor |
|---|---:|---|
| chapter-1 | -0.10 | true |
| chapter-2 | -0.10 | true |
| chapter-3 | -0.10 | true |

The new-game spawn is checked immediately after 0.6 s, and each chapter assertion waits for landing
before checking. The wait is test synchronization: a synthetic gamepad-A event from the puzzle test
could start a jump at unlock and leave the player mid-air at the old immediate assertion. Three
consecutive windowed runs passed after this change; one earlier run hit the mid-jump and failed at
Y=0.53. That was a test race, not a gameplay defect: the player was above the floor and landed
normally.

## 7. What was not found / not covered

- **No physical fall-through** in the tested chapter-1 route, seams, 12 jumps or 780 frames.
- No layer/mask mismatch, missing floor collider, or floor top below Y=0 was found.
- Very high fall speeds, teleporting outside the level, moving platforms (none are used on these
  routes), or future geometry were not tested.
- The exported build was launched and the menu captured; a full exported-build playthrough is still
  human QA.
- The camera was not changed. The character is now capsule-sized (~67 px at 1280×720), which is
  smaller than the old oversized sprite but physically correct. This is a visual product decision,
  not a collision workaround.

## 8. Evidence

- `reports/evidence/0.9.3/probe093-full.json`: probe measurements including player, motion, seams,
  pause state and all eight puzzle rectangles.
- `reports/evidence/0.9.3/probe093-physics-idle.png`: current feet-on-floor frame.
- `reports/godot-tests.log`: 208 checks, 0 failures.

Automated checks are evidence for these scenarios, not human acceptance of “the character never
falls through” in every play session.
