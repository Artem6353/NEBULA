# NEBULA — Data Model

**Target:** Supabase Postgres 15+; exercised locally with PGlite 0.6.1 in `backend/tests/schema.test.mjs`.
**Migration:** `backend/migrations/0001_init.sql`.

## 1. Relationships

```text
auth.users (Supabase managed)
   │ 1
   ├── 1 profiles              (id = auth.users.id, cascade delete)
   ├── * community_posts       (author_id, set null on delete)
   ├── * community_reports     (reporter_id, cascade delete)
   └── * save_snapshots        (user_id, cascade delete)

community_posts 1 ─── * community_reports (post_id, cascade delete)

playtest_feedback   independent
newsletter_signups  independent
```

No table stores a raw IP, password, token or payment data.

## 2. Tables

### 2.1 `profiles`

| Column | Type | Rules |
|---|---|---|
| `id` | uuid PK | references `auth.users(id)` on delete cascade |
| `handle` | text | not null, unique, `^[a-z0-9_]{3,24}$` |
| `locale` | text | not null, default `ru`, `ru`/`en` |
| `created_at` | timestamptz | default `now()` |
| `updated_at` | timestamptz | default `now()`, trigger-maintained |

A profile is public (handle and locale only); the auth identity is not exposed.

### 2.2 `community_posts`

| Column | Type | Rules |
|---|---|---|
| `id` | uuid PK | `gen_random_uuid()` |
| `author_id` | uuid | nullable; references `auth.users(id)` on delete set null |
| `author_name` | text | 2–40 chars |
| `chapter` | text | `chapter-1`, `chapter-2`, `chapter-3`, `general` |
| `title` | text | 4–120 chars |
| `body` | text | 20–4000 chars |
| `status` | text | default `pending`; `pending`, `approved`, `rejected` |
| `created_at` | timestamptz | default `now()` |
| `updated_at` | timestamptz | trigger-maintained |

New rows must be `pending` and owned by the caller. Approval changes status and is performed with
the service role, not by a browser policy.

### 2.3 `community_reports`

| Column | Type | Rules |
|---|---|---|
| `id` | uuid PK | `gen_random_uuid()` |
| `post_id` | uuid | not null, references posts on delete cascade |
| `reporter_id` | uuid | not null, references auth users on delete cascade |
| `reason` | text | `spoiler`, `abuse`, `spam`, `other` |
| `note` | text | nullable, ≤500 chars |
| `created_at` | timestamptz | default `now()` |
| unique | `(post_id, reporter_id)` | one report per user per post |

### 2.4 `playtest_feedback`

| Column | Type | Rules |
|---|---|---|
| `id` | uuid PK | `gen_random_uuid()` |
| `build` | text | semver-like `0.9.0-rc1` |
| `chapter` | text | chapter id or `full` |
| `rating` | smallint | 1–5 |
| `message` | text | 10–2000 chars |
| `contact` | text | nullable, ≤120 chars |
| `locale` | text | `ru`/`en`, default `ru` |
| `status` | text | `new`, `triaged`, `closed` |
| `created_at` | timestamptz | default `now()` |

Write-only for the public. There is no read policy and no update policy for browser roles.

### 2.5 `newsletter_signups`

| Column | Type | Rules |
|---|---|---|
| `id` | uuid PK | `gen_random_uuid()` |
| `email` | text | unique, lowercase, basic shape, ≤254 |
| `locale` | text | `ru`/`en`, default `ru` |
| `consent` | boolean | must be true |
| `confirmed_at` | timestamptz | nullable; double opt-in is not implemented |
| `created_at` | timestamptz | default `now()` |

### 2.6 `save_snapshots`

| Column | Type | Rules |
|---|---|---|
| `user_id` | uuid | references auth users on delete cascade |
| `slot` | smallint | 1–9 |
| `payload` | jsonb | object, `pg_column_size <= 65536` |
| `checksum` | text | 64 lowercase hex chars |
| `updated_at` | timestamptz | default `now()` |
| PK | `(user_id, slot)` | one row per user/slot |

