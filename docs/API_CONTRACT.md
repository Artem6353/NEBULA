# NEBULA — API Contract

**Scope:** the local development adapter in `backend/local/server.mjs` and the production
semantics implemented by `backend/migrations/0001_init.sql`. The static site does not call this
API. The local adapter is not deployed and is not an authentication boundary.

## 1. Conventions

| Item | Value |
|---|---|
| Base URL (local) | `http://127.0.0.1:8787` |
| Media type | `application/json; charset=utf-8` |
| Encoding | UTF-8 |
| Auth (public) | none in the local adapter; Supabase JWT in production |
| Auth (moderation) | `Authorization: Bearer <NEBULA_ADMIN_TOKEN>` |
| Request id | `x-request-id` response header (UUID) |
| Caching | `cache-control: no-store` |
| CORS | allowlist via `NEBULA_ALLOWED_ORIGINS`; default `http://localhost:3000,http://127.0.0.1:3000` |
| Body limit | 16 KiB |
| Write rate limit | 30 writes per minute per socket IP |

Errors use one shape:

```json
{
  "error": {
    "code": "validation_failed",
    "message": "authorName, chapter, title and body must be valid."
  }
}
```

Codes: `validation_failed`, `invalid_json`, `empty_body`, `payload_too_large`,
`rate_limited`, `origin_not_allowed`, `not_found`, `method_not_allowed`,
`admin_disabled`, `unauthorized`, `already_reported`, `already_moderated`,
`internal_error`.

## 2. Health

`GET /health` → `200`

```json
{ "status": "ok", "service": "nebula-local-api", "posts": 2, "time": "2026-11-28T12:00:00.000Z" }
```

`posts` counts approved posts only. No auth.

## 3. List approved posts

`GET /api/posts?chapter=chapter-2&limit=20&before=2026-11-01T00:00:00.000Z`

| Query | Type | Rules |
|---|---|---|
| `chapter` | string | optional; one of `chapter-1`, `chapter-2`, `chapter-3`, `general` |
| `limit` | integer | optional; clamped 1–50; default 20 |
| `before` | ISO date | optional; returns posts strictly older than the timestamp |

Response `200`:

```json
{
  "items": [
    {
      "id": "00000000-0000-4000-8000-000000000001",
      "authorName": "Vera S.",
      "chapter": "chapter-2",
      "title": "The rows are still green",
      "body": "I expected dust. The hydroponics bay is running.",
      "createdAt": "2026-11-20T18:20:00.000Z"
    }
  ],
  "nextCursor": "2026-11-20T18:20:00.000Z"
}
```

Only `approved` posts are returned; `nextCursor` is the last item's `createdAt` when the page is
full, otherwise `null`. Unknown chapter values simply match nothing; they are not an error.

## 4. Read one approved post

`GET /api/posts/:id` → `200` with the same public fields, or `404 not_found`.

The id must be a lowercase UUID; a non-matching path falls through to `404`.

## 5. Submit a community post

`POST /api/posts` → `201`

```json
{
  "authorName": "Kai R.",
  "chapter": "chapter-1",
  "title": "Docking ring hum",
  "body": "The hum stops for exactly one second before the signal repeats."
}
```

| Field | Rules |
|---|---|
| `authorName` | string, trimmed, 2–40 chars |
| `chapter` | exactly `chapter-1`, `chapter-2`, `chapter-3` or `general` |
| `title` | string, trimmed, 4–120 chars |
| `body` | string, trimmed, 20–4000 chars |

Response:

```json
{ "id": "…", "status": "pending", "createdAt": "…" }
```

The post is always created as `pending`; it cannot self-approve. The response includes
`location: /api/posts/<id>`, but a pending post is not readable through the public endpoint.

## 6. Report a post

`POST /api/reports` → `202`

```json
{ "postId": "…", "reason": "spoiler", "note": "Ending details in the first line." }
```

