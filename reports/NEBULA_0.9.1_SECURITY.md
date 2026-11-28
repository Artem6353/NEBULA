# NEBULA 0.9.1 — Security

- **Status:** local/source security review only; **no production deployment or remote Supabase change**
- **Scope:** local HTTP adapter, Supabase schema/RLS, website dependency surface, secret handling, save-file trust boundary
- **Not tested:** live Supabase project, TLS/host configuration, real email provider, production WAF/CDN, penetration test

## Result summary

| Area | Result |
| --- | --- |
| Committed secrets | None found in scanned source; no `.env`, `.pem`, `.key`, `.p12` or `.pfx` files |
| Web production dependencies | `npm audit --omit=dev --audit-level=high`: **0 vulnerabilities** |
| Local API contract tests | **20/20 pass**, including 9 schema/RLS tests |
| RLS default-deny | Anonymous writes rejected; pending posts private; owner scoping and report uniqueness verified |
| Admin auth | Bearer token checked with SHA-256 + `timingSafeEqual`; unset token disables moderation with 503 |
| Input limits | 16 KB body cap; non-object/array/null JSON rejected as 400; field lengths validated |
| CORS | Explicit origin allowlist; disallowed browser origins get 403 |
| Rate limiting | 30 requests/minute per socket address; expired buckets cleaned |
| Corrupt local database | Preserved as `.corrupt-<timestamp>` and process starts with empty state |
| Static site headers | `poweredByHeader: false`; CSP/HSTS/frame policy depend on the future host |

## Verified controls

### Local API

- `backend/local/server.mjs` is explicitly a **local development adapter**, not a production auth service. Its header says it does not implement authentication or production moderation; the Supabase schema is the production source of truth.
- Request bodies are capped at 16 KB (`MAX_BODY`). The reader rejects empty bodies, invalid JSON, and any non-object JSON value, including `null` and arrays.
- Public writes are validated and rate-limited. Reports require an existing approved post and are unique per reporter/post hash.
- Moderation uses a bearer token from `NEBULA_ADMIN_TOKEN`; if unset, `/api/admin/*` returns 503 instead of silently allowing writes. Token comparison hashes both values before `timingSafeEqual`, avoiding a length/timing shortcut.
- CORS uses an explicit allowlist from `NEBULA_ALLOWED_ORIGINS` (defaults to localhost development origins). Requests with a disallowed browser origin get 403.
- Responses set `x-content-type-options: nosniff`, `referrer-policy: no-referrer`, and `cache-control: no-store`.
- Unknown routes return JSON 404. Server errors do not expose stack traces to clients.

### Supabase schema and RLS

The PGlite schema tests verify:

- RLS is enabled on all public tables.
- Anonymous visitors cannot write community posts.
- Authors can create pending posts but cannot spoof another author or self-approve.
- Pending posts stay private; approval exposes them to anonymous readers.
- Profiles are publicly readable but owner-writable.
- Cloud saves are isolated per authenticated user.
- Feedback and newsletter accept anonymous writes but expose no reads.
- Reports are owner-scoped and unique per post.
- The `updated_at` trigger touches edited rows.

These are schema-level checks, not a live project audit. No service-role key is used by the client or committed.

### Game save boundary

Saves are local JSON and must be treated as untrusted input. `GameState.validate_save()` validates structure and types before `from_dict()` commits any field; a rejected save leaves live state unchanged. Save writes use a temp file, flush/error checks, parse/validate before promotion, and a backup that is only refreshed from a valid primary. Extra fields cannot override progress, settings, language, flags, or save metadata.

## Findings

| ID | Severity | Finding | Status |
| --- | --- | --- | --- |
| S-01 | Medium (operational) | The local adapter keeps rate-limit state in memory and keys it by socket address. Behind a proxy, many clients can share one bucket; restarting resets limits. This is acceptable only for local/dev. | Documented limitation; not production-ready |
| S-02 | Medium | `NEBULA_ADMIN_TOKEN` is a single shared bearer secret. There is no rotation, per-user admin identity, audit log, or MFA. Compromise grants moderation control. | Open for production design |
| S-03 | Low | The local JSON database stores feedback contact values and newsletter emails in plaintext. Filesystem permissions are the only protection in the local adapter. | Local-only; protect or avoid real personal data |
| S-04 | Low | No CSP, HSTS, `X-Frame-Options`/`frame-ancestors`, or Permissions-Policy is defined in the Next config. A static host can add them, but nothing enforces that today. | Host-dependent; open |
| S-05 | Low | The static export relies on the host to map dotted RSC prefetch filenames; a host that does not support the mapping returns 404s. This is availability/quality, not a data breach. | Open deployment gate |
| S-06 | Informational | CORS treats requests without an `Origin` header as allowed, by design for CLI/server clients. Browser abuse is constrained by the allowlist; non-browser clients are expected to be trusted in local use. | Intended local behavior |
| S-07 | Informational | No committed secret was found, but this was a pattern scan, not a full git-history entropy scan. Run a dedicated secret scanner before publishing history. | Verification gap |

## Secret and dependency scan

- Source patterns searched: API keys, bearer tokens, passwords, `service_role`, `SUPABASE_*KEY`, `sk_live`, GitHub tokens; only test fixtures, documentation placeholders, and generated local test tokens matched.
- No `.env*`, private key, PKCS#12, or certificate file exists in the repository.
- `npm audit --omit=dev` reports 0 vulnerabilities for production website dependencies.
- Backend has no third-party runtime dependencies; tests use Node built-ins plus the existing PGlite test dependency.

## Security verdict

No critical local-source vulnerability was confirmed in the tested paths. The schema/RLS design is materially better than a client-only trust model, and the local adapter now fails safely on corrupt state and malformed bodies.

**This is not a production security sign-off.** Before any public deployment: set a real domain and CORS allowlist, put the API behind TLS and a real rate limiter/proxy policy, add security headers at the host, design admin identity/rotation/audit, and run a dedicated secret/history scan plus an external penetration test.
