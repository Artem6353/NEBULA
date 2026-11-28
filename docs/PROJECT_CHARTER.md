# NEBULA — Project Charter

## 1. Purpose

Build an original, self-contained indie game and its universe website as a real product candidate:
a 60–120 minute atmospheric sci-fi exploration game in a hybrid 2.5D style, a bilingual universe
site, a Supabase-compatible backend layer, documentation and an automated quality pipeline.

## 2. Non-goals

- No publishing, deploying, remote repository creation or cloud resource creation.
- No changes to the owner's existing projects (AniNova, Kino, CodeCraft, AtlasOfUnwrittenPaths),
  production Supabase, production Upstash, Vercel/Netlify projects or domains.
- No combat system, no multiplayer, no monetisation, no live-service features.
- No copied assets, characters or franchise elements.

## 3. Success criteria (verified, not assumed)

| Area | Criterion | Evidence |
|---|---|---|
| Game | Starts, is playable end to end, three chapters, eight puzzles | headless test run + exported build |
| Game | Movement, Echo Pulse, interaction, saves, settings, RU/EN | automated tests + manual run |
| Art | Original GIMP `.xcf` sources and Blender `.blend` sources, GLB/PNG exports | files on disk + attribution ledger |
| Site | 16 routes per locale, RU/EN, static build, responsive, accessible | `next build` output + browser checks |
| Backend | Schema, migrations, RLS, local adapter; production untouched | SQL files + local adapter tests |
| Quality | Game tests, web build, link/integrity tests, export | `reports/QA_SUMMARY.md` |
| Ecosystem | Skills and MCP usage recorded truthfully | usage ledgers |

## 4. Constraints

- Isolated directory `D:\NEBULA`; local git only; secrets never committed.
- Windows x64 host, Godot 4.7.2, Blender 5.3.0, GIMP 3.2.6, Node 24, Python 3.13.
- Time-boxed delivery: functional systems before decorative documentation.

## 5. Ownership

Project owner: the user. Rights are not transferred to third parties (`LICENSE.md`).
Integration lead: the main agent; every subagent output is reviewed before acceptance.