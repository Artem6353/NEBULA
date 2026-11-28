# NEBULA — Final Project Report

**Project:** NEBULA — Echoes of the Lost Signal
**Version:** 0.9.0-rc1
**Date:** 2026-11-28
**Workspace:** `D:\NEBULA`
**Status:** local release candidate — **not published, not deployed, not externally playtested**

---

## 1. Executive summary

NEBULA is a real, playable three-chapter 2.5D science-fiction adventure, a bilingual static
universe site, a Supabase-compatible database design with a local adapter, and a verified release
pipeline. It is not a mock-up: the game builds and runs, the site builds and serves 37 static pages,
the migration executes against real Postgres (PGlite), and every claim below has a command or a
file behind it.

It is **not** a finished commercial release. There was no external playtest, no hosted Supabase
project, no public hosting, no store page, no code signing and no timed 60–120 minute validation.
Those gaps are listed explicitly in §9 rather than hidden behind a launch claim.

**Release decision:** suitable for controlled internal review and playtesting on this machine.
Public release requires the actions in §12.

---

## 2. What was delivered

| Area | Delivered | Where |
|---|---|---|
| Game | 3 chapters, 4 beats each, 9 rooms, 8 puzzles, 3 endings | `game/`, `content/` |
| Game systems | movement, Echo Pulse, interaction, inventory, journal, dialogue, saves, settings, input remap, captions, reduced motion | `game/scripts/`, `game/autoload/` |
| Art | original GIMP `.xcf` sources, Blender 5.3 kit and 10 GLB modules, 9 portraits, 10 location plates, 18 icons | `art-source/` |
| Audio | 3 ambient loops and 9 synthesized cues | `game/assets/audio/`, `tools/gen_audio.py` |
| Site | 16 routes × RU/EN, 37 static pages, responsive archive design | `web/` |
| Backend | Postgres schema, RLS, constraints, indexes, triggers; local HTTP adapter | `backend/` |
| Build | Windows x64 EXE and ZIP with embedded PCK | `builds/` (ignored) |
| Quality | 70 Godot checks, 66 Playwright tests, 18 backend tests, typecheck, content validators | `reports/` |
| Documentation | PRD, GDD, architecture, gameplay, art, web, API, data, security, test, deployment, decisions | `docs/` |
| Recovery | verified 478-file source archive and a real restore rehearsal | `reports/BACKUP_RESTORE_REPORT.md` |

### 2.1 Playable scope

- **Chapter I — Docking Ring:** power routing, airlock code, echo calibration.
- **Chapter II — Hydroponics:** growth spectrum, valve network, memory sequence.
- **Chapter III — Signal Core:** array rings, resonance timing, final choice.
- Echo Pulse: 2 charges, 13-unit radius, recharges at resonance nodes; it reveals hidden traces but
  does not open doors.
- Artifacts: 12; story logs: 14; crew dossiers: 9; encyclopedia: 10.
- Endings: **transmit**, **silence**, **stay**.
- Saves: 3 manual slots + autosave, atomic JSON writes, corrupt-save rejection.
- RU/EN at runtime, 113 locale keys, remappable keyboard/gamepad actions.

### 2.2 Site scope

16 routes per locale: home, chapters index, 3 chapter pages, characters, locations, artifacts,
encyclopedia, devlog, media, about, downloads, community, privacy, terms. The build emits 37 pages
(32 localized + root/404/robots/sitemap/internal variants).

The download page shows the real size and SHA-256 but the download button is intentionally disabled:
there is no public URL. The community page explains that the channel is closed; no fake activity,
no dead form. The media page exposes 3 ambient previews and 10 stills.

### 2.3 Backend scope

- `backend/migrations/0001_init.sql`: six public tables, RLS on all, explicit grants, constraints,
  indexes, `touch_updated_at()`.
- `backend/local/server.mjs`: dependency-free loopback adapter for posts, reports, feedback,
  newsletter and admin moderation.
- `save_snapshots` is modelled and RLS-protected, but has **no HTTP endpoint** and no game client.
- No Supabase project was created; PGlite (Postgres in WASM) executes the real migration in tests.

---

## 3. Verification evidence

All commands were run from `D:\NEBULA` on 2026-11-28 unless noted.

| Check | Result | Evidence |
|---|---|---|
| Content sync | 3 chapters, 8 puzzles, 12 artifacts, 14 logs, 9 locations | `reports/content-check.log` |
| Content validation | OK, 3 levels | `reports/content-check.log` |
| Locale parity | 113 keys, RU/EN, 67 literal references | `reports/content-check.log` |
| Godot headless | **70 checks, 0 failures, RESULT: PASS** | `reports/godot-tests.log` |
| Godot shutdown | 4 ObjectDB leaks / 2 resources still in use (known) | same log |
| TypeScript | 0 diagnostics, exit 0 | `reports/tsc.log` |
| Playwright | **66 passed** (25.6 s), 4 workers | `reports/playwright.log` |
| Static build | 37 pages, 237 files, 14,715,095 bytes | `reports/web-build.log` |
| Backend | **18 passed** (9 HTTP + 9 PGlite/RLS) | `reports/backend-test.log` |
| Windows EXE | 119,089,528 bytes; `--headless --quit` exit 0 | `builds/` |
| Windows ZIP | 47,787,595 bytes | `builds/NEBULA-windows.zip` |
| ZIP SHA-256 | `49f08a2c6e27fbaf97571ca852fd1f904095b2b8800cbc05d5c109d73f99f6c7` | `web/content/build.json` |
| Backup | 478 files, 74,813,166 bytes, verify PASS | `reports/BACKUP_RESTORE_REPORT.md` |
| Restored project | content OK; **70/0** Godot after import | `reports/restore-godot.log` |

