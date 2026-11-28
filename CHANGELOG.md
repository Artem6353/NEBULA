# Changelog

All notable changes to NEBULA are recorded here. The project is a local release candidate; no
public release or version tag exists yet. Format follows Keep a Changelog, versions follow
semantic versioning for the build metadata.

## [0.9.3-rc1] — 2026-11-28

Focused stabilization candidate built on the verified 0.9.2 commit
`9a8fd80915217ed0bfbc37bfdbd3932573cda23c`. This is **not a 1.0 release** and does not replace
the 0.9.2 qualification artifacts.

### Fixed

- Player sprite was scaled at `0.027` world units per pixel, making the visible body 6.912 m tall
  behind a 1.8 m capsule and placing the feet ~2.39 m below the floor. The sprite now uses `0.007`
  units per pixel and sits at `y=0.961`; the lowest foot row aligns to the capsule foot and no
  animation frame penetrates the floor. The idle foot sits ~2.8 cm above the capsule bottom.
- Empty HUD overlay host used `MOUSE_FILTER_STOP` above the pause layer, so Resume ignored real
  pointer clicks. The host now starts as `MOUSE_FILTER_IGNORE`, and Escape from Settings closes
  only Settings while the game stays paused.
- Puzzle goal line had 15 px of height and was clipped; the hidden autowrapped hint label reported
  a 1672 px minimum height at width 0 and compressed the header. The panel is now 1004×760 logical,
  the goal row is 24 px, and the hint has an explicit 900 px width.
- Rotate-grid tiles had no keyboard/gamepad activation or visible focus. Tiles are focusable,
  show an amber focus border, activate on click/Enter/Space/gamepad A, and support 4×3 focus
  traversal.
- Light-mix channel headers repeated the key for single-letter channels (`R  R`).
- Timing puzzle advanced from wall-clock milliseconds, so a pause or frame hitch moved the marker;
  it now advances from accumulated frame deltas and resets its phase.
- Pause/settings/journal now use the shared UI theme, restore focus to the pause button that opened
  them, and do not leave the chapter intro title behind the pause dimmer.
- Regenerated `web/content/levels` now carries the unique `chapter-1-end`/`chapter-2-end` trigger IDs
  already present in the canonical and game copies.

### Verified locally

- Godot headless suite: **208 checks / 0 failures**.
- Godot windowed suite at 1280×720: **208 checks / 0 failures**, including a real pointer Resume
  click and a synthetic gamepad-A tile activation; repeated windowed runs were used to remove a
  test-only mid-jump flake in the chapter grounding assertion.
- Pause, Settings, Journal and the eight puzzle panels were captured at 1280×720, 1366×768 and
  1600×900; the host display tops out at 1920×1061, where the 1004×760 panel still fits.

### Not verified here

- Human pause/gamepad/puzzle playthrough and a clean-machine run. 0.9.3 is a candidate, not a 1.0
  readiness claim.

## [0.9.2-rc1] — 2026-11-28

Qualification release candidate built on the verified 0.9.1 fix commit
`880df0eecad38b9ca13c06d28a2b7a008540c3d6`. No gameplay features were added. This is **not a 1.0
release**.

### Added

- `reports/NEBULA_0.9.2_*` qualification reports and the human playtest checklist.
- Release-grade performance harness (`game/tests/perf_probe.*`) covering menu, all three chapters,
  Echo Pulse and the journal; excluded from the shipped export.
- Locale/document-language Playwright test and a six-width responsive audit over the sitemap.
- Self-contained branded fallback `web/public/404.html`, copied by `web/scripts/postbuild.mjs`.
- WebP portrait derivatives and WebP mapping in `web/lib/content.ts`: the nine portraits drop from
  ~7.06 MB to ~0.74 MB with alpha preserved.

### Changed

- Version metadata and package manifests to `0.9.2-rc1`; Windows file/product version `0.9.2.0`.
- Windows export excludes `tests/*`, so the test runner and probe are not shipped.
- Web root layouts now emit the locale on `<html>` instead of wrapping content in a `div[lang]`;
  `/` has its own root layout and localized routes share `app/[locale]/layout.tsx`.
- `web/lib/site.ts` makes `NEXT_PUBLIC_SITE_URL` authoritative. Without it, sitemap is empty and
  robots omits the sitemap URL; no `nebula.local` or other fake domain is emitted.
- Build metadata now points at the measured 0.9.2 ZIP; deployment docs document the static-host
  RSC/trailing-slash/404 contract and state that security headers are host-enforced, not proven
  here.

### Fixed

- Duplicate `chapter-end` trigger IDs in the canonical chapter 1/2 levels and generated copies;
  this broke the unique-trigger invariant and risked ambiguous chapter/finale activation.
- First export accidentally included `tests/test_runner.gdc`; the preset now excludes tests.
- 404 page had no language attribute; the postbuild fallback now has exactly one `<html lang="ru">`
  and one `<body>`.

### Verified locally

