# Skill Usage Ledger

This ledger records skills that were **explicitly loaded and applied** during the NEBULA build. It
is intentionally not a wish list: skills that were merely available are not claimed.

**Project:** NEBULA — Echoes of the Lost Signal
**Workspace:** `D:\NEBULA`
**Phase:** implementation, verification and release-candidate documentation
**Date:** 2026-11-28

| Skill | Loaded for | What it changed | Evidence |
|---|---|---|---|
| `supabase-postgres-best-practices` | schema, RLS, constraints and index review | default-deny grants, explicit RLS policies with `auth.uid()`, `search_path` pinned on the trigger function, length/enum/size checks, feed/author/report/feedback indexes, PGlite execution of the real migration | `backend/migrations/0001_init.sql`, `backend/tests/schema.test.mjs` |
| `db-supabase` | Supabase migration and local-development strategy | kept the migration as the production source of truth, used a separate local adapter rather than pretending it was Supabase, documented JWT/RLS differences and a staging-only checklist | `backend/README.md`, `docs/DEPLOYMENT_GUIDE.md`, `docs/DATA_MODEL.md` |
| `docs-technical-writing` | documentation set | task-oriented README/docs, runnable commands, explicit prerequisites and verification steps, a changelog/report structure, and an honest limitations section instead of marketing claims | `README.md`, `docs/*.md`, `reports/FINAL_PROJECT_REPORT.md` |
| `backup-recovery-engineer` | backup and restore drill | versioned archive outside the repository, per-file SHA-256 manifest, restore into an isolated directory, checksum and count comparison, Godot launch check on the restored copy, no deletion of older archives | `D:\\NEBULA-backups\\*.zip`, `reports/BACKUP_RESTORE_REPORT.md` |
| `auto-git-github` | source hosting and commit hygiene | inspected the owner's existing `main` commit before touching history, based the local branch on `origin/main`, staged and reviewed the diff, used a conventional commit, pushed without force, and kept GitHub as source hosting rather than a release/deploy | git history and `reports/FINAL_PROJECT_REPORT.md` |
| `verification-before-completion` | final completion gate | re-ran content, Godot, TypeScript, static build, Playwright and backend checks before the completion claim; recorded the commands and fresh logs | `reports/*.log`, `reports/QA_SUMMARY.md` |
| `docs-quality-audit` | final documentation pass | checked placeholders, numeric consistency, heading structure, cross-references and stale claims; no blocking findings remained | `docs/*.md`, `reports/FINAL_PROJECT_REPORT.md` |

## How skills were combined

1. **Database design first** — the Supabase/Postgres guidance shaped the schema and policy tests
   before the API adapter was written.
2. **Documentation after evidence** — the technical-writing guidance was applied once commands and
   counts existed, so the docs describe what ran rather than intentions.
3. **Backup before history** — the backup guidance was applied after the working tree was final and
   before the first commit/push, with a restore rehearsal.
4. **Git last** — the Git guidance was used to preserve the owner's initial commit and avoid a
   force-push.

## Not claimed

- No game-design, Godot, Blender, GIMP, art, audio, Next.js, Playwright, accessibility or
  orchestration skill is listed because none was explicitly loaded in this build. The work used the
  engine/tool documentation and direct verification instead.
- No skill was used to generate third-party assets. All shipped art and audio are original to this
  project.
- Loading a skill is not evidence that every recommendation was followed; the evidence column
  points to the concrete artifact.

## Limits

This ledger cannot prove negative (that no other guidance influenced a decision). It records
deliberate loads in this session, not the model's general training.
