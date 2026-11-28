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

Current release artifact: `builds/NEBULA-windows-0.9.2-rc1.zip` (47,789,424 bytes, SHA-256
`2a8352e4af1a30b1bf18ec402fe4529481d834664ea9f2315a5a5c4e93e70b72`). Builds are not committed.

## Status

**0.9.2-rc1 release candidate (local only).** The verified 0.9.1 baseline is commit
`880df0eecad38b9ca13c06d28a2b7a008540c3d6`; 0.9.2 qualifies a Windows build and fixes release
blockers without adding gameplay. Start with:

- `reports/NEBULA_0.9.2_RELEASE_QUALIFICATION.md` — gate matrix and recommendation;
- `reports/NEBULA_0.9.2_BUILD_REPORT.md` — artifact sizes/hashes and run evidence;
- `reports/NEBULA_0.9.2_HUMAN_PLAYTEST_CHECKLIST.md` — the checks a human must still execute;
- `reports/NEBULA_0.9.2_WEB_RELEASE_AUDIT.md` and `reports/NEBULA_0.9.2_ART_ASSET_AUDIT.md`;
- `reports/NEBULA_0.9.2_RUNTIME_PERFORMANCE.md` — measured frame times on the target PC.

This is **not a 1.0 release** and is not published. The site download button stays disabled until
the owner supplies a public URL. See `reports/FINAL_PROJECT_REPORT.md` for the older 0.9.0 feature
matrix and its limitations.