### 3.1 Interpreting the Godot result honestly

The suite prints `TESTS: 70 checks, 0 failures` and `RESULT: PASS`. At shutdown Godot prints leak
diagnostics. A direct run returned exit 0 once; the wrapper run reproduced the warnings and the
wrapper maps a genuine pass to exit 0. The leaks are not treated as fixed. They are a low-severity
engine/shutdown issue that should be cleaned before a long-running release.

### 3.2 Interpreting the backend result honestly

PGlite is not Supabase. The tests prove the SQL migration, constraints and policy logic in a real
Postgres engine. They do **not** prove JWT issuance, PostgREST behavior, network policies, storage,
email delivery or a hosted dashboard. `backend/README.md` and `docs/DATA_MODEL.md` say this
explicitly.

### 3.3 Interpreting the web result honestly

The Playwright suite checks routes, content counts, navigation, responsive overflow, landmarks,
alt text and heading order. It is not a WCAG audit, not a screen-reader test and not a visual
regression baseline. Screenshots are for human review.

---

## 4. How to run it

### Game

```powershell
# from the repository root
game\run.ps1
# or headless tests
node tools/test-game.mjs
```

The released binary is `builds/windows/NEBULA.exe` (ZIP beside it). It embeds the PCK; no Godot
installation is needed to run that build.

### Site

```powershell
cd web
npm ci
npm run build
node tests/server.mjs      # http://127.0.0.1:4173/
npx playwright test
```

### Backend

```powershell
cd backend
npm ci
npm test
$env:NEBULA_ADMIN_TOKEN = "<local token>"
npm start                  # 127.0.0.1:8787
```

Never expose the local adapter to a network; it has no user authentication.

---

## 5. Architecture in one page

```text
content/*.json  ──sync──>  game/data/*.json  ──> Godot runtime (3D rooms + 2D actors/UI)
      │
      └────────sync──>  web/content/*.json  ──> Next.js static export (RU/EN)

backend/migrations/0001_init.sql ──> Supabase/Postgres (future staging)
backend/local/server.mjs         ──> loopback adapter (dev only)
```

- Godot 4.7.2, `gl_compatibility`, 1920×1080 reference, single `main.tscn`, code-built rooms.
- Autoloads: `GameState`, `SaveManager`, `AudioManager`, `Loc`, `Router`.
- Eight puzzle mechanics behind `PuzzleBase` / `PuzzleFactory`; JSON level and puzzle definitions.
- Next.js 16 App Router, React 19, static export, typed content loaders, hand-written CSS.
- Supabase-compatible SQL with RLS; local adapter mirrors the contract but not Supabase Auth.
- No runtime network call from game or site.

---

## 6. Originality and asset provenance

All shipped art and audio were created for this project:

- GIMP `.xcf` sources for the character sheet, logo and UI kit;
- Blender 5.3 modular station kit and 10 GLB exports;
- 9 portraits and 10 1600×900 location plates composed procedurally;
- 18 icons, including the fork icon generated by a checked-in script;
- 3 ambient loops and 9 cues synthesized with NumPy → 16-bit mono WAV.

No third-party image, model, font file, music sample or voice recording is bundled. System fonts
(Bahnschrift, Segoe UI, Cascadia Mono) are referenced, not redistributed. Full inventory and tool
licences: `art-source/licenses/ASSET_ATTRIBUTION.md`.

**AI assistance:** the code, prose and documentation were produced with AI assistance under the
project owner's direction, then reviewed and tested locally. No output is a copy of a known work.
This is disclosed for transparency; it does not transfer rights.

---

## 7. Security and privacy posture

Implemented:

- RLS on all six tables, default-deny grants, owner checks in `using` and `with check`;
- pending posts visible only to their author; no client self-approval;
- write-only feedback/newsletter; owner-only saves;
- loopback-only adapter, 16 KiB body cap, 30 writes/min/IP, CORS allowlist, constant-time token;
- no analytics, cookies, trackers or remote fonts on the site;
- no secrets, production keys or personal data in the repository;
- static export with no server runtime.

Not done: hosted RLS run, CSP/HSTS at a host, captcha/email verification, unsubscribe flow,
dependency audit/SBOM, moderation UI, code signing. See `docs/SECURITY.md`.

---

## 8. Repository and release status

- The owner provided `https://github.com/Artem6353/NEBULA`; it is configured as `origin` and contains
  an initial README commit. The project is committed on top of that history without force-pushing.
