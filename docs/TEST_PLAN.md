# NEBULA — Test Plan and Evidence

## 1. Test strategy

The project has four layers, each with a different failure in mind:

| Layer | Tool | Catches |
|---|---|---|
| Content | Node validators | broken ids, missing locales, wrong answer shapes, level links |
| Game | Godot headless | puzzle logic, saves, chapter transitions, door gating, UI construction |
| Web | Playwright + tsc | missing routes, broken assets, layout overflow, accessibility basics, copy/checksum drift |
| Backend | Node HTTP tests + PGlite | API contract, validation, CORS, rate/size limits, RLS and constraints |

No layer claims to prove the others. A green Godot run does not prove the site; a green Playwright
run does not prove RLS.

## 2. Commands

```powershell
# content
node tools/sync-content.mjs
node tools/validate-content.mjs
node tools/check-locales.mjs

# game
cd D:\NEBULA\game
& "C:\Users\artem\Desktop\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . res://tests/test_scene.tscn

# web
cd D:\NEBULA\web
npm run build
npx tsc --noEmit
npx playwright test
npx playwright test tests/screenshots.spec.ts

# backend
cd D:\NEBULA\backend
npm test
```

The Godot console binary is required; the non-console executable returns no usable log on Windows.
The test scene is `tests/test_scene.tscn` (not `test_runner.tscn`).

## 3. Content validation

`validate-content.mjs` checks:

- 3 chapters, each with 4 beats and 3 locations;
- 8 puzzles, unique ids, known mechanics, answer/config shape per mechanic;
- 12 artifacts and 14 logs, unique ids, RU/EN text;
- 3 level JSON files, valid extents, interactables, doors, triggers, chapter transitions, puzzle
  consoles;
- every referenced character/location/puzzle id resolves.

`check-locales.mjs` checks 113 UI keys in RU and EN, no empty values, and reports literal keys
referenced from GDScript. Current result:

```text
content validation OK: 3 chapters, 8 puzzles, 12 artifacts, 14 logs, 3 levels
locales: 113 keys, 67 literal keys referenced
```

The literal-key count is not a coverage percentage; dynamic keys are resolved at runtime.

## 4. Godot headless suite

`tests/test_runner.gd` builds the real scenes and runs **70 checks**:

- content loading and chapter shape;
- all 8 puzzle solvers (including reset and solved-once behaviour);
- Echo Pulse charge spend/recharge/radius;
- save slots, autosave, corrupt-save rejection, atomic write;
- settings defaults and language switching;
- level geometry, doors, locked-door refusal, solved-door opening;
- chapter transition and HUD construction;
- gameplay integration: player spawn, world build, interactables, doors, puzzle host, chapter 2 load.

Latest result:

```text
TESTS: 70 checks, 0 failures
RESULT: PASS
```

Engine exit code is **not a reliable pass signal**: a direct run returned 0 once, while the
wrapper run reproduced the usual shutdown diagnostic (`4 ObjectDB instances leaked`, `2 resources
still in use`) and a non-zero engine status. This is an engine-shutdown leak, not a failed check.
The authoritative line is `RESULT: PASS`; `tools/test-game.mjs` maps a genuine `RESULT: PASS` to
exit 0 and a failed result to exit 1. The leak count is not treated as zero and should be cleaned
up before a long-running release.

## 5. Web suite

`npx tsc --noEmit` is the type gate; latest run produced no output and exit 0.

Playwright specs:

| Spec | Tests | Coverage |
|---|---|---|
| `routes.spec.ts` | 32 | 16 paths × 2 locales: 200, one `h1`, title, `lang`, no broken images/assets |
| `content.spec.ts` | 5 | artifact count, encyclopedia expand, media 10/3, checksum/size, chapter beats/rooms/puzzles |
| `navigation.spec.ts` | 5 | locale switch, chapter link, mobile nav, root redirect, 404 |
| `quality.spec.ts` | 7 | overflow at 320/768/1440 on 4 pages, skip link, alt text, heading order |
| `screenshots.spec.ts` | 17 | 14 desktop + 3 mobile review images |
| **Total** | **66** | |

