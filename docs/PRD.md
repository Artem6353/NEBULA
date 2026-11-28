# NEBULA — Product Requirements

**Version:** 0.9.0-rc1 · **Status:** release candidate, local only · **Date:** 2026-11-28

## 1. Product

NEBULA is a single-player atmospheric science-fiction adventure (60–120 minutes) and a bilingual
universe site. The game is a hybrid 2.5D experience: a real 3D station, 2D character animation and a
2D interface, framed by a fixed cinematic side camera. The player is Kai Renner, a rescue engineer
stranded on a station that has transmitted the same signal every 92 days for 17 years.

The site is not marketing fiction. It is the station archive: chapters, crew, locations, artifacts,
encyclopedia, development log, media, downloads and honest project status. Both the game and the
site read the same `content/` source, so names, numbers and chapter facts cannot drift silently.

## 2. Audience and player fantasy

- **Audience:** players who enjoy atmospheric exploration, system puzzles and environmental
  storytelling; no combat skill required; RU/EN readers.
- **Player fantasy:** "I am the only person who can hear this, and I know how to fix what is
  carrying the voice."
- **Design pillars:** the station is a working mechanism, not a ruin; memory is a material that can
  be routed and replayed; no combat or filler; the ending asks a question instead of grading it.

## 3. Scope delivered

| Area | Delivered | Evidence |
|---|---|---|
| Game | 3 chapters, 4 beats each, 9 rooms, 8 puzzles, 3 endings | `content/game.json`, `game/data/levels/` |
| Game systems | movement, Echo Pulse, interaction, inventory, journal, dialogue, saves, settings, input remap | `game/scripts/`, `game/autoload/` |
| Art | original GIMP `.xcf`, Blender `.blend`, PNG/GLB exports | `art-source/` |
| Audio | 3 ambience beds and 9 cues, procedurally generated | `game/assets/audio/`, `tools/gen_audio.py` |
| Site | 16 routes × RU/EN, static export | `web/app/[locale]/`, `web/out/` |
| Backend | Postgres schema, RLS, local adapter | `backend/`, 18 tests |
| Build | Windows x64 executable and ZIP | `builds/windows/NEBULA.exe`, `builds/NEBULA-windows.zip` |
| Quality | 70 Godot checks, 66 Playwright tests, typecheck | `reports/QA_SUMMARY.md` |

## 4. Functional requirements

### Game

| ID | Requirement | Acceptance | Status |
|---|---|---|---|
| FR-G1 | Start a new game and complete chapters I–III without a developer console | headless gameplay test transitions chapters; manual walkthrough | Met |
| FR-G2 | Eight distinct puzzles, each with readable goal, hint, failure state and success acknowledgement | `content/puzzles.json`; puzzle tests; manual play | Met |
| FR-G3 | Echo Pulse reveals hidden traces, costs a charge and recharges at nodes | player/pulse tests | Met |
| FR-G4 | Collect 12 artifacts and 14 logs; journal groups them chronologically | content validation; UI checks | Met |
| FR-G5 | Three manual save slots plus autosave; JSON, atomic write, corrupt-save fallback | `game/autoload/save_manager.gd`; save tests | Met |
| FR-G6 | Settings for language, text scale, subtitles, reduced motion, fullscreen and five audio buses | settings tests; manual UI | Met |
| FR-G7 | Remappable keyboard actions and controller navigation | input map + settings UI | Met |
| FR-G8 | Full RU/EN content and UI, switchable at runtime | 113 locale keys; locale check | Met |
| FR-G9 | Three endings: transmit, silence, stay | content + ending flow | Met |
| FR-G10 | Export a runnable Windows x64 build with embedded PCK | export log; smoke test exit 0 | Met |

### Web

| ID | Requirement | Acceptance | Status |
|---|---|---|---|
| FR-W1 | 16 routes per locale, including chapters, characters, locations, artifacts, encyclopedia, devlog, media, about, downloads, community, privacy terms | static build generates 37 pages | Met |
| FR-W2 | RU/EN parity, no untranslated raw keys | `check-locales.mjs`; content tests | Met |
| FR-W3 | Download page publishes real size and SHA-256; no fake live link | content test vs `build.json` | Met |
| FR-W4 | Metadata, canonical URLs, sitemap and robots | generated `sitemap.xml`, `robots.txt`; SEO test | Met |
| FR-W5 | Responsive from 320 px to desktop; keyboard focus; reduced motion | Playwright viewport checks and manual screenshots | Met |
| FR-W6 | Honest status: no invented community channels, no fake release date | community/about copy | Met |

