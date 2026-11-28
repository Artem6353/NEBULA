# NEBULA 0.9.1 — Independent Audit

- **Status:** source audit complete; **1.0 release gate not passed**
- **Branch:** `quality/nebula-0.9.1-independent-audit`
- **Base commit:** `4b15e44` (no commits were created before this audit)
- **Audit date:** 2026-11-28
- **Godot:** 4.7.2 stable (`Godot_v4.7.2-stable_win64_console.exe`)
- **Web:** Next.js 16.4.6, React 19, static export
- **Scope:** game source/data, saves, all three chapters, eight puzzle mechanics, endings, Echo Pulse, UI, localization, website, local backend, schema/RLS tests, automation, Blender/GIMP source inventory
- **Not touched:** `main`, production hosts, remote Supabase, Redis, secrets, payment/connected services, publishing

## Verdict

The tested source tree is materially safer than the 0.9.0-rc1 starting point. The highest-risk defects found were a save-replacement path that could destroy the only good save, settings that could erase bindings, a duplicate chapter trigger that blocked progression, a zero-sized puzzle overlay, a startup error when an old `settings.cfg` had no `[bindings]` section, and an Echo Pulse duration mismatch with the documentation.

Those defects are fixed and covered by regression checks. Automated gameplay now runs from a new game through all three chapters, all eight puzzle types, both chapter transitions, the finale, all three selectable endings, and autosave. The full regression suite is **179 checks, 0 failures, PASS**; the backend suite is **20/20**; the website is **72/72 Playwright tests**, typecheck and a 37-page static build pass.

**1.0 should not proceed yet.** The source candidate is not the same thing as a verified release artifact. The local Windows ZIP predates these fixes, the export templates are not installed on this machine, no clean-machine exported-build run or human full playthrough was performed, and the website has unresolved deployment/accessibility gates (canonical placeholder, host-dependent RSC prefetch mapping, root document language).

## Evidence

| Area | Command / method | Result |
| --- | --- | --- |
| Godot regression | `node tools\test-game.mjs` | **179 checks, 0 failures, RESULT: PASS**; no `SCRIPT ERROR`, no ObjectDB leak report |
| Backend local API | `npm test` in `backend/` | **20 tests, 20 pass, 0 fail** |
| Schema / RLS | included in backend suite | 9 schema/RLS tests pass (PGlite) |
| Web typecheck | `npm run typecheck` in `web/` | pass |
| Web production build | `npm run build` in `web/` | 37 static pages generated |
| Web end-to-end | `npx playwright test` in `web/` | **72 passed**, including 6 viewport sweeps over every sitemap URL |
| Dependency audit | `npm audit --omit=dev --audit-level=high` in `web/` | 0 vulnerabilities |
| Recovery point | `tools/backup_verify.py` on pre-audit ZIP | PASS; 969 files; SHA-256 `dae92ca30d21ef6aed7aed5a2409eab2421592b95b8663a33ee8ab2ed26f8407` |

The Godot wrapper prints the engine warnings for the deliberate corrupt-save recovery tests (`Recovered save from backup`). Those are expected, not failures. The log contains no script errors and no leaked-object report.

## Findings

### Fixed, highest priority

| ID | Severity | Finding | Evidence |
| --- | --- | --- | --- |
| A-01 | Critical | Save replacement could delete the primary before the new file was validated, with no usable rollback. | `game/autoload/save_manager.gd:44`; regression suite covers corrupt primary/backup, failed write, version-2 migration, delete and missing-file recovery. |
| A-02 | High | Loading a malformed save could mutate live progress before validation finished. | `game/autoload/game_state.gd:223`; `_test_save_failures` confirms rejected state leaves progress unchanged. |
| A-03 | High | Duplicate final trigger id `chapter-end` in chapters 1 and 2 made chapter 2's already-marked trigger unable to advance to chapter 3. | `game/data/levels/chapter-1.json`, `chapter-2.json`; unique ids plus `level trigger ids are unique across chapters` check. |
| A-04 | High | Puzzle host used an anchors-only full-rect call while its size was zero, leaving the dim layer and puzzle panel at the top-left/zero size. | `game/scripts/puzzles/puzzle_host.gd:26`; regression check requires host size ≥ 640×360; 1280×720 capture confirmed a centred full-screen overlay. |
| A-05 | High | A `settings.cfg` without `[bindings]` raised `Cannot get keys from nonexistent section 'bindings'` at startup. | `game/scripts/ui/settings_panel.gd:287`; guarded with `has_section`. |
| A-06 | High | Saving a setting replaced the whole config and silently wiped keyboard/gamepad bindings; gamepad rebinds were never persisted. | `game/autoload/game_state.gd:303`, `game/scripts/ui/settings_panel.gd:266`; five input/settings checks pass. |
| A-07 | Medium | Journal initialization could call `get_children()` on a null artifact list; queued children could inflate the list/empty state. | `game/scripts/ui/journal_panel.gd:106`; journal open/rebuild checks pass. |
| A-08 | Medium | Audio shutdown left WAV streams and players alive. | `game/autoload/audio_manager.gd`; clean headless shutdown has no leak report; `main.gd:130` waits for audio shutdown. |
| A-09 | Medium | Echo Pulse documentation/site said 4 seconds, while code used 16/14 seconds. | `game/scripts/world/interactable.gd:19`, `main.gd:346`; four-second reveal check passes. |
| A-10 | Medium | Duplicate front collision wall could trap movement at the chapter edge. | `game/scripts/world/level_builder.gd`; level/gameplay smoke passes. |
| A-11 | Medium | Local backend crashed on a corrupt `data.json`, and accepted JSON `null`/arrays as request objects. | `backend/local/server.mjs:140`; corrupt-state preservation and 400-not-500 checks pass. |
| A-12 | Low | Local rate-limit buckets were never expired. | `backend/local/server.mjs:168`; expiry cleanup implemented; all API tests pass. |
| A-13 | Low | Test suite wrote/deleted real player saves and could overwrite real settings. | `game/tests/test_runner.gd`; isolated `user://nebula_test_saves`, restored save root/language/settings. |
| A-14 | Low | Responsive website coverage did not exercise all pages at mobile/tablet/desktop widths. | `web/tests/audit-responsive.spec.ts`; 37 sitemap URLs × 6 widths pass. |

