# NEBULA — Deployment Guide

**Status:** local release candidate. Nothing in this guide was executed against a production or
public host. The only remote configured is the owner-provided GitHub repository; pushing source is
not a deployment of the game or site.

## 1. What can be deployed

| Component | Artifact | Deployable now? |
|---|---|---|
| Game (Windows) | `builds/NEBULA-windows-0.9.3-rc1.zip` | Yes, as a downloadable local build, if the owner chooses a host |
| Site | `web/out/` static directory | Yes, to a static host that supports the deployment contract below, after owner approval |
| Backend | `backend/migrations/0001_init.sql` | No, staging only; no Supabase project exists |
| Local adapter | `backend/local/server.mjs` | No, loopback development only |

No domain, DNS, CDN, Supabase project, email provider or store page is configured.

## 2. Build the game

### Prerequisites

- Godot 4.7.2 stable with export templates installed.
- Windows x64 target; the project renderer is `gl_compatibility`.

### Export

```powershell
$godot = "C:\Users\artem\Desktop\Godot\Godot_v4.7.2-stable_win64_console.exe"
New-Item -ItemType Directory -Force D:\NEBULA\builds\windows-0.9.3 | Out-Null
& $godot --headless --path D:\NEBULA\game --export-release "Windows Desktop" D:\NEBULA\builds\windows-0.9.3\NEBULA.exe
```

The preset embeds the PCK. The current executable is **119,091,352 bytes**, SHA-256
`719F27FF57FC17F67A91D4F31CE6374EA07E356DD73AE567B93D16277AAC37FE`.
Verify:

```powershell
& D:\NEBULA\builds\windows-0.9.3\NEBULA.exe --headless --quit
```

Expected: exit 0. If the export is locked, close any running `NEBULA.exe`, wait a few seconds and
retry.

### Package

```powershell
# Stage exactly these four files in builds/package-0.9.3-rc1:
# NEBULA.exe, LICENSE.md, ASSET_ATTRIBUTION.md, README.txt
Compress-Archive -Path D:\NEBULA\builds\package-0.9.3-rc1\* -DestinationPath D:\NEBULA\builds\NEBULA-windows-0.9.3-rc1.zip -Force
Get-FileHash D:\NEBULA\builds\NEBULA-windows-0.9.3-rc1.zip -Algorithm SHA256
```

The current ZIP is **47,791,862 bytes**, SHA-256
`A13A8F3ECF34B2F6B01AB59DF3FA65700D56B5088ADF81B5E7002DD6DABE9CB2`. Update
`web/content/build.json` with the measured size/checksum, then rebuild the site. Never publish a
checksum you did not just measure. Do not overwrite the old `builds/NEBULA-windows.zip` or
`builds/windows/`.

## 3. Build the site

```powershell
cd D:\NEBULA\web
npm ci
$env:NEXT_PUBLIC_SITE_URL = "https://<owner-approved-host>"
npm run build
npx tsc --noEmit
npx playwright test
```

`NEXT_PUBLIC_SITE_URL` is **required for canonical URLs, `sitemap.xml` and the `Sitemap:` line in
`robots.txt`**. If it is unset, the site deliberately generates an empty sitemap and no sitemap
reference; it never falls back to a fabricated domain. The build output is `web/out/` (37 static
pages in 0.9.3-rc1).

Serve `out/` with a host that returns `index.html` for directory paths, a real 404 for unknown
paths, and the generated RSC payload files for client navigation. Next.js emits dotted filenames
such as `index.txt` and `__next._tree.txt`; a host that strips the dot or mangles the filename will
break prefetch/navigation. `web/tests/server.mjs` implements this mapping for local QA only; it is
not proof that a production host supports it.

Local preview:

```powershell
node tests/server.mjs
# http://127.0.0.1:4173/
```

Do **not** use `python -m http.server` for QA; it returns its own 404 page and can hide routing
bugs.

### Hosting notes (not performed)

- Configure the canonical origin with `NEXT_PUBLIC_SITE_URL` before building metadata/sitemap.
- A pure static export cannot add HTTP security headers. Serve HTTPS and set HSTS, CSP,
  `X-Content-Type-Options`, `Referrer-Policy` and `Permissions-Policy` at the edge or host config;
  this repository only documents the requirement, it does not enforce it.