| Field | Rules |
|---|---|
| `postId` | existing post UUID |
| `reason` | `spoiler`, `abuse`, `spam` or `other` |
| `note` | optional, 1–500 chars |

Response `{ "accepted": true }`. A second report for the same post from the same socket IP returns
`409 already_reported`. The stored reporter value is a truncated SHA-256 of `ip:nebula-report`,
not the raw IP.

## 7. Playtest feedback

`POST /api/feedback` → `202`

```json
{
  "rating": 4,
  "build": "0.9.0-rc1",
  "chapter": "chapter-2",
  "locale": "ru",
  "message": "The valve puzzle hint did not match the grid.",
  "contact": "optional@example.com"
}
```

| Field | Rules |
|---|---|
| `rating` | integer 1–5 |
| `build` | 5–32 chars |
| `chapter` | chapter id or `full` |
| `locale` | `ru` or `en` |
| `message` | 10–2000 chars |
| `contact` | optional, 3–120 chars |

Response `{ "accepted": true }`. The local adapter stores feedback but exposes no read endpoint.
In production, RLS allows insert only; reading requires the service role.

## 8. Newsletter signup

`POST /api/newsletter` → `202`

```json
{ "email": "player@example.com", "locale": "en", "consent": true }
```

Rules: valid lowercase-normalized email up to 254 chars, explicit `consent: true`, locale `ru` or
`en` (defaults to `ru` only if omitted; invalid values are normalized, but consent is never
optional). Response is always `{ "accepted": true }` for valid requests, whether the address is new
or existing, to avoid account enumeration. Duplicate emails are stored once.

## 9. Moderation

These endpoints exist only when `NEBULA_ADMIN_TOKEN` is set. If unset, both return
`503 admin_disabled`.

### List all posts

`GET /api/admin/posts?status=pending`

Header: `Authorization: Bearer <token>`.

Response: `{ "items": [ … ] }`, all statuses unless `status` is given. Requires a valid token;
invalid or missing returns `401 unauthorized`.

### Approve or reject

`PATCH /api/admin/posts/:id`

```json
{ "status": "approved" }
```

Only `pending` posts can be moderated. A second decision returns `409 already_moderated`. Response:
`{ "id": "…", "status": "approved" }`. Rejected posts remain stored but are never public.

## 10. Status codes

| Code | Meaning here |
|---|---|
| 200 | read or successful moderation |
| 201 | post created (pending) |
| 202 | report/feedback/newsletter accepted |
| 204 | CORS preflight |
| 400 | invalid JSON, empty body or field validation |
| 401 | missing/invalid moderation token |
| 403 | origin not allowlisted |
| 404 | unknown endpoint, post or pending post |
| 405 | wrong method; `Allow` header is set for known paths |
| 409 | duplicate report or already-moderated post |
| 413 | body over 16 KiB |
| 429 | write rate exceeded; `retryAfter: 60` in the body |
| 500 | unexpected server error |
| 503 | moderation disabled because no token is configured |

## 11. Production mapping (Supabase)

The local adapter is a contract-compatible stand-in, not a copy of Supabase. In production:

- clients use the Supabase JS client or PostgREST against the same tables;
- identity comes from Supabase Auth; `auth.uid()` is the ownership key;
- RLS, not the adapter, enforces visibility and ownership;
- moderation uses the service role in a trusted server context, never in the browser;
- the local JSON file has no equivalent of JWT, RLS or database transactions.

See `docs/DATA_MODEL.md` and `docs/SECURITY.md` for the policy matrix.

## 12. Compatibility and change policy

- The path prefix is `/api`; there is no version segment yet because nothing is deployed.
- Additive fields are allowed; clients must ignore unknown fields.
- Removing or renaming a field is a breaking change and requires a version bump and a migration
  note.
- The local adapter and SQL schema are tested together; changing one without the other is a bug.
- No production endpoint, key or deploy is part of this repository.
