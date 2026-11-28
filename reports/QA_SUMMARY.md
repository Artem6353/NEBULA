# NEBULA — QA Summary

**Version:** 0.9.0-rc1 · **Date:** 2026-11-28 · **Scope:** local release candidate
**Verdict:** PASS for internal review; **not approved for public release** (see open items).

## 1. Evidence at a glance

| Gate | Command | Result | Log |
|---|---|---|---|
| Content sync/validation | `node tools/sync-content.mjs` + `validate-content.mjs` | 3 chapters, 8 puzzles, 12 artifacts, 14 logs, 3 levels | `reports/content-check.log` |
| Locale parity | `node tools/check-locales.mjs` | 113 keys, RU/EN parity, 67 literal references | `reports/content-check.log` |
| Godot headless | `node tools/test-game.mjs` | **70 checks, 0 failures, RESULT: PASS** | `reports/godot-tests.log` |
| Web typecheck | `npx tsc --noEmit` | exit 0, 0 diagnostics | `reports/tsc.log` |
| Playwright | `npx playwright test` | **66 passed** (25.6 s) | `reports/playwright.log` |
| Backend | `npm test` | **18 passed** (9 HTTP + 9 PGlite/RLS) | `reports/backend-test.log` |
| Static build | `npm run build` | **37 pages**, 237 files, 14,715,095 bytes | `reports/web-build.log` |
| Windows export | Godot export + smoke | EXE 119,089,528 B; ZIP 47,787,595 B; smoke exit 0 | `builds/` (not committed) |
| Archive checksum | SHA-256 | `49f08a2c6e27fbaf97571ca852fd1f904095b2b8800cbc05d5c109d73f99f6c7` | `web/content/build.json` |
| Backup + restore | `tools/backup_verify.py` | **PASS** — 478 files, 74,813,166 B restored; 70/0 in restored project | `reports/BACKUP_RESTORE_REPORT.md` |

## 2. Test counts and meaning

- **70 Godot checks** build the real scenes and cover all eight puzzle solvers, saves, settings,
  level doors, chapter transition, HUD and gameplay integration. They are not unit tests with mocked
  scenes.
- **66 Playwright tests** = 32 route checks (16 paths × RU/EN), 5 content checks, 5 navigation
  checks, 7 responsive/a11y checks, 17 screenshots. Screenshots are review artifacts, not baselines.
- **18 backend tests** apply the actual SQL migration to PGlite and exercise the HTTP adapter
  separately. PGlite is not Supabase; this is not a hosted-RLS proof.
- **Typecheck** covers every TS/TSX file in the static export.

## 3. Defects found and fixed during QA

| Defect | Fix | Verification |
|---|---|---|
| Airlock hint listed 9-2-4-1 while answer is 2941 | hint now 2-9-4-1; story shifts labelled 1–4 and all four clues named | content validation; manual read |
| Valve hint described the wrong diagonal | hint now top-left to bottom-right | checked against `(0,0),(1,1),(2,2)` solver |
| Ring hint gave wrong click counts | inner 4, middle 4, outer 3 from starts 6/1/3 | checked against targets 2/5/6 |
| Power hint described a path that did not match the grid | N,N,E,E,S,S,E | checked against source/sink solver |
| Sequence hint said the fork was last | fork is fourth; wave starts and ends | checked against `[0,3,1,2,0]` |
| GDD claimed a third Echo charge and resonance doors | corrected to 2 charges, no upgrade, doors by puzzles | code search + docs review |
| Encyclopedia showed 5 of 10 entries | category list aligned with content | Playwright content test |
| Devlog body placed in the meta column | explicit grid columns | screenshots |
| Media durations showed 0:00 | `preload="metadata"` | Playwright count/visual |
| 320 px overflow on downloads | `overflow-wrap:anywhere` | responsive test |
| Missing location WebP and fork icon | added assets; `asset()` maps PNG→WebP | route asset checks |
| Root redirect flaked under 38 workers | 4 workers + 20 s wait | 66/66 stable runs |
| Download size labelled with binary units | formatter now decimal MB | Playwright checksum/size test |
| README referenced missing helper scripts | added `game/run.ps1` and `tools/test-game.mjs` | wrapper run |

## 4. Manual and visual QA

- 14 desktop and 3 mobile screenshots in `reports/screenshots/` (1440×900 desktop; 390×844 mobile).
- Reviewed home, chapters, chapter detail, characters, locations, artifacts, encyclopedia, devlog,
  media, about, downloads, community and mobile layouts.
- In-game: chapter 1 manual walkthrough; headless chapter transition; menus, language, saves,
  settings and journal construction.
- Keyboard focus and skip link checked in Chromium.

## 5. Known warnings and gaps

- Godot prints `4 ObjectDB instances leaked` and `2 resources still in use` at exit; a direct run
  returned 0 once, and the wrapper maps `RESULT: PASS` to exit 0 while preserving the warning. This
  is a shutdown leak diagnostic, not a failed check. It should be cleaned before a long-running
  release.
- The exported EXE smoke run also prints `2 ObjectDB instances leaked` / `1 resource still in use`.
- No external playtest, timed 60–120 minute run, screen-reader session, low-end GPU profiling,
  Linux/macOS launch or real Supabase staging run.
- Controller support was checked with a standard XInput device only.
- Community/newsletter are not wired to the static site; the local adapter is loopback-only.
- The download link is intentionally disabled; no public host exists.
- Backup/restore passed on a source archive excluding builds/caches; 3-2-1 is not fully met because
  the archive is on the same machine. See the backup report.

## 6. Release decision

The candidate is good enough for a controlled internal playtest and code review. Public release
requires: external playtest and duration measurement, a staging RLS run, accessibility review,
backup/restore sign-off, and a hosting/security decision by the owner.