### Backend

| ID | Requirement | Acceptance | Status |
|---|---|---|---|
| FR-B1 | Supabase-compatible migrations with constraints and RLS on every public table | `backend/migrations/0001_init.sql`; PGlite test | Met |
| FR-B2 | Public API contract for posts, reports, feedback and newsletter; `save_snapshots` schema is defined but has no HTTP endpoint | `docs/API_CONTRACT.md` | Met |
| FR-B3 | Local adapter for development with validation, CORS, rate limits and moderation | 9 HTTP tests | Met |
| FR-B4 | No production resource, secret or deployment touched | repository has no keys; final report | Met |

### Art, docs and operations

| ID | Requirement | Acceptance | Status |
|---|---|---|---|
| FR-A1 | Original art sources, not only exports | 3 GIMP XCF + 1 Blender blend | Met |
| FR-A2 | Attribution ledger covering code, art, audio, fonts and tools | `art-source/licenses/ASSET_ATTRIBUTION.md` | Met |
| FR-Q1 | Reproducible validation commands | `README.md`, `docs/TEST_PLAN.md` | Met |
| FR-Q2 | Versioned backup with checksums and a verified restore | backup manifest + isolated restore | Met |
| FR-Q3 | Final report with known limitations | `reports/FINAL_PROJECT_REPORT.md` | Met |

## 5. Non-functional requirements

- **Performance:** 1920×1080 reference, `gl_compatibility` renderer, 60 fps target on integrated
  graphics; no frame-time profiling on low-end hardware was performed (limitation).
- **Accessibility:** 16 px minimum UI text, text scale 1.0/1.15/1.3, subtitles, reduced motion,
  keyboard-only navigation, visible focus, contrast-checked palette.
- **Localization:** RU and EN are authored, not machine-translated at runtime; no third locale.
- **Security:** no secrets in the repository; RLS default-deny; CORS allowlist; request size caps;
  local adapter binds to loopback only.
- **Portability:** Windows x64 build is the only exported target; source is engine-portable but not
  exported or tested on Linux/macOS.
- **Privacy:** no analytics, telemetry, cookies or third-party trackers on the site; backend
  newsletter/feedback endpoints are not wired into the public static site.

## 6. Content and tone rules

1. No invented statistics, player counts, press quotes or awards.
2. No fake community channels, store pages or release dates.
3. No reproduction of existing franchises, assets, voices or music.
4. The station's horror is operational, not gore; no graphic violence.
5. Every puzzle solution must be derivable from in-game evidence, not guessed.

## 7. Success metrics

This is a local release candidate, so success is measured by verified deliverables, not by traffic:

| Metric | Target | Actual |
|---|---|---|
| Chapters playable end to end | 3 | 3 (headless transition test + manual) |
| Puzzles implemented and solvable | 8 | 8 |
| Godot checks | all pass | 70 / 0 failures |
| Browser tests | all pass | 66 / 0 failures |
| Static pages generated | 32 locale pages + root/404/robots/sitemap | 37 |
| Build artifact | runnable Windows x64 | 119,089,528-byte EXE; 47,787,595-byte ZIP |
| Backend tests | schema + adapter pass | 18 / 0 failures |

## 8. Non-goals

- No publishing, store submission, public deployment, remote git host or cloud provisioning.
- No monetisation, multiplayer, live service, achievements or cloud sync wired to production.
- No combat, voice acting, cutscene animation or console certification.
- No changes to the owner's other projects or production accounts.

## 9. Risks and open questions

| Risk | Impact | Mitigation / status |
|---|---|---|
| No external playtest | balance and 60–120 min duration unproven | internal walkthrough only; stated honestly |
| Procedural art style | less expressive than hand-painted concept art | consistent kit, palette and lighting; documented limitation |
| Single-platform export | no Linux/macOS binary | Windows x64 only; source remains portable |
| Static site + separate backend | community write flows are not deployed | backend is a staging-ready layer, not a live service |
| RLS tested in PGlite, not Supabase | policy behaviour could differ at the edges | migration uses standard Postgres; staging checklist provided |
| RU/EN copy not professionally edited | tone or grammar issues may remain | locale parity checked; external edit not performed |

## 10. Release decision

The build is a **local release candidate**, suitable for review and playtesting on this machine. It
is not approved for public distribution until external playtesting, art/audio polish, legal review
of the custom licence and a staging RLS run are complete.