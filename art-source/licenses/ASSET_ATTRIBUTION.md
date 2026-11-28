# Asset Attribution and Licensing

**Project:** NEBULA — Echoes of the Lost Signal
**Copyright:** © 2026, all rights reserved. See `LICENSE.md`.
**Scope:** every asset shipped in `game/`, `web/public/`, `art-source/exports/` and `builds/`.

## 1. Original work

The following were created specifically for NEBULA and are not derived from any existing game,
film, book, photograph or music catalogue:

- all GDScript, TypeScript, SQL, CSS, HTML, Python and shell code;
- the story, dialogue, logs, encyclopedia, devlog and site prose (RU and EN);
- the character designs, portraits, location plates, logo, icons, UI kit and OG card;
- the Blender modular station kit and its GLB exports;
- the procedurally synthesized ambience and sound cues;
- the GIMP `.xcf` source files and their layer exports.

No third-party image, texture, 3D model, font file, sound sample, music track, voice recording or
stock illustration is bundled.

## 2. Asset inventory

| Group | Count | Source | Runtime copies |
|---|---|---|---|
| Character poses | 5 + atlas | `art-source/gimp/character_sheet.xcf` | `game/assets/sprites/` |
| Portraits | 9 | procedural composition, exported PNG | `web/public/assets/portraits/` |
| Location plates | 10 | procedural composition, 1600×900 PNG | `game/assets/textures/`, WebP in web |
| Icons | 18 | vector-style drawings + `tools/gen_fork_icon.py` | `web/public/assets/icons/` |
| UI kit | 1 sheet | `art-source/gimp/ui_kit.xcf` | reference; UI is CSS/Control-based |
| Logo | mark + banner | `art-source/gimp/logo.xcf` | web and OG card |
| 3D modules | 10 GLB | `art-source/blender/modules.blend` | `game/assets/models/` |
| Audio | 3 loops + 9 cues | `tools/gen_audio.py` (numpy) | `game/assets/audio/` |
| Fork icon | 1 | `tools/gen_fork_icon.py` | web + `art-source/exports/icons/` |

Exact file lists are in `art-source/exports/` and the generated web/game asset folders.

## 3. Tools and licences

These tools were used to create or build the project; their licences apply to the tools, not to the
NEBULA assets:

| Tool | Version | Licence (as distributed) | Use |
|---|---|---|---|
| Godot Engine | 4.7.2 | MIT | engine and export |
| GIMP | 3.2.6 | GPL-3.0-or-later | `.xcf` sources |
| Blender | 5.3.0 | GPL-2.0-or-later | 3D kit and GLB export |
| Python | 3.13.12 | PSF-2.0 | tooling |
| Pillow | current environment | HPND | image composition and icon |
| NumPy | current environment | BSD-3-Clause | audio synthesis |
| Node.js | 24.14.1 | MIT | build/test runtime |
| Next.js | 16.4.6 | MIT | site framework |
| React | 19 | MIT | UI runtime |
| TypeScript | 5.x | Apache-2.0 | type checking |
| Playwright | 1.65.1 | Apache-2.0 | browser tests |
| PGlite | 0.6.1 | Apache-2.0 | SQL/RLS tests |

The authoritative dependency licences are in `web/package-lock.json`,
`backend/package-lock.json` and each package's own `LICENSE`. No dependency is vendored into the
source tree.

## 4. Fonts

The site uses system font stacks only:

- **Bahnschrift** / **Segoe UI** (Microsoft) for display/body on Windows;
- **Cascadia Mono** (Microsoft) for data/code;
- generic `system-ui`, `sans-serif`, `monospace` fallbacks elsewhere.

No font file is redistributed. The game uses Godot's default UI font and system fallbacks; no font
binary is committed. If the project is published on a platform without these fonts, the CSS
fallbacks apply and the visual result will differ slightly.

## 5. Audio

All WAV files are synthesized by `tools/gen_audio.py` from oscillators, filtered noise and
envelopes. No sample library, melody, field recording or voice is used. The generator and the
resulting files are original to this project.

## 6. AI assistance disclosure

The code, documentation and prose were produced with AI assistance under the project owner's
direction, then reviewed and tested locally. No AI-generated asset is a copy of a known work, and
no third-party licence is claimed for the original output. This disclosure is provided for
transparency; it does not transfer rights.

## 7. Redistribution

`LICENSE.md` reserves all rights. Do not redistribute the assets, source or builds without the
owner's permission. Third-party tools remain under their own licences; if you reuse a tool, comply
with that tool's licence.

## 8. Verification

- All 18 icons, 9 portraits, 10 location plates and 10 GLBs were checked for presence and non-zero
  size.
- The web build references only local assets; no remote image/font URL is used.
- No file in the repository contains a licence header claiming a third-party origin for an original
  asset.
- If a future asset is added, record it in this file **before** committing it.