- No tag, GitHub Release, store listing, domain, CDN, Supabase project or deployment was created.
- `builds/` and generated caches are intentionally git-ignored; the release ZIP is a local artifact.
- The source archive and restore rehearsal are in `reports/BACKUP_RESTORE_REPORT.md`; the archive is
  outside the repository at `D:\NEBULA-backups\2026-11-28-1119-nebula-pre-git.zip`.
- Pushing source to GitHub is source hosting, not a game/site launch.

---

## 9. Known limitations

Ordered by what would block a public release.

| # | Limitation | Impact | Next action |
|---|---|---|---|
| 1 | No external playtest, no timed 60–120 min run | duration and difficulty claims are unvalidated | run 5–8 supervised sessions; measure chapter times |
| 2 | No hosted Supabase staging run | RLS is proven only in PGlite | create a staging project; test anon/user A/user B |
| 3 | No public host for site or download | download is disabled; no real URL | owner chooses host; configure headers and checksum |
| 4 | Local adapter has no user auth | exposing it would allow anonymous writes | keep loopback-only; move writes behind Supabase/edge |
| 5 | Community/newsletter not wired; no unsubscribe/double opt-in | privacy and abuse obligations if enabled | implement moderation + consent before launch |
| 6 | Accessibility is partial | no screen-reader/axe audit; some contrast/focus gaps may remain | run WCAG 2.2 audit and manual AT session |
| 7 | Controller support only tested with standard XInput | exotic controllers/rebinding edge cases unknown | matrix test; add deadzone/conflict handling |
| 8 | Windows x64 only | no Linux/macOS build | add export presets and test on clean machines |
| 9 | Godot shutdown leaks (4 objects / 2 resources) | noisy exit; possible lifecycle bug | profile `--verbose`; free owners explicitly |
| 10 | No code signing/installer | SmartScreen warnings; manual ZIP only | sign the EXE and build an installer |
| 11 | No CI pipeline | tests are manual; regressions can slip | GitHub Actions for content/Godot/web/backend |
| 12 | Backup is same-machine; 3-2-1 not met | disk loss loses source and archive | copy archive off-machine; keep older version |
| 13 | Dependencies pinned, no audit/SBOM | supply-chain risk unassessed | run `npm audit`, generate SBOM |
| 14 | Custom all-rights licence, no legal review | public distribution terms unverified | owner/legal review |
| 15 | Procedural art/limited animation | less expressive than a hand-painted production | art pass if scope grows |
| 16 | Font rendering varies by OS | screenshots/copy may reflow | bundle licensed fonts or accept fallbacks |
| 17 | No analytics | no traffic or funnel data (deliberate) | decide only with a privacy review |
| 18 | Cloud-save schema unused | dead schema surface | implement client or remove before production |

---

## 10. What was deliberately not built

No combat, multiplayer, voice acting, achievements, store integration, cloud sync, mobile/console
build, CMS, search, live community feed, newsletter form, analytics or production deployment. These
are scope decisions, not forgotten features. The community page and download page say so in the
product itself.

---

## 11. Documentation and ledgers

- Product: `docs/PRD.md`, `docs/GDD.md`, `docs/PROJECT_CHARTER.md`.
- Systems: `docs/GAMEPLAY_SYSTEMS.md`, `docs/TECHNICAL_ARCHITECTURE.md`.
- Art/audio: `docs/ART_PIPELINE.md`, `docs/ART_DIRECTION.md`.
- Web/API/data: `docs/WEB_ARCHITECTURE.md`, `docs/API_CONTRACT.md`, `docs/DATA_MODEL.md`.
- Operations: `docs/SECURITY.md`, `docs/TEST_PLAN.md`, `docs/DEPLOYMENT_GUIDE.md`.
- Decisions: `docs/DECISIONS.md`.
- Skills actually used: `docs/SKILL_USAGE_LEDGER.md`.
- MCP availability/fallbacks: `docs/MCP_USAGE_LEDGER.md`.
- Assets/licences: `art-source/licenses/ASSET_ATTRIBUTION.md`.
- QA: `reports/QA_SUMMARY.md`; backup: `reports/BACKUP_RESTORE_REPORT.md`.
- Change history: `CHANGELOG.md`.

---

## 12. Recommended next steps

1. **Playtest** with 5–8 external players; record chapter durations, stuck points and puzzle hint
   usage. Do not add features before this.
2. **Stage the backend** in a new Supabase project; run the RLS matrix as anon/user A/user B; wire
   moderation server-side; add email confirmation and unsubscribe before any public form.
3. **Choose a host** for the static site and release ZIP; configure CSP/HSTS, real checksum and a
   download link only after the artifact is final.
4. **Accessibility pass**: axe + NVDA/VoiceOver, contrast, focus order, reduced motion, captions.
5. **Release engineering**: CI, signed build, installer, version tag, changelog freeze, off-machine
   backup.

Until then, the correct description is: **a complete local release candidate with a verified test
and recovery path, not a shipped product.**