- Verify the host's handling of the generated `404.html`, `.txt` RSC payloads and trailing slashes.
- Cache hashed assets aggressively; do not cache `index.html` indefinitely.
- The hosted site needs no Node runtime, database or secrets; the build machine needs Node 20+.
- The download button is intentionally disabled until a public URL exists. Do not fake it.
- The custom `404.html` is copied over Next's generated 404 by `web/scripts/postbuild.mjs`; confirm
  it is actually served by the host.

## 4. Run the local backend

```powershell
cd D:\NEBULA\backend
npm ci
npm test
$env:PORT = "8787"
$env:NEBULA_LOCAL_DB = "D:\NEBULA\backend\local\data.json"
$env:NEBULA_ADMIN_TOKEN = "<local-only-high-entropy-token>"
$env:NEBULA_ALLOWED_ORIGINS = "http://localhost:3000,http://127.0.0.1:3000"
npm start
```

It binds to `127.0.0.1` only. It is not an auth service and must not be exposed to a network.
`backend/local/data.json` is git-ignored; the seed applies only when the file is absent.

## 5. Supabase staging (not performed)

The migration targets Supabase Postgres 15+. Do this only in a **new staging project**, never in a
shared production project.

### Option A — SQL editor

1. Create a staging project owned by the project owner.
2. Open the SQL editor and run `backend/migrations/0001_init.sql` once.
3. Confirm all six tables show RLS enabled.
4. Create two test users through Auth.
5. Run the policy checks from `docs/DATA_MODEL.md` as each user and as `anon`.
6. Keep the service-role key server-side; never put it in the static site.

### Option B — Supabase CLI

```powershell
supabase link --project-ref <staging-ref>
supabase db push
```

The CLI is not installed or authenticated in this environment; the command is documented, not
executed.

### After migration

- Enable email confirmation and set redirect URLs.
- Add edge rate limiting; the SQL schema has no rate limiter.
- Add a server-side moderation function with the service role.
- Configure backups and test a restore.
- Do not enable community writes or newsletter until moderation/unsubscribe exist.

## 6. Environment variables

| Variable | Used by | Required | Notes |
|---|---|---|---|
| `NEXT_PUBLIC_SITE_URL` | web build | recommended | absolute public origin; unset = no sitemap/canonical fallback |
| `PORT` | local adapter | no | default 8787 |
| `NEBULA_LOCAL_DB` | local adapter | no | default `backend/local/data.json` |
| `NEBULA_ADMIN_TOKEN` | local adapter | for moderation | unset = moderation disabled |
| `NEBULA_ALLOWED_ORIGINS` | local adapter | no | comma-separated CORS allowlist |
| Supabase URL / anon key | future site integration | not used now | would be public, not secret |
| Supabase service-role key | future server worker | never in client | staging secret only |

No `.env` file is committed. Use the host's secret manager for staging.

## 7. Rollback

### Site

Keep the previous `out/` directory or host deployment; roll back by re-uploading it. There is no
database migration coupled to the site.

### Game

Keep the previous ZIP and checksum. The save format is additive; a newer save may not load in an
older build, so tell players before downgrading.

### Backend

The migration is additive and idempotent for the initial schema. There is **no down migration**;
rolling back a staging schema requires a reviewed SQL script or recreating the database. Do not run
destructive SQL against production.

## 8. Pre-deploy checklist

- [ ] Owner approval for the specific host/account.
- [ ] No secrets in the repository or client bundle.
- [ ] Real checksum and size match the published artifact.
- [ ] RLS tested as anon, user A and user B on staging.
- [ ] Moderation path tested with a non-admin token (must fail).
- [ ] CSP/HSTS/referrer headers configured.
- [ ] Privacy policy covers feedback/newsletter data and retention.
- [ ] Unsubscribe/double opt-in implemented before newsletter is public.
- [ ] Backup exists and restore was rehearsed.
- [ ] Final report limitations reviewed.

## 9. What not to do

- Do not commit `.env`, service-role keys, admin tokens or player data.
- Do not expose the local adapter to `0.0.0.0` or a public tunnel.
- Do not enable community writes without moderation.
- Do not publish the disabled download as if it were live.
- Do not force-push over the owner's commits.
- Do not run this guide against production.
