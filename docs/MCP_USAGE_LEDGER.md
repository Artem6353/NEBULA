# MCP Usage Ledger

**Purpose:** record which Model Context Protocol servers were actually available, which were used,
and where a fallback was necessary. This is a truthfulness ledger, not a feature list.

**Date:** 2026-11-28
**Workspace:** `D:\NEBULA`

## 1. Summary

| Server / tool | Status | Used for | Result |
|---|---|---|---|
| DeepAI Code MCP (`deepai_code`) | connected natively | not used for project mutation | available; no goal or delegated task was created |
| Godot MCP | tools exposed, editor bridge not running | attempted only | unavailable; Godot CLI used |
| GIMP MCP | server registered, GIMP not running | attempted | `GIMP_NOT_RUNNING`; GIMP batch CLI used |
| Blender MCP | bridge live in the session | not used for the final assets | Blender headless CLI used for repeatability |
| Browser / preview MCP | available through DeepAI Code | not used for QA | Playwright headless Chromium used instead |

## 2. DeepAI Code MCP

The `deepai_code` server exposes goal, task, service-search, web-search, preview and HTML-render
tools. None was needed to build the game/site: the work was local file editing, Godot exports,
Next builds and Playwright runs. No goal record was created, no child task was delegated, and no
secret was requested.

This is deliberate. Delegating a tightly coupled build would have added coordination cost without
evidence, and the preview tools were not used because Playwright gives reproducible viewport,
screenshot and console assertions.

## 3. Godot MCP

Four Godot tools were exposed, but the editor-side bridge/addon was not running. Calls that require
the live editor therefore could not be used. The project was built and tested with:

```powershell
& "C:\Users\artem\Desktop\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path D:\NEBULA\game res://tests/test_scene.tscn
```

No claim is made that the MCP integration works; it was not part of the verified path.

## 4. GIMP MCP

The GIMP MCP endpoint responded with `GIMP_NOT_RUNNING`. Starting GIMP interactively was not
reliable in this environment, so the `.xcf` sources were built with GIMP's batch interpreter and
the documented flags:

```powershell
gimp -n -d -f -s -c --quit
```

The generated files are in `art-source/gimp/`; the MCP server is not required to rebuild them.

## 5. Blender MCP

The Blender bridge was live, but the final modular kit was produced with a headless Python script
and `blender --background`. This is reproducible on a machine without the bridge and avoids
depending on an interactive session. The `.blend` source and GLB exports are committed.

Blender exits with code 1 on success in this environment; the log was checked for export errors
rather than trusting the exit code. No MCP call is claimed as the source of the models.

## 6. Browser and preview tools

Screenshots and DOM assertions were produced by Playwright 1.65.1 against the static export served
by `web/tests/server.mjs`. The DeepAI preview/snapshot tools were not used for the final evidence,
so the report does not cite them.

## 7. What was not done through MCP

- No repository write, commit or push.
- No Supabase project creation or migration push.
- No production deployment.
- No secret request or storage.
- No third-party asset generation.

## 8. Limitations

- MCP availability is session-dependent; the table records this session, not a permanent setup.
- The Godot and GIMP bridges may work in another session; they did not produce verified output here.
- CLI fallbacks are documented in `docs/ART_PIPELINE.md` and `docs/TEST_PLAN.md`, so the build does
  not depend on an MCP server being online.
