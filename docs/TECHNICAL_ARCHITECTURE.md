# NEBULA — Technical Architecture

## 1. System context

```text
 content/  (single source of truth, RU/EN JSON)
    │
    ├── tools/sync-content.mjs ──► game/data/  ──► Godot 4.7.2 game ──► Windows x64 build
    │                          └─► web/content/ ──► Next.js static export ──► web/out/
    │
    └── tools/validate-content.mjs + check-locales.mjs (CI-style gates)

 backend/migrations ──► Supabase Postgres (staging only, not provisioned)
 backend/local/server.mjs ──► local HTTP adapter for development/tests
```

The game and the site are deliberately separate runtimes. They share content, not code. The site
cannot mutate game saves, and the game makes no network requests.

## 2. Runtime versions

| Component | Version | Evidence |
|---|---|---|
| Godot | 4.7.2 stable (console binary) | export log, `project.godot` |
| Blender | 5.3.0 | `art-source/blender/modules.blend` |
| GIMP | 3.2.6 | `.xcf` sources |
| Node.js | 24.14.1 | `node --version` |
| Python | 3.13.12 | `python --version` |
| Next.js | 16.4.6 (Turbopack) | build log |
| React | 19 | `web/package.json` |
| Playwright | 1.65.1 | `web/package.json` |
| PGlite | 0.6.1 | backend dev dependency; test only |

## 3. Repository map

```text
D:\NEBULA
├── content/                 authoring source (game.json, puzzles.json, levels/, characters.json, …)
├── game/                    Godot project
│   ├── autoload/            GameState, SaveManager, AudioManager, Loc, Router
│   ├── data/                generated JSON copied from content/
│   ├── scripts/
│   │   ├── main.gd          composition root, chapter loading, interaction routing
│   │   ├── player/          CharacterBody3D controller, fixed camera rig
│   │   ├── puzzles/         base, factory, host and 8 mechanic scripts
│   │   ├── ui/              HUD, menu, settings, journal, dialogue, theme
│   │   └── world/           level builder, interactables, doors, triggers
│   ├── assets/              sprites, icons, models, audio, fonts
│   ├── tests/               70-check headless runner
│   └── export_presets.cfg   Windows Desktop preset, embedded PCK
├── web/                     Next.js App Router site, static export
│   ├── app/[locale]/        16 routes per locale
│   ├── components/          server components + locale switch
│   ├── content/             generated JSON, build.json
│   ├── lib/                 typed content loaders, i18n, asset mapping
│   ├── public/              images, audio, downloadable build metadata
│   └── tests/               Playwright specs + static server
├── backend/                 SQL migration, local adapter, API tests
├── art-source/              XCF, blend, export pipeline scripts, exported PNG/GLB
├── docs/                    this documentation set
├── reports/                 QA, screenshots, final report, logs
├── builds/                  local release artifacts (git-ignored)
└── tools/                   sync, validation, locale check, audio/icon generators
```

## 4. Game architecture

### 4.1 Composition root

`game/main.tscn` contains a single root node with `scripts/main.gd`. The scene is built at runtime:
the UI is instantiated, the player and camera are created, and the active chapter's level JSON is
passed to `LevelBuilder`. There are no per-room `.tscn` files to drift out of sync with content.

`main.gd` owns:

- chapter load/unload and checkpoint transitions;
- interaction routing (terminals, doors, pickups, recharge nodes);
- HUD/journal/dialogue wiring;
- pause/menu/settings and language switching;
- ending selection and return to menu.

### 4.2 Autoloads

| Autoload | Responsibility | Key invariant |
|---|---|---|
| `GameState` | content arrays, language, progress, flags, settings | one runtime owner; content is read-only |
| `SaveManager` | 3 slots + autosave, atomic JSON writes, metadata | write temp, rename, never partial-save |
| `AudioManager` | 5 buses, ambience crossfade, SFX pool | no audio node leaks on chapter change |
| `Loc` | dotted-key UI strings from `locales/*.json` | missing key returns the key, never empty |
| `Router` | chapter/checkpoint routing helpers | chapter ids validated against content |

### 4.3 Data flow

```text
content/*.json
  └─ sync-content.mjs ─► game/data/*.json
       └─ GameState._ready() loads arrays
            ├─ LevelBuilder reads level JSON (rooms, props, interactables, door links)
            ├─ PuzzleHost reads puzzles.json config by id
            └─ UI reads characters/locations/artifacts/story/encyclopedia
```

Content is never written at runtime. Progress is written only through `SaveManager`.

### 4.4 Puzzle contract

`PuzzleBase` defines the shared contract: `setup(config)`, `_check()`, `solved` signal,
`get_hint()`, and a non-punishing reset. `PuzzleFactory.create(mechanic)` maps the eight
mechanic IDs to scripts:

| Mechanic ID | Script | Interaction |
|---|---|---|
| `rotate-grid` | `rotate_grid_puzzle.gd` | rotate cable tiles to connect source/sink |
| `sequence-entry` | `sequence_entry_puzzle.gd` | enter a four-digit code |
| `sliders` | `sliders_puzzle.gd` | match three frequency bands |
| `light-mix` | `light_mix_puzzle.gd` | set RGB channels |
| `valve-network` | `valve_network_puzzle.gd` | toggle neighbours to open all rows |
| `sequence-match` | `sequence_match_puzzle.gd` | repeat a symbol sequence |
| `rotate-rings` | `rotate_rings_puzzle.gd` | align three rings |
| `timing` | `timing_puzzle.gd` | hit a moving marker three times |