This is an optional cloud mirror. The game currently ships 3 manual slots + autosave and does not
sync; the schema allows up to 9 for future use. **Schema/game mismatch is intentional scope, not a
shipped cloud feature.**

## 3. Indexes

| Index | Columns | Serves |
|---|---|---|
| `community_posts_feed_idx` | `(status, created_at desc)` | public feed |
| `community_posts_author_idx` | `(author_id, created_at desc)` | author's posts |
| `community_reports_post_idx` | `(post_id)` | moderation queue |
| `playtest_feedback_created_idx` | `(created_at desc)` | triage |

No index on `newsletter_signups.email` beyond the unique constraint; the unique index is enough.
No full-text search index; search is not a feature.

## 4. RLS policy matrix

`R` = allowed, `—` = denied. All tables have RLS enabled and grants revoked before explicit grants.

| Table | anon read | anon write | authenticated read | authenticated write |
|---|---|---|---|---|
| `profiles` | all | — | all | own insert/update |
| `community_posts` | approved | — | approved + own | own pending insert/update/delete |
| `community_reports` | — | — | own | own insert |
| `playtest_feedback` | — | insert | — | insert |
| `newsletter_signups` | — | insert with consent | — | insert with consent |
| `save_snapshots` | — | — | own | own all |

Important details:

- `community_posts_read` uses `status = 'approved' or author_id = auth.uid()`; a pending post is
  visible only to its author.
- The insert policy requires `status = 'pending'`; a client cannot self-approve.
- The update policy's `using` and `with check` both require `author_id = auth.uid()` and
  `status = 'pending'`; changing the author or status is denied.
- `save_snapshots` is `for all` with `user_id = auth.uid()`; cross-user reads and writes fail.
- `playtest_feedback` and `newsletter_signups` have insert policies only; no select for browser
  roles.
- `profiles` public read is deliberate: handles appear on posts. Email is never in this table.

## 5. Functions and triggers

`public.touch_updated_at()` sets `new.updated_at = now()` with `search_path = public, pg_temp`.
It is attached to `profiles` and `community_posts` `before update`. It is not attached to
feedback, reports or newsletter rows because they are append-only.

## 6. Constraints as the first line of defence

Database checks mirror the API and the UI:

- handle regex, chapter/status/reason enums, title/body/rating/message lengths;
- build semver regex;
- lowercase email + shape + length, and `consent = true`;
- save slot 1–9, JSON object, 64 KiB payload, 64-hex checksum;
- unique handle, email, and one report per user/post.

Application validation is still required for friendly errors; the database check is the last
line, not the only one.

## 7. Test coverage

`backend/tests/schema.test.mjs` applies the real migration to PGlite and bootstraps a minimal
`auth.users` / `auth.uid()`. Nine tests cover:

1. anonymous can read approved posts but not pending;
2. author can read own pending post; another user cannot;
3. client cannot insert an approved post;
4. client cannot update status to approved;
5. profile ownership and handle constraint;
6. save isolation between users;
7. feedback/newsletter are write-only;
8. duplicate report is rejected;
9. `updated_at` changes on update.

The local adapter's nine HTTP tests cover the contract separately. Neither suite proves Supabase
Auth, network TLS, or a real hosted project.

## 8. Data lifecycle and privacy

- Account deletion cascades profiles, reports and saves; posts survive with `author_id = null` and
  the stored display name, by design for thread continuity.
- Newsletter emails are stored until an unsubscribe process exists; **no unsubscribe flow is
  implemented**, so the endpoint should not be exposed publicly yet.
- Feedback may contain a contact string; there is no retention or deletion automation.
- No analytics identifiers, IP columns or device fingerprints are stored. The local adapter stores
  a truncated hash for report dedupe only.
- Backups of the local JSON are ordinary files; the production database backup policy is not
  configured in this repository.

## 9. Known gaps

- No Supabase project was created; RLS is tested against PGlite, not a live instance.
- The game has no cloud-save client; the table is unused.
- Newsletter double opt-in (`confirmed_at`) is modelled but not implemented.
- No moderation UI; only the token-protected local endpoints and service-role SQL exist.
- No migration rollback file; the initial migration is additive and idempotent, but a down
  migration would be required before production use.
