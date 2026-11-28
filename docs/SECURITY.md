# NEBULA — Security

## 1. Scope and posture

This repository is an **isolated local release candidate**. It is not deployed. There is no
production Supabase project, no cloud bucket, no domain, no email provider and no secret in the
tree. The security work therefore focuses on:

- a defensible database schema and RLS policy set for a future staging project;
- a local adapter hardened against casual misuse on loopback;
- a static site with no server-side attack surface;
- a game that makes no network calls and stores only local save data.

Nothing here is a claim that a hosted service is secure. Hosting requires the staging checklist in
`docs/DEPLOYMENT_GUIDE.md`.

## 2. Assets

| Asset | Sensitivity | Where it lives |
|---|---|---|
| Project source and prose | owner's creative work | repository |
| Local save files | player progress; may contain a chosen name | `user://saves/` on the player's machine |
| Feedback contact (optional) | personal data | local JSON / future Postgres |
| Newsletter email | personal data | local JSON / future Postgres |
| Moderation token | secret | environment only, never in repo |
| Supabase service-role key | highest privilege | not present; staging env only |
| Community posts | user-generated content | local JSON / future Postgres |

No passwords, payment data, government IDs or precise location are collected.

## 3. Trust boundaries

```text
[static site]  --no calls-->  [backend]        (by design)
[game]         --no calls-->  [network]        (by design)
[browser]      --JWT------>  [Supabase/PostgREST]  (future)
[operator]     --Bearer----> [local adapter]   (loopback only)
[service role] --SQL-------> [Postgres]        (trusted server only)
```

- The static site has no cookies, sessions or authenticated area.
- The local adapter has no user auth; its admin token is an operator convenience, not a user
  identity system.
- RLS is the authorization boundary in the production design. The adapter's checks are not a
  substitute for RLS.
- The game trusts its own save file only for local progress; a tampered save cannot affect another
  player or a server.

## 4. Implemented controls

### Database

- RLS enabled on all six public tables.
- `revoke all` from `anon`/`authenticated`, then explicit grants; default deny.
- Ownership checks use `auth.uid()` in both `using` and `with check` where relevant.
- New community posts must be `pending`; clients cannot self-approve.
- Pending posts are visible only to their author.
- Cloud saves are owner-only; cross-user access is denied.
- Feedback and newsletter are write-only for browser roles.
- Constraints cap lengths, enums, ratings, JSON size and checksum shape.
- Report uniqueness is enforced by `(post_id, reporter_id)`.
- `touch_updated_at()` fixes `search_path` to avoid function hijacking.

### Local adapter

- Binds to `127.0.0.1` only.
- 16 KiB request body cap and explicit 413.
- 30 writes per minute per socket IP, 429 with a retry hint.
- CORS allowlist; disallowed origins get 403, not a permissive reflection.
- Moderation token compared through SHA-256 + `timingSafeEqual`.
- Moderation disabled entirely when no token is configured (503).
- Atomic JSON writes (temp + rename) prevent truncated state.
- Response headers: `nosniff`, `no-referrer`, `no-store`, request id.
- Unknown paths and methods fail closed; no directory listing.
- Reporter identity is a truncated hash, not a raw IP.

### Site

- No analytics, trackers, third-party scripts or remote fonts.
- No forms that collect data; no newsletter UI is rendered.
- Static HTML/CSS; no API route, no server actions, no cookies.
- External links use normal anchors; no `target="_blank"` without `rel` where used.
- Metadata does not expose author or machine paths.

### Repository

- `.gitignore` excludes `.env*`, local database, build outputs, logs and backups.
- No secret is committed; the local moderation token is read from the environment.
- Build artifacts are not tracked; the release ZIP is a local artifact.
- `npm audit` was **not** run as part of this release; dependency versions are pinned by lockfiles.

## 5. Threats and mitigations

| Threat | Impact | Mitigation | Residual risk |
|---|---|---|---|
| Client self-approves a post | abuse | insert policy status pending; update policy pending→pending | service-role misuse not testable here |
| User reads another user's pending post | privacy | RLS `author_id = auth.uid()` | none known in tested policies |
| User reads another user's saves | privacy | RLS `user_id = auth.uid()` | none known in tested policies |
| Spam posts | abuse | local rate limit; future moderation queue | no captcha/email verification |
| Report spam | abuse | unique per user/post; local IP hash dedupe | sybil accounts not addressed |
| Token brute force | admin takeover | high-entropy env token, constant-time compare | no lockout/audit log |
| Body flood | memory/disk | 16 KiB cap, write rate limit | GETs are not rate-limited |
| CORS bypass | browser data theft | allowlist; no credentials | non-browser clients ignore CORS |
| XSS via post body | script execution | React escapes text by default; no `dangerouslySetInnerHTML` | future admin UI must also escape |
| SQL injection | data loss | parameterized Supabase client in future; no string SQL from users | migration only, no runtime SQL layer yet |
| Save tampering | local cheating | checksum is not cryptographic authentication | accepted for single-player |
| Path traversal in dev server | file read | static server serves only `out/`; path normalized | test server is dev-only |
| Dependency supply chain | compromise | pinned versions/lockfiles | no audit/SBOM |

## 6. Secrets policy

- Never commit `SUPABASE_SERVICE_ROLE_KEY`, `SUPABASE_ANON_KEY` for a real project,
  `NEBULA_ADMIN_TOKEN`, SMTP credentials or host tokens.
- The local adapter reads `NEBULA_ADMIN_TOKEN` from the process environment only.
- The static site needs no secret at build time; content is local JSON.
- If a secret is exposed: revoke/rotate it first, then rewrite history only with owner approval.
- This repository contains no `.env` file and no real key.

## 7. Production checklist (not performed)

Before any public deployment:

1. Create a staging Supabase project; run the migration with the CLI or SQL editor.
2. Verify RLS as `anon`, a normal user and a second user; never test only as service role.
3. Configure Auth email confirmation and a real redirect allowlist.
4. Put moderation behind a server-side function with the service role; never ship it in the client.
5. Add rate limiting/WAF at the edge; the adapter's in-memory limit is not distributed.
6. Add CSP, HSTS, Referrer-Policy and Permissions-Policy at the host.
7. Add a privacy notice, unsubscribe flow and retention policy before enabling newsletter signup.
8. Run `npm audit`, a secret scan and a dependency licence review.
9. Back up the database and rehearse a restore.
10. Do not enable community writes until moderation and abuse handling are staffed.

## 8. Reporting

This is a private project. Report security issues to the repository owner directly; do not open a
public issue containing a secret or exploit. There is no bug bounty or SLA.

## 9. Known limitations

- RLS was executed in PGlite, not a hosted Supabase instance with real JWTs.
- The local adapter has no authentication for public writes; it must stay on loopback.
- No CSP or security headers are configured because no host is configured.
- No audit log, lockout, captcha, email verification or unsubscribe.
- No dependency audit/SBOM was produced.
- The site's absence of a backend call is a scope decision, not a security proof for a future
  integration.