### 4.5 Camera and rendering

- Renderer: `gl_compatibility` for broad Windows GPU support.
- Reference viewport 1920×1080; window 1280×720; `canvas_items` stretch.
- Fixed side camera with soft follow and room framing (`camera_rig.gd`).
- 3D station geometry from modular GLB pieces; character is a `Sprite3D` with nearest filtering.
- 2D UI is a `CanvasLayer`; no viewport scaling hacks.

### 4.6 Saves and settings

- Save payload: version, chapter/checkpoint, solved puzzles, artifacts, logs, visited locations,
  flags, play time, ending, language, echo charges, timestamp, label, position.
- `user://saves/slot_1..3.json` and `autosave.json`; `user://settings.cfg`.
- Newer save versions load best-effort with a warning; corrupt JSON fails cleanly and leaves the
  file untouched.
- Settings are applied live (audio buses, text scale, subtitles, reduced motion, fullscreen).

### 4.7 Input

Actions: `move_left`, `move_right`, `jump`, `interact`, `echo_pulse`, `journal`, `pause`,
`toggle_language`. Keyboard and gamepad bindings are defined in `project.godot`; the settings
screen allows rebinding and persists changes. Controller focus is explicit for menus.

## 5. Content pipeline

```powershell
node tools/sync-content.mjs       # content/ -> game/data/ + web/content/
node tools/validate-content.mjs   # references, counts, answers, level links
node tools/check-locales.mjs      # 113 UI keys, RU/EN parity, literal key references
```

Guarantees:

- Every chapter location/puzzle id exists.
- Every puzzle answer/config shape matches its mechanic.
- Every level references existing props and doors.
- RU/EN objects have both languages; no empty strings.
- Site and game receive identical content in one command.

The sync is one-way. Editing `game/data/` or `web/content/` directly is an error; validation catches
unknown ids but not hand-edited prose, so the rule is documented and enforced by review.

## 6. Web architecture

- Next.js App Router, React Server Components by default.
- `output: 'export'`, `trailingSlash: true`, unoptimized images; no server runtime.
- Locale segment `[locale]` with `generateStaticParams` for `ru` and `en`.
- Typed loaders in `web/lib/content.ts` read generated JSON at build time.
- `asset()` maps content paths to browser formats (locations `.webp`, portraits/icons `.png`).
- `web/app/[locale]/layout.tsx` sets `lang`, metadata, header/footer and skip link.
- Hand-written CSS in `web/app/globals.css` with design tokens; no CSS framework.
- Static server for tests: `web/tests/server.mjs` (port 4173).

### 6.1 Rendering and caching

All pages are static. There is no API route, cookie, session or personalization. This keeps the
site deployable to any static host and makes the browser tests deterministic. The backend is a
separate, optional service and is not called by the static build.

### 6.2 SEO and accessibility

- Per-page metadata, canonical URLs and `hreflang` alternates.
- `sitemap.xml` and `robots.txt` generated as static routes.
- Semantic landmarks, one `h1` per page, skip link, visible `:focus-visible`, alt text on images.
- `prefers-reduced-motion` disables non-essential transitions.
- Language switch preserves the current path.

## 7. Backend architecture

```text
Browser / game client (future)
        │  HTTPS + Supabase JWT
        ▼
Supabase Postgres  ── RLS ──► profiles, posts, reports, feedback, newsletter, saves
        ▲
        │ service role (server only)
Moderation worker (not implemented as a deployed service)
```

The local adapter is a separate implementation of the same HTTP contract, backed by an atomic JSON
file. It exists so the contract and validation can be tested without Docker or cloud credentials.
It is not an auth boundary and binds to loopback only.

See `docs/API_CONTRACT.md`, `docs/DATA_MODEL.md` and `docs/SECURITY.md`.

## 8. Build and release

```powershell
# game
& $godot --headless --path D:\NEBULA\game --export-release "Windows Desktop" D:\NEBULA\builds\windows\NEBULA.exe

# web
cd D:\NEBULA\web
npm run build

# tests
cd D:\NEBULA\game
& $godot --headless --path . res://tests/test_runner.tscn
cd D:\NEBULA\web
npx playwright test
cd D:\NEBULA\backend
npm test
```

The game build embeds the PCK; the ZIP contains `NEBULA.exe` only. The site export is a directory
of static files in `web/out/`. No CI service is configured; commands are run locally and logged in
`reports/`.

## 9. Failure modes and boundaries

| Failure | Detection | Behaviour |
|---|---|---|
| Content JSON missing/invalid | validator, `GameState` warning | empty array; game still boots |
| Puzzle id not found | validator + PuzzleHost guard | console skipped, no crash |
| Save directory unavailable | `SaveManager` error signal | save fails cleanly; no partial file |
| Corrupt save | JSON parse check | load returns false; file preserved |
| Missing asset | Godot import log / Playwright 404 test | fallback or visible alt text; tests catch |
| Static server path wrong | Playwright webServer | test run fails fast |
| RLS misconfiguration | schema tests as anon/authenticated | insert/select denied or test fails |

## 10. Deliberate exclusions

No ECS framework, no dialogue graph runtime, no save encryption, no telemetry, no service worker,
no SSR, no ORM. Each would add a dependency and a failure surface without serving the current
scope. The trade-off is recorded in `docs/DECISIONS.md`.