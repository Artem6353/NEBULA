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
cd web; npm ci; npm run dev    # http://localhost:3000
```

## Status

See `reports/FINAL_PROJECT_REPORT.md` for the verified feature matrix, test evidence and
the list of known limitations. Nothing in this repository is published.
