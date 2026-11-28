# NEBULA — Architecture and Product Decisions

Format: decision, context, choice, consequence. Dates are project-phase labels, not external
commit dates.

## ADR-001 — Godot 4.7.2, GL Compatibility

**Context:** a solo-scale 2.5D game must run on ordinary Windows machines and be scriptable
headlessly.

**Decision:** Godot 4.7.2 stable, `gl_compatibility` renderer, 1920×1080 reference, 1280×720 window.

**Consequences:** broad GPU support and fast iteration; fewer high-end rendering features. The
console binary is required for usable Windows logs. Export templates must match the engine version.

## ADR-002 — Code-built scenes, one main scene

**Context:** per-room `.tscn` files would duplicate level data and drift from JSON.

**Decision:** one `main.tscn`; rooms, props, interactables and UI are constructed by scripts from
content JSON.

**Consequences:** content and layout stay in sync; the editor is less useful for hand placement;
scene construction errors appear at runtime and must be covered by headless tests.

## ADR-003 — Hybrid 2.5D, fixed side camera

**Context:** full 3D characters would exceed the art budget; pure 2D would lose the station's depth.

**Decision:** 3D modular rooms, 2D character sprites, 2D UI, fixed cinematic side camera with soft
horizontal follow.

**Consequences:** readable silhouettes and cheap animation; the camera cannot rotate, and props
must be designed for one view.

## ADR-004 — JSON content, one-way sync

**Context:** the game and site need identical names, counts and chapter facts.

**Decision:** `content/` is the only authoring source. `sync-content.mjs` copies it to
`game/data/` and `web/content/`; validators gate the copy.

**Consequences:** no CMS and no runtime database; edits require a rebuild. Direct edits to generated
folders are forbidden by convention and caught by review, not by the type system.

## ADR-005 — Eight puzzle mechanics, not eight bespoke scripts

**Context:** a short game needs variety without eight unrelated code paths.

**Decision:** a `PuzzleBase` contract and a `PuzzleFactory` map eight mechanics to eight scripts;
puzzles share the host, hint, reset and solve flow.

**Consequences:** consistent UX and testability; puzzles within a family feel related, and new
mechanics require a factory entry plus tests.

## ADR-006 — Three save slots plus autosave, JSON

**Context:** players need manual control and checkpoint safety without a database.

**Decision:** 3 manual slots, one autosave, JSON in `user://saves/`, temp-write + rename.

**Consequences:** simple, inspectable saves; no encryption or cloud sync; a tampered save is a local
cheat, not a security boundary.

## ADR-007 — No third Echo charge

**Context:** a third charge/upgrade was considered to deepen exploration.

**Decision:** ship 2 charges and a fixed 13-unit radius; document the upgrade as not implemented.

**Consequences:** the GDD and HUD match the build; the design loses a progression beat. This was a
deliberate correction after the GDD claimed an upgrade that did not exist.

## ADR-008 — Static Next.js export, no server runtime

**Context:** the site is a bilingual archive, not a personalized app; hosting should be trivial and
the attack surface small.

**Decision:** `output: 'export'`, server components, no API routes, no cookies, no runtime fetch.

**Consequences:** any static host works and tests are deterministic; no live community, search or
newsletter form. The backend remains a separate, unwired service.

## ADR-009 — Hand-written CSS, system fonts

**Context:** a distinctive archive look and no external font/licence dependency.

**Decision:** CSS tokens and hand-written layout; Bahnschrift/Segoe UI/Cascadia Mono system stacks.

**Consequences:** full visual control and no font download; rendering differs slightly across
Windows versions, and screenshots are machine-dependent.

## ADR-010 — Local adapter + PGlite for backend evidence

**Context:** no production Supabase project may be created, but the schema and RLS still need tests.

**Decision:** dependency-free Node adapter implementing the contract, plus PGlite applying the real
migration for policy tests.

**Consequences:** real SQL is exercised without cloud credentials; PGlite is not Supabase and does
not prove JWT, network or staging behavior. The adapter is not auth.

## ADR-011 — RLS default deny with explicit grants

**Context:** Supabase exposes the public schema through PostgREST; permissive defaults are dangerous.

**Decision:** enable RLS on every table, revoke all, grant only required verbs, write explicit
policies with `auth.uid()`.

**Consequences:** strong default posture and testable policy matrix; service-role operations remain
outside these policies and must be reviewed separately.

## ADR-012 — Community is a statement, not a live feed

**Context:** a real community needs auth, moderation, abuse handling and hosting; none were in scope.

**Decision:** the site explains that the channel is closed; the backend is staging-ready but not
called.

**Consequences:** no fake activity, no dead form, no moderation burden. The community feature is
visibly unfinished rather than falsely live.

## ADR-013 — No analytics, no third-party scripts

**Context:** the project handles no personal data on the static site and should not add trackers.

**Decision:** no analytics, ads, embeds or remote fonts.

**Consequences:** no traffic data and no A/B testing; privacy is simple and the site is fast.

## ADR-014 — Windows x64 only for this candidate

**Context:** export templates and testing time are finite; the target audience uses Windows.

**Decision:** export Windows x64 only; keep the source engine-portable.

**Consequences:** no Linux/macOS binaries and no console certification; cross-platform claims are
limited to source portability.

## ADR-015 — GitHub is source hosting, not a release

**Context:** the owner created a dedicated repository.

**Decision:** push the source and docs there; do not create releases, store listings, domains or
deploy the site/backend from it without explicit approval.

**Consequences:** the code is backed up off-machine; the game/site remain local until a separate
release decision.

## ADR-016 — Backup before history, never overwrite

**Context:** the project has one copy on one disk and no commits initially.

**Decision:** create a versioned ZIP outside the repository, with a SHA-256 manifest and a restore
rehearsal on an isolated copy; never delete an older backup.

**Consequences:** recoverability is proven; disk usage grows; backup location must be documented
and protected.
