# NEBULA 0.9.2 — Release Qualification

**Candidate:** `0.9.2-rc1`  
**Date:** 2026-11-28  
**Branch:** `quality/nebula-0.9.2-release-qualification`  
**Baseline / verified 0.9.1 commit:** `880df0eecad38b9ca13c06d28a2b7a008540c3d6`  
**Engine:** Godot `4.7.2.stable.official.ed1daf0bf`  
**Target:** Windows 10 x64, Intel i5-8400, 16 GB RAM, GeForce GTX 1050 2 GB  
**Status:** release candidate qualified for **human playtest**, not release-ready, **not 1.0**.

## 1. Decision

The automated gates and the real Windows artifact are in place. The candidate is suitable for the
human playtest in `NEBULA_0.9.2_HUMAN_PLAYTEST_CHECKLIST.md`, but it must not be called a finished
release yet. The remaining gaps are human execution, clean-machine verification, a real hosting
decision and verification of the editable art sources. None of those can be replaced by a test log.

**Recommendation:** run the human checklist on the exact ZIP below. If it passes, fix only defects
found there, rebuild, and issue a new candidate. Do not promote to 1.0 from this evidence alone.

## 2. Scope

In scope: preserve the verified 0.9.1 baseline, produce and run a real Windows x64 build outside the
repository, fix release-blocking website defects, audit art sources and runtime assets, measure
runtime frame time, test legacy saves, update documentation, and create a reviewable commit on a
separate branch.

Out of scope and not done: gameplay additions, new content, balance changes, publishing, merging
`main`, opening a pull request, deploying the site, remote Supabase/DB changes, deleting old builds
or backups, and overwriting `.blend`/`.xcf` originals.

## 3. Gate matrix

| Gate | Result | Evidence |
|---|---|---|
| 0.9.1 baseline preserved | **PASS** | Commit `880df0e…` still present; recovery ZIP hash matches `dae92ca3…`; both old build artifacts preserved. |
| Canonical content / progression | **PASS** | Duplicate `chapter-end` triggers fixed in canonical and generated chapter 1/2 JSON; Godot data/progression suite passes. |
| Godot automated suite | **PASS** | **179 checks, 0 failures**. `reports/godot-tests.log`. |
| Backend automated suite | **PASS** | **20/20** tests, including RLS and schema checks. |
| Windows export | **PASS** | x86_64 release EXE, embedded PCK, version `0.9.2.0`, **119,088,776 bytes**. |
| ZIP packaging | **PASS** | Four intended files, **47,789,424 bytes**, SHA-256 `2a8352e4…`; no test harness markers. |
| Standalone launch outside repo | **PARTIAL** | Extracted ZIP at `D:\NEBULA-build-test\final-extracted`; menu rendered, headless exit 0, graceful close. No clean machine. |
| Legacy save compatibility | **PARTIAL** | Preserved 0.9.1 chapter-2 autosave loaded in the exported RC; backup written; no human save-path exercise. |
| Website build / release audit | **PASS (local)** | 37 static pages; **79/79 Playwright tests**; typecheck/build pass; 32 sitemap URLs; custom 404; no fake domain. |
| Runtime performance | **PASS (sampled)** | Exported measurement build: 645–894 FPS in chapters, P95 **1.39 ms**; see report for the `vsync` and instrumentation caveats. |
| Art runtime payload | **PASS with finding** | 10 valid GLBs / 3,688 triangles; runtime textures 607 KB; source provenance finding below. |
| Human playthrough | **NOT RUN** | Every checklist item is `NOT RUN`; no human PASS is claimed. |
| Clean-machine execution | **NOT RUN** | No second machine / fresh Windows profile. |
| Hosting / public download | **NOT RUN** | Download remains intentionally disabled; no deployment. |

`PARTIAL` means the automated evidence exists but the required human or environmental condition does
not. `PASS (local)` means the site is proven as a local static export, not as a hosted production site.

## 4. Defects found and resolved in this candidate