- Godot suite: **179 checks / 0 failures**; backend: **20/20**; web: **79/79 Playwright tests**,
  typecheck and production build pass; `npm audit` reports 0 vulnerabilities.
- Windows x64 release executable **119,088,776 bytes**, SHA-256
  `812053f178b817ff4afe5cc3fcd9cf5578de382ff0621d8550fd038f370ba9ec`; ZIP **47,789,424 bytes**,
  SHA-256 `2a8352e4af1a30b1bf18ec402fe4529481d834664ea9f2315a5a5c4e93e70b72`.
- Legacy 0.9.1 autosave loaded in the exported RC (chapter 2), with a `.bak` written and save
  version 3 retained.
- Exported release performance probe: 645–894 FPS across the sampled runs, P95 frame time 1.39 ms;
  no frame-time breach on the target i5-8400 / GTX 1050. One 16.2 ms frame occurred during the first
  pulse sample; it was not sub-profiled. See the performance report for caveats.

### Still human-gated

Full playthrough, puzzles, dialogue/journal/inventory interaction, save/recovery UI, pause/settings,
keyboard/gamepad matrix, finale and all three endings have **not** been human-executed for 0.9.2.
The checklist records them as NOT RUN. No clean-machine or production-host verification was done.

## [0.9.0-rc1] — 2026-11-28

### Added

- Three playable chapters (`docking-ring`, `hydroponics`, `signal-core`) with four beats, three
  rooms and a chapter transition each.
- Eight puzzle mechanics: cable rotation, code entry, calibration sliders, RGB light mix,
  lights-out valves, symbol sequence, ring alignment and timing.
- Echo Pulse with two charges, hidden traces and resonance-node recharge.
- 12 artifacts, 14 story logs, 9 crew dossiers and 10 encyclopedia entries.
- Three endings: transmit, silence, stay.
- Three manual save slots plus autosave, atomic JSON writes and corrupt-save rejection.
- Settings for RU/EN, text scale, subtitles, reduced motion, fullscreen and five audio buses.
- Remappable keyboard/gamepad bindings persisted in `settings.cfg`.
- Original GIMP `.xcf` sources, Blender 5.3 modular kit and GLB exports, 18 icons and 9 portraits.
- Bilingual static site: 16 routes per locale, 37 exported pages, responsive archive design.
- Download metadata with real size and SHA-256, but no fake public link.
- Supabase-compatible migration with RLS, constraints, indexes and triggers.
- Dependency-free local API adapter with CORS, body cap, rate limit and moderation token.
- 70 headless Godot checks, 66 Playwright tests and 18 backend tests.
- Windows x64 executable and ZIP with embedded PCK.
- `game/run.ps1`, `tools/test-game.mjs` and `tools/backup_verify.py` for launch, headless QA and
  versioned backup/restore.
- Documentation set, skill/MCP ledgers, asset attribution, QA summary and final report.

### Changed

- Airlock code is consistently **2941**; the hint lists shifts **2, 9, 4, 1** and the story no
  longer claims three logs with one digit each.
- Power-routing, valve, ring and memory-sequence hints now match the implemented solutions.
- The GDD now says eight mechanics and correctly removes the never-implemented third Echo charge.
- Encyclopedia category list matches all ten entries; devlog grid places body text in the body
  column; odd final character/location cards no longer leave orphan gaps.
- Media audio uses `preload="metadata"` so durations are visible instead of `0:00`.
- Locale key count is 113 after adding audio captions.

### Fixed

- Missing location WebP files and the missing fork icon.
- Chapter heading tag mismatch, downloads badge stretching, 320 px overflow, mobile portrait crop.
- Root redirect flakiness by limiting Playwright to 4 workers.
- Static export errors for `robots.txt` and `sitemap.xml`.
- Local adapter report dedupe and a schema-test ownership mismatch.
- HUD/journal return type and `Loc` dotted-key lookup.
- Reduced-motion mode now suppresses camera shake and pulse expansion; subtitles now show captions
  for pulse, door, pickup, solve and error cues.

### Security

- RLS enabled on all six tables with default-deny grants and explicit owner/read policies.
- Moderation token compared in constant time; adapter bound to loopback only.
- 16 KiB request cap, 30 writes/min/IP, CORS allowlist, `nosniff`/`no-referrer`/`no-store`.
- No secret, production key or personal data committed.

### Known limitations at this version

- No external playtest or timed 60–120 minute validation.
- No Linux/macOS export, controller matrix or screen-reader audit.
- RLS tested in PGlite, not a hosted Supabase project.
- Community/newsletter are not wired to the static site; newsletter has no unsubscribe flow.
- Site and backend are not deployed; the download link is intentionally disabled.
- Godot may print shutdown leak diagnostics (4 ObjectDB instances / 2 resources); the test wrapper
  bases pass/fail on the suite result, not on engine cleanup status.

## Unreleased

- Nothing yet. The next version should start with external playtest findings and a staging RLS run,
  not with new features.
