# NEBULA backend

Supabase-compatible community layer for the NEBULA universe. This directory contains the
production schema and a dependency-free local adapter used by tests and local demos.

**Status:** schema, policies and local adapter are implemented and verified locally. No Supabase
project, remote database or production credential was created or touched. See
[`docs/DEPLOYMENT_GUIDE.md`](../docs/DEPLOYMENT_GUIDE.md) for the staging procedure and the
constraints attached to it.

## Contents

| Path | Purpose |
|---|---|
| `migrations/0001_init.sql` | Tables, constraints, indexes, triggers, grants and RLS policies |
| `local/server.mjs` | Local HTTP adapter implementing the public API contract |
| `local/seed.json` | Two illustrative approved posts for local development |
| `tests/schema.test.mjs` | Applies the real migration to PGlite and tests RLS as anon/authenticated |
| `tests/api.test.mjs` | Exercises the local adapter over HTTP |

## Quick start

Requirements: Node.js 24.14.1 or newer.

```powershell
cd D:\NEBULA\backend
npm install
npm test
```

Expected result: **18 tests pass, 0 fail** (9 API + 9 schema/RLS). The schema suite starts an
in-process PostgreSQL (PGlite) and applies `migrations/0001_init.sql` from scratch.

Run the local API:

```powershell
$env:PORT = "8787"
$env:NEBULA_ADMIN_TOKEN = "local-only-token"
npm start
```

Expected output:

```text
NEBULA local API listening on http://127.0.0.1:8787
data: D:\NEBULA\backend\local\data.json
```

Verify:

```powershell
Invoke-RestMethod http://127.0.0.1:8787/health
```

## Environment

| Variable | Default | Meaning |
|---|---|---|
| `PORT` | `8787` | Local HTTP port; binds to `127.0.0.1` only |
| `NEBULA_LOCAL_DB` | `local/data.json` | Writable JSON store |
| `NEBULA_ADMIN_TOKEN` | unset | Bearer token for moderation; when unset, moderation returns 503 |
| `NEBULA_ALLOWED_ORIGINS` | `http://localhost:3000,http://127.0.0.1:3000` | Comma-separated CORS allowlist |

No secret is required for the public endpoints, and no secret is committed. `data.json` is
git-ignored.

## API

Base URL: `http://127.0.0.1:8787`. All responses are JSON except `OPTIONS` (204).

| Method | Path | Auth | Behaviour |
|---|---|---|---|
| GET | `/health` | none | Liveness and approved-post count |
| GET | `/api/posts?chapter=&limit=&before=` | none | Approved feed, newest first, limit 1–50 |
| GET | `/api/posts/:id` | none | One approved post; pending posts return 404 |
| POST | `/api/posts` | none locally | Creates a **pending** post; production requires Supabase Auth |
| POST | `/api/reports` | none locally | Reports a post once per client; production requires auth |
| POST | `/api/feedback` | none | Playtest feedback, rating 1–5, message 10–2000 chars |
| POST | `/api/newsletter` | none | Idempotent signup; same 202 for new and existing addresses |
| GET | `/api/admin/posts?status=` | Bearer | Moderation queue |
| PATCH | `/api/admin/posts/:id` | Bearer | `{"status":"approved"\|"rejected"}`; one transition only |

Error shape:

```json
{ "error": { "code": "validation_failed", "message": "authorName, chapter, title and body must be valid." } }
```

Codes: `validation_failed` (400), `invalid_json` (400), `unauthorized` (401), `origin_not_allowed`
(403), `not_found` (404), `method_not_allowed` (405), `already_reported` (409),
`already_moderated` (409), `payload_too_large` (413), `rate_limited` (429), `admin_disabled` (503).

### Example: submit a post

```powershell
$body = @{
  authorName = "Смотритель"
  chapter = "chapter-2"
  title = "Свет для роста"
  body = "Красный и зелёный на максимум, синий ниже. Подсказка на стене становится читаемой."
} | ConvertTo-Json
Invoke-RestMethod -Method Post -Uri http://127.0.0.1:8787/api/posts -ContentType application/json -Body $body
```

### Example: approve it

```powershell
Invoke-RestMethod -Method Patch -Uri http://127.0.0.1:8787/api/admin/posts/<id> `
  -Headers @{ Authorization = "Bearer local-only-token" } `
  -ContentType application/json -Body '{"status":"approved"}'
```

## Security model

The migration enables RLS on every `public` table and grants nothing by default. Summary:

| Table | anon | authenticated | service role |
|---|---|---|---|
| `profiles` | read handles | insert/update own row | full |
| `community_posts` | read approved | insert pending; edit/delete own pending; read own | moderate |
| `community_reports` | none | insert own; read own | triage |
| `playtest_feedback` | insert only | insert only | triage |
| `newsletter_signups` | insert with consent | insert with consent | export |
| `save_snapshots` | none | own rows only | support only |

Additional controls:

- 64 KiB cap on save payloads, 64-hex checksum format, 1–9 slot range.
- Feedback rating 1–5 and message 10–2000 characters enforced in the database.
- Email stored lowercase; consent must be true.
- Moderation is a one-way `pending → approved/rejected` transition; clients have no policy that
  can write `status = 'approved'`.
- Local adapter caps bodies at 16 KiB, rate-limits writes to 30/minute per socket, rejects
  non-allowlisted origins, and uses constant-time token comparison.
- No PII is logged by the local adapter; request IDs are random and not persisted.

Residual risks and production hardening are documented in [`docs/SECURITY.md`](../docs/SECURITY.md).

## Local vs production

| Concern | Local adapter | Supabase |
|---|---|---|
| Identity | none; `authorName` is display text | Supabase Auth JWT; `auth.uid()` |
| Authorisation | admin bearer token | RLS + service-role moderation worker |
| Storage | atomic JSON file | Postgres with WAL/backups |
| Rate limiting | in-memory per socket | Edge/API gateway + database constraints |
| Email | stored in JSON | stored in Postgres; no provider wired |
| Deploy | never exposed publicly | staging project only, explicit approval required |

The local adapter is a development surface, not a production authentication boundary.

## Applying the migration to Supabase (staging only)

> Do not run this against an existing production project. The repository does not contain a
> project ref, access token or service-role key, and none was used.

```powershell
supabase link --project-ref <staging-ref>
supabase db push --dry-run
supabase db push
supabase db lint
```

Then run the SQL checks from `tests/schema.test.mjs` against staging with real anon/authenticated
JWTs. Do not test RLS with the service-role key: it bypasses RLS by design.

## Operational notes

- `npm test` is self-contained and does not need Docker, Postgres or network access after install.
- PGlite is a test dependency only; the adapter itself has no runtime dependencies.
- The JSON store is rewritten atomically (`.tmp` + rename). Back it up before manual edits.
- To reset local data, stop the server and delete `local/data.json`; the seed is applied on the
  next start.