| ID | Severity | Finding | Resolution |
|---|---|---|---|
| Q-01 | High | Canonical chapter 1 and 2 levels reused trigger id `chapter-end`, so trigger ids were not unique across chapters; this risked ambiguous transition/finale activation and broke the uniqueness invariant. | Renamed to `chapter-1-end` / `chapter-2-end` in canonical and generated files; regression checks pass. |
| B-01 | Medium | The first export accidentally included `tests/test_runner.gdc`. | Preset `exclude_filter="tests/*"`; rebuilt; no harness strings in the shipped EXE. |
| W-01 | High | Localized pages produced nested/duplicate document structure and the locale language was on an inner `div`; the root 404 could emit a second `<html>`/`<body>`. | Route groups with `app/[locale]/layout.tsx` and `app/(root)/layout.tsx`; language now on exactly one `<html>`; dedicated branded `404.html`. |
| W-02 | High | Metadata/sitemap could fall back to `nebula.local`, a fabricated production domain. | `NEXT_PUBLIC_SITE_URL` is authoritative; unset means empty sitemap/no sitemap line; no fake domain in output. |
| W-03 | Medium | 404 page had no document language and was not reliably served from the export. | Self-contained `public/404.html` with `lang="ru"`, copied by `scripts/postbuild.mjs`; verified one `<html>`/`<body>`. |
| W-04 | Medium | Nine portrait PNGs shipped at ~7.06 MB total on the characters page. | WebP derivatives with alpha, mapped in `lib/content.ts`: **744,346 bytes** total (89% smaller); visual check passed. |
| P-01 | Low | No repeatable runtime measurement harness existed. | Added `game/tests/perf_probe.*`; excluded from the release; evidence JSON retained. |

## 5. Open findings / release blockers

### Blocker 1 — Human playthrough (must be executed)

The automated suite proves data, progression logic, saves and selected scenes. It does **not** prove
that a person can start a new game, move Kai comfortably, solve all eight puzzles, read all dialogue,
use journal/inventory, recover a save, use pause/settings, play with keyboard and gamepad, reach the
finale and see all three endings. Use the checklist; attach screenshots and logs.

### Blocker 2 — Clean-machine run

The artifact was extracted and launched on the build machine only. Test on a machine/profile without
Godot, the repository, or prior `%APPDATA%` data; verify the Visual C++ runtime assumption, SmartScreen
behavior and save-directory creation. The packaged README already says this was not done.

### Blocker 3 — Hosting decision and real host verification

`web/out/` is a valid local static export, but no host was selected. A production host must preserve
dotted RSC filenames, directory indexes, `404.html` and trailing slashes, and must add security
headers (the static export cannot). The download is deliberately disabled until the owner supplies a
public URL. Do not publish a checksum-only page as if the ZIP were downloadable.

### Blocker 4 — Art source provenance

Runtime GLBs are valid and small. The `.blend` is a three-frame zstd container with a nonstandard
12-byte header (`BLENDER17-01v0503REND`); after decompressing all frames it does contain `DNA1`/`ENDB`,
but Blender is not installed and the file has not been opened. The three `.xcf` files have a
`gimp xcf v011` header, but GIMP is not installed. Do not claim the editable sources were validated
or that the attribution's exact application versions were verified. See the art audit.

### Accepted risks

- The release is unsigned; SmartScreen/antivirus behavior is untested.
- VSync is requested but the NVIDIA driver still presents an uncapped rate; the performance claim is
  about frame-time headroom, not a proven 60 Hz presentation lock.
- The static export keeps unused portrait PNGs in `web/public`; they are not referenced, so this is
  deployment weight, not page weight.
- The game is not feature-complete for 1.0 and this candidate intentionally adds no gameplay.

## 6. Evidence index

| Evidence | Location |
|---|---|
| Godot suite log (179/0) | `reports/godot-tests.log` |
| Build artifact and hashes | `reports/NEBULA_0.9.2_BUILD_REPORT.md` |
| Human checklist (all NOT RUN) | `reports/NEBULA_0.9.2_HUMAN_PLAYTEST_CHECKLIST.md` |
| Website audit | `reports/NEBULA_0.9.2_WEB_RELEASE_AUDIT.md` |
| Art audit | `reports/NEBULA_0.9.2_ART_ASSET_AUDIT.md` |
| Performance | `reports/NEBULA_0.9.2_RUNTIME_PERFORMANCE.md` |
| Screenshots and raw JSON | `reports/evidence/0.9.2/` |
| Recovery ZIP | `D:\NEBULA-backups\2026-11-28-1707-nebula-0.9.1-pre-audit.zip` (SHA-256 `dae92ca30d21ef6aed7aed5a2409eab2421592b95b8663a33ee8ab2ed26f8407`) |
| Isolated extracted build | `D:\NEBULA-build-test\final-extracted` |

## 7. Verification commands

```powershell
node tools/test-game.mjs
cd backend; npm test
cd ..\web; npx tsc --noEmit; npx playwright test
```

Expected current results: Godot `179 checks, 0 failures`; backend `20/20`; web `79 passed`.

## 8. Final assessment

0.9.2 is a credible **release candidate** for the next human QA round. It is not 1.0-ready, not
publicly released, and not proven on a clean machine. The highest-value next action is the human
checklist on the exact hash in the build report, followed by a clean-machine run and an art-source
open/export check.
