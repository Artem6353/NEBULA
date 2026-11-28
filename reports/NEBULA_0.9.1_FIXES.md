# NEBULA 0.9.1 — Fixes

- **Branch:** `quality/nebula-0.9.1-independent-audit` (base `4b15e44`)
- **Recovery point:** pre-audit ZIP verified by `tools/backup_verify.py` (969 files, SHA-256 `dae92ca30d21ef6aed7aed5a2409eab2421592b95b8663a33ee8ab2ed26f8407`)
- **No gameplay features added.** Changes are reliability, data-safety, layout, input persistence, and test/QA fixes.
- **No resources, databases, backups, or user saves were deleted.** Test cleanup is limited to isolated `user://nebula_test_saves`.

## Fixed

| # | Severity | Defect | Fix | Regression evidence |
| ---: | --- | --- | --- | --- |
| 1 | Critical | Replacing a save could delete the last good primary before the replacement was validated. | `SaveManager` writes to `.tmp`, flushes and checks errors, parses/validates, promotes, refreshes `.bak` only from a valid primary, and restores on rename/validation failure. | Corrupt/missing/writable-failure/version-2 save tests; 179-check suite. |
| 2 | High | Malformed save data could mutate live state before loading was accepted. | `GameState.validate_save()` performs non-mutating checks; `from_dict()` commits only after validation. | `save failure suite: failed load leaves state unchanged`; malformed field rejected. |
| 3 | High | Extra save fields could override core progress/settings. | `payload.merge(extra, false)` keeps core fields authoritative. | `extra save fields cannot override progress`. |
| 4 | High | Any settings change rewrote the whole config, wiping `[bindings]`; unreadable settings were silently replaced. | `GameState.save_settings()` loads and merges `[settings]`; unreadable file is copied to `.corrupt` before continuing. | `settings survive a binding save`; input suite. |
| 5 | High | Missing `[bindings]` section raised a startup error. | `apply_saved_bindings()` uses `has_section` before reading. | Startup/input checks; no script error in log. |
| 6 | High | Gamepad rebinds were not saved; keyboard rebinds were lost when settings changed. | `[joy_bindings]` persistence; `replace_joypad_binding()` removes old gamepad events; keyboard and gamepad reapplied from config. | 5 input/settings checks pass. |
| 7 | High | Chapters 1 and 2 shared trigger id `chapter-end`, so chapter 2 could not reach chapter 3. | Unique `chapter-1-end` and `chapter-2-end` ids. | `level trigger ids are unique across chapters`; full 1→2→3 transition smoke. |
| 8 | High | Puzzle overlay's dim/panel had zero-size/top-left layout. | All overlay full-rect calls use `set_anchors_and_offsets_preset(FULL_RECT)`; host layout regression check. | `puzzle host fills the viewport`; 1280×720 visual capture. |
| 9 | High | Other full-rect overlays (HUD, journal, settings, menu, dialogue) had the same anchors-only risk. | Replaced `set_anchors_preset` with `set_anchors_and_offsets_preset` where the node may start at zero size. | Godot suite and visual capture. |
| 10 | Medium | Journal could call `get_children()` on a null artifact list; queued children inflated the list/empty state. | `_artifact_list` field, null guards, `remove_child()` before `queue_free()`, recursive control cleanup. | Journal open and rebuild-idempotence checks. |
| 11 | Medium | Audio shutdown leaked WAV streams/players. | Free players, stop streams, call `AudioManager.shutdown()` and wait 0.2 s before quitting. | Clean shutdown; no ObjectDB leak report. |
| 12 | Medium | Echo Pulse was documented as 4 s but code used 16/14 s. | Single `ECHO_REVEAL_SECONDS := 4.0`; all callers use it. | `echo reveal lasts four seconds`. |
| 13 | Medium | Duplicate front collision wall could trap the player. | Removed duplicate wall in `level_builder.gd`. | Level and gameplay smoke pass. |
| 14 | Medium | Menu delete had no confirmation; some menu strings were hardcoded. | Two-step delete confirmation; localized station/credits/slots. | Menu delete checks; localization parity. |
| 15 | Medium | Backend accepted JSON `null`/arrays as bodies and returned 500. | `readObject()` rejects null, primitives, arrays with 400 `invalid_json_object`. | `non-object JSON bodies are rejected as 400, never 500`. |
| 16 | Medium | Corrupt local `data.json` crashed startup. | Preserve as `.corrupt-<timestamp>`, start empty, never overwrite the damaged file before preservation. | `a corrupted local database starts safely and is preserved`. |
| 17 | Low | Rate-limit buckets never expired. | Delete expired entries before checking/setting the current address. | Full backend suite passes. |
| 18 | Low | Test suite could write/delete real player saves and settings. | Isolated save root, restore original save root/language, back up/restore real `settings.cfg`. | 179-check suite leaves real slots untouched. |
| 19 | Low | Responsive website coverage was incomplete. | New `web/tests/audit-responsive.spec.ts` sweeps all sitemap URLs at 6 widths. | 72/72 Playwright tests pass. |
| 20 | Low | Next test server returned 404 for dotted RSC prefetch URLs. | Test-only RSC mapping in `web/tests/server.mjs`; documented as a production-host requirement. | Playwright suite has no HTTP ≥400. |

## Validation after fixes

| Command | Result |
| --- | --- |
| `node tools\test-game.mjs` | **179 checks, 0 failures; RESULT: PASS** |
| Log scan for `SCRIPT ERROR`, `ERROR`, `leaked`, `ObjectDB` | none |
| `npm test` (`backend/`) | **20/20 pass** |
| `npm run typecheck` (`web/`) | pass |
| `npm run build` (`web/`) | 37 static pages |
| `npx playwright test` (`web/`) | **72 passed** |
| `npm audit --omit=dev --audit-level=high` | 0 vulnerabilities |

The Godot log contains expected `Recovered save from backup` warnings from deliberate corrupt-save tests. Those are not errors.

## Files changed (main groups)

- Save/state: `game/autoload/save_manager.gd`, `game/autoload/game_state.gd`.
- Input/settings/UI: `game/scripts/ui/settings_panel.gd`, `hud.gd`, `journal_panel.gd`, `main_menu.gd`, `dialogue_panel.gd`, `game/scripts/puzzles/puzzle_host.gd`, `game/scripts/main.gd`.
- Gameplay/data: `game/scripts/world/interactable.gd`, `level_builder.gd`, `game/data/levels/chapter-1.json`, `chapter-2.json`, puzzle scripts, localization.
- Backend: `backend/local/server.mjs`, `backend/tests/api.test.mjs`.
- Tests: `game/tests/test_runner.gd`, `web/tests/audit-responsive.spec.ts`, `web/tests/server.mjs`.
- Reports: the five audit reports in `reports/`.

## Not fixed / deliberately left open

- **Release artifact:** `builds/NEBULA-windows.zip` is stale and the export templates are absent; cannot rebuild or verify a 0.9.1 binary here. Do not publish the old ZIP.
- **Human/exported-build QA:** no clean-machine or human full playthrough.
- **Website deployment:** canonical placeholder, root document language, dotted RSC host mapping, security headers.
- **Art/performance:** Blender/GIMP source review blocked; no sustained FPS profile; PNG-heavy pages.
- **CI:** no workflow exists.
- **Legacy trigger flag:** old saves remain valid; replaying chapter 1 can re-fire its final trigger without data loss.

## Verdict

All fixes listed above are source-verified by the stated tests. The source is **not release-signed** until the open release gates are closed and the binary is rebuilt from this branch.
