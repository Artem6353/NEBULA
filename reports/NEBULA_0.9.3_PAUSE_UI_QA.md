# NEBULA 0.9.3 pause / UI QA

**Candidate:** 0.9.3-rc1  
**Area:** pause layer, Settings, Journal, focus, input blocking, chapter-card overlap.  
**Branch:** `fix/nebula-0.9.3-gameplay-physics-ui`.

The owner-reported pause symptoms were reproduced with a real pointer at 1280×720, not only with
synthetic button signals. This report separates those automated checks from the human checks that
remain.

## 1. Defects and fixes

| # | Symptom | Root cause | Fix |
|---|---|---|---|
| U1 | Resume ignored a real mouse click | Empty `HUD._overlay_host` was `MOUSE_FILTER_STOP` and sat above the pause layer | Host starts `MOUSE_FILTER_IGNORE`; full-rect Settings/Journal panels stop input themselves |
| U2 | Escape in Settings closed pause underneath | Settings returned early when not rebinding and never consumed `pause`; HUD then called `close_pause()` | Settings consumes the pause action, closes itself, marks handled; HUD also closes the top overlay first and keeps the tree paused |
| U3 | Chapter intro title reappeared over the pause dimmer | Intro tween ran with `PROCESS_MODE_ALWAYS`; `open_pause()` zeroed alpha but the tween faded it back | Intro tween is stored in `_chapter_tween`, killed by `open_pause()`, and the card is hidden |
| U4 | Focus lost after closing Settings/Journal | Close removed the panel without restoring the invoking button | HUD stores `_pause_settings` / `_pause_journal` and restores focus after close |
| U5 | Inconsistent styling | HUD and main menu did not apply the shared theme | Both apply `UITheme.make_theme()`; Settings and Journal inherit it |

## 2. Expected state machine

| Action | Result |
|---|---|
| Pause while no overlay | pause visible; tree paused; Resume focused |
| Resume via pointer | pause hidden; tree unpaused |
| Resume via Enter/Space | same |
| Escape with pause only | pause closes; tree unpauses |
| Escape with Settings open | Settings closes; pause stays visible; tree stays paused |
| Escape with Journal open | Journal closes; pause stays visible; tree stays paused |
| Close Settings button | Settings closes; focus returns to Settings button in pause |
| Close Journal button | Journal closes; focus returns to Journal button in pause |
| Open pause while Settings/Journal/puzzle/dialogue is already open | guard returns without stacking a second pause |
| Chapter intro running when pause opens | tween killed; card alpha 0 behind dimmer |

## 3. Real-pointer verification

The windowed suite at 1280×720 finds the Resume button, computes its center, and sends a real
`InputEventMouseButton` press/release through the viewport, then checks:

```text
pause hidden: true
tree paused: false
```

This fails on the old `MOUSE_FILTER_STOP` host and passes after the fix. The probe separately
confirms:

| Probe field | Value |
|---|---|
| `paused` after open | true |
| `pause_visible` | true |
| `overlay_mouse_filter` | 2 (IGNORE) |
| `chapter_card_alpha` after 0.9 s | 0.0 |
| `settings_overlay` | 1 |
| `settings_after_escape` | 0 |
| `paused_after_escape_settings` | true |
| `pause_visible_after_escape_settings` | true |
| `journal_overlay` | 1 |
| `tree_paused_with_journal` | true |
| `journal_after_escape` | 0 |
| `pause_visible_after_escape_journal` | true |

## 4. Overlay input isolation

`SettingsPanel` and `JournalPanel` set:

```gdscript
set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
mouse_filter = Control.MOUSE_FILTER_STOP
process_mode = Node.PROCESS_MODE_ALWAYS
```

They therefore block clicks to the pause layer while open, even though the host is
`MOUSE_FILTER_IGNORE`. When the host is empty it has no input surface at all, so Resume, Settings,
Journal and Quit receive the pointer normally.

## 5. Focus

- Settings: Close takes focus with `call_deferred("grab_focus")` after the panel is built.
- Journal: Close takes focus the same way.
- Pause: Resume takes focus when pause opens.
- HUD restores focus to the Settings/Journal pause button after the child closes.
- The settings Escape path closes the panel and leaves pause focused; the regression checks the
  focus owner is the pause Settings button, not a freed control.

## 6. Chapter-card overlap

The probe starts a chapter card, opens pause during it, waits 0.9 s while paused, and reads
`_chapter_card.modulate.a = 0.0`. The screenshot `probe093-pause-1280x720.png` shows only the dimmed
station behind the pause panel, with no “chapter” title. This is the exact failure the owner saw:
the card's tween was on an always-processing node and ignored `paused`.

## 7. Visual and size checks

Captured at 1280×720, 1366×768, 1600×900 and the host maximum 1920×1061:

- pause panel centered, all five buttons visible, footer version `NEBULA 0.9.3-rc1 · GODOT 4.7.2`;
- Resume has an amber focus border on open;
- Settings and Journal fill the screen with a dim and are readable;
- no chapter-intro text appears behind the dimmer;
- no button overlaps or clipped labels at these sizes.

The project renders at a 1920×1080 logical viewport with `canvas_items` stretch. The host physically
caps at 1920×1061, so a true 1920×1080 screenshot was not captured; the logical layout is unchanged
and the panel fits both the logical and captured sizes.

## 8. Automated checks

| Check | Result |
|---|---|
| Pause opens and pauses tree | pass |
| Resume via real pointer at 1280×720 | pass |
| Empty overlay host filter | pass |
| Chapter intro cannot fade behind pause | pass |
| Escape closes Settings first | pass |
| Escape from Settings leaves pause open | pass |
| Focus returns to Settings button | pass |
| Journal opens with tree paused | pass |
| Escape closes Journal and leaves pause open | pass (probe; journal focus is not a separate suite check) |
| Headless suite | 208 checks, 0 failures |
| Windowed suite | 208 checks, 0 failures, three consecutive runs |

## 9. Human QA still required

- Pause, Resume, Settings, Journal and Quit with a real mouse and with a real gamepad at 1280×720
  and 1920×1080.
- Remap every action in Settings, including a conflicting key, then close and reopen pause.
- Change audio/display/language settings and confirm they persist after a restart.
- Open pause during each chapter intro and during dialogue/puzzle overlays and check the guard
  behavior feels correct (pause intentionally does not stack over an existing overlay).
- Verify focus is visible and sensible with a controller, not only with synthetic events.
- Confirm the version footer on a clean install.

Automated state checks do not establish a human usability pass.
