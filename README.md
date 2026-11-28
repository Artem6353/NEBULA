# NEBULA — Echoes of the Lost Signal

An original atmospheric sci-fi exploration game built with **Godot 4.7.2** in a hybrid 2.5D style
(real 3D station geometry + 2D character animation, UI and effects), together with the
official universe website, a Supabase-compatible backend layer, documentation and an
automated quality pipeline.

> Working title. All names, characters, locations, art and audio in this repository are original
> and were produced for this project. Project rights are not transferred to third parties.

## Repository map

| Path | What lives there |
|---|---|
| `content/` | Single source of truth for game + site content (RU/EN JSON) |
| `game/` | Godot 4.7 project (typed GDScript, data-driven levels, headless tests) |
| `web/` | Next.js universe site (RU/EN, SSG) |
| `backend/` | Supabase-compatible migrations, RLS policies, local dev adapter |
| `art-source/` | GIMP `.xcf` and Blender `.blend` sources, exports, attribution |
| `tools/` | Content sync, asset build, QA and build scripts |
| `docs/` | Charter, GDD, PRD, architecture, art direction, security, test plan |
| `reports/` | Stage reports, QA summaries, ledgers |
| `builds/` | Release-candidate builds (not committed) |

## Quick start

```powershell
# 1. Sync canonical content into game and web
node tools/sync-content.mjs

# 2. Play the game (Godot 4.7.2)
game\run.ps1                  # opens the game in the editor
# or: & $env:GODOT_BIN --path game

# 3. Run headless game tests
node tools/test-game.mjs

# 4. Website
cd web; npm ci; $env:NEXT_PUBLIC_SITE_URL="http://127.0.0.1:4173"; npm run dev
# set NEXT_PUBLIC_SITE_URL for canonical/sitemap builds; unset is supported, with no sitemap
```

Current candidate artifact: `builds/NEBULA-windows-0.9.3-rc1.zip` (47,791,862 bytes, SHA-256
`A13A8F3ECF34B2F6B01AB59DF3FA65700D56B5088ADF81B5E7002DD6DABE9CB2`). Builds are not committed.
The immutable 0.9.2 artifact remains at `builds/NEBULA-windows-0.9.2-rc1.zip`.

## Status

**0.9.3-rc1 gameplay stabilization candidate (local only).** It is based directly on verified 0.9.2
commit `9a8fd80915217ed0bfbc37bfdbd3932573cda23c` and fixes the reported player grounding, pause
input/focus, and puzzle layout/input defects without adding gameplay. Start with:

- `reports/NEBULA_0.9.3_GAMEPLAY_FIXES.md` — reproduced defects, root causes and fixes;
- `reports/NEBULA_0.9.3_PHYSICS_AUDIT.md` — capsule/sprite grounding measurements;
- `reports/NEBULA_0.9.3_PUZZLE_QA.md` and `reports/NEBULA_0.9.3_PAUSE_UI_QA.md`;
- `reports/NEBULA_0.9.3_BUILD_REPORT.md` — artifact sizes/hashes and run evidence.

The 0.9.2 qualification reports remain in `reports/NEBULA_0.9.2_*` as historical evidence.

This is **not a 1.0 release** and is not published. The site download button stays disabled until
the owner supplies a public URL. See `reports/FINAL_PROJECT_REPORT.md` for the older 0.9.0 feature
matrix and its limitations.