### Open limitations and release risks

| ID | Severity | Status | Detail |
| --- | --- | --- | --- |
| R-01 | High | **Open** | `builds/NEBULA-windows.zip` is **47,787,595 bytes**, SHA-256 `49f08a2c6e27fbaf97571ca852fd1f904095b2b8800cbc05d5c109d73f99f6c7`, built 2026-11-28 **before** these source fixes. It is not a verified 0.9.1 artifact. |
| R-02 | High | **Blocked** | Windows export templates are absent (`custom_template=...` empty, no `windows_release_x86_64.exe` found), so the export could not be rebuilt or re-verified here. |
| R-03 | High | **Open** | No clean-machine run of the exported binary and no human complete playthrough. Automated headless coverage is strong but is not a substitute for both. |
| R-04 | Medium | **Open** | Website root layout hardcodes `<html lang='ru'>`; English pages set `lang` only on the inner wrapper (`web/app/layout.tsx:25`, `web/app/[locale]/layout.tsx:22`). Runtime accessibility is improved by the wrapper, but document language is still wrong for EN. |
| R-05 | Medium | **Open** | `metadataBase` falls back to `https://nebula.local` (`web/app/layout.tsx:6`). No owner domain was supplied; canonical URLs are placeholders until `NEXT_PUBLIC_SITE_URL` is set. |
| R-06 | Medium | **Open** | Next static-export prefetch URLs use dotted RSC filenames. `web/tests/server.mjs` contains a test-server-only mapping; a production static host must reproduce it or prefetch requests will 404. |
| R-07 | Medium | **Blocked** | Blender and GIMP are not installed, so `.blend`/`.xcf` sources were inventoried and dimensions sampled, not deeply inspected or re-exported. Visual/art sign-off is not complete. |
| R-08 | Medium | **Open** | No frame-time/FPS profile on target hardware. Startup/load measurements and website lab numbers exist, but no sustained gameplay performance run. |
| R-09 | Low | **Open** | No CI workflow in `.github/workflows`; verification is local and manual. |
| R-10 | Low | **Open** | Static-host security headers (CSP/HSTS/frame policy) are not defined in the Next config; they depend on the eventual host. |
| R-11 | Low | **Compatibility note** | Old saves can contain the legacy `trigger_chapter-end` flag. New triggers use unique ids, so loading still works and chapter 2 can advance; replaying chapter 1 can re-fire its final trigger without destroying progress. |

## What was independently verified

- All 3 chapter JSON files load, have horizontal extent, interactables, doors, triggers, a puzzle console, and a chapter transition.
- Trigger ids are unique across chapters.
- All 8 mechanics are instantiated and solvable in tests: rotate-grid, sequence-entry, sliders, light-mix, valve-network, sequence-match, rotate-rings, timing.
- New-game smoke: player movement under real input, terminal dialogue/log, artifact reveal/collection, Echo charge/recharge, journal rendering, chapter 1→2→3 transitions, finale and all 3 endings.
- Save round-trip, extra-field non-override, corrupt primary recovery, missing primary recovery, both-corrupt fail-closed, failed load leaves state unchanged, delete removes primary+backup, version-2 migration, unwritable-root failure without crash.
- Menu delete requires a second confirmation; localization parity EN/RU is 149 keys.
- Website: 37 sitemap URLs at 360, 390, 768, 1024, 1366 and 1920 px, all HTTP 200, no horizontal overflow >1 px, one `h1` per page, no console/page errors, no HTTP ≥400; keyboard skip link; alt text; heading order.
- Local backend: non-object bodies 400 not 500, pending posts private, moderation auth, CORS, body cap, unknown routes, corrupt database preservation; schema/RLS tests for anonymous writes, spoofing, private pending posts, profile ownership, cloud-save isolation, feedback/newsletter exposure, report uniqueness, updated-at trigger.

## Branch and release gate

- Work was performed only on `quality/nebula-0.9.1-independent-audit`; `main` was not edited or merged.
- Recovery point was created and verified before changes.
- The final commit SHA is reported in the delivery message after the reports are committed.
- **Gate:** do not call 0.9.1/1.0 release-ready until R-01/R-02/R-03 are closed (rebuild from this branch, verify hash/size, run the exported binary on a clean Windows machine, complete a human playthrough), and the owner decides on R-04/R-05/R-06 and production headers.
