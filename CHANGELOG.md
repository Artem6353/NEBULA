# Changelog

All notable changes to NEBULA are recorded here. The project is a local release candidate; no
public release or version tag exists yet. Format follows Keep a Changelog, versions follow
semantic versioning for the build metadata.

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