Latest result: **66 passed**. Screenshots are written to `reports/screenshots/`; they are review
artifacts, not pixel-diff baselines. There is no visual regression tolerance because the site is
still being iterated.

Build evidence: `npm run build` exports 37 static pages, `web/out/` 237 files / ~14.7 MB.

## 6. Backend suite

`npm test` runs two files:

### API (9 tests)

- health count;
- create pending post and approve it;
- pending post is not publicly readable before approval;
- read one approved post;
- duplicate report returns 409;
- CORS allows a configured origin and rejects another;
- 413 on oversized body;
- 405 on wrong method;
- 404 on unknown endpoint.

### Schema/RLS (9 tests, PGlite)

- approved posts are public, pending are not;
- author sees own pending, other user does not;
- client cannot insert an approved post;
- client cannot self-approve via update;
- profile ownership and handle constraint;
- save isolation between two users;
- feedback/newsletter write-only;
- one report per user/post;
- `updated_at` trigger.

Latest result: **18 passed**.

PGlite is Postgres compiled to WASM, not Supabase. It executes the real migration and a minimal
`auth.users` / `auth.uid()` shim, so it tests SQL and policy logic, not JWT issuance, network
policy, storage or the Supabase dashboard.

## 7. Build verification

| Artifact | Check | Result |
|---|---|---|
| `builds/windows/NEBULA.exe` | file exists, PE x64, embedded PCK export log | 119,089,528 bytes |
| `builds/NEBULA-windows.zip` | unzip listing contains `NEBULA.exe` | 47,787,595 bytes |
| ZIP SHA-256 | `Get-FileHash` | `49f08a2c6e27fbaf97571ca852fd1f904095b2b8800cbc05d5c109d73f99f6c7` |
| Exported EXE | `--headless --quit` smoke | exit 0 |
| Web export | build log 37/37 pages | success |
| Web typecheck | `tsc --noEmit` | exit 0 |

The EXE was not launched on a clean Windows VM without Godot installed; the export embeds the PCK
and the headless smoke test is the only automated launch check.

## 8. Manual review

Performed:

- full desktop screenshots of every major page;
- mobile screenshots of home, chapter and downloads;
- visual inspection of grids, orphan cards, header alignment, audio players, long code lines;
- in-game walkthrough of chapter 1 and headless transitions through chapter 2;
- settings/language/save menu inspection;
- keyboard focus and skip-link checks in the browser.

Not performed:

- external playtest or timed 60–120 minute run;
- screen-reader session (NVDA/VoiceOver);
- controller matrix (only a standard XInput device);
- low-end GPU profiling or 60 fps measurement;
- Linux/macOS launch;
- real Supabase staging run;
- accessibility audit with automated axe.

## 9. Flakiness and determinism

- Playwright runs with 4 workers; 38 workers caused root-redirect flakiness and was rejected.
- Root redirect uses a 20 s wait for the locale URL.
- Screenshot tests use `document.fonts.ready`; system font availability differs by machine.
- The 404 test requires a server that returns a real 404 (the custom Node static server), not
  Python's `http.server`, whose error page confused the assertion.
- Godot tests set puzzle targets directly for the rotate-grid case; a headless input simulation
  hung and is not used.
- Audio synthesis and art composition are deterministic enough for review, not byte-for-byte
  reproducible on every machine.

## 10. Release gate

A release candidate is acceptable when:

1. content validation and locale check pass;
2. Godot reports 0 failures (ignore the shutdown leak exit code);
3. `tsc` passes and all Playwright tests pass;
4. backend 18 tests pass;
5. the ZIP checksum in `web/content/build.json` matches the actual file;
6. a backup exists and a restore was rehearsed;
7. the final report lists known gaps.

All seven were met for the local candidate; the public-release gate additionally requires external
playtesting and a staging security run.