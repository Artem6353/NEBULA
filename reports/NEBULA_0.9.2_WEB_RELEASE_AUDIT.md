# NEBULA 0.9.2 — Web Release Audit

**Candidate:** `0.9.2-rc1`  
**Audit date:** 2026-11-28  
**Stack:** Next.js 16.4.6, React 19, static export, RU/EN  
**Local build origin:** `http://127.0.0.1:4173` via `NEXT_PUBLIC_SITE_URL`  
**Verdict:** local static site passes its release checks; it is **not deployed** and production
hosting is still a release gate.

## 1. Scope and method

Audited source, production export and the rendered result in Chromium. Tests ran against
`web/out/` through `web/tests/server.mjs` at 1440×900 desktop with 4 workers. Responsive audit
visited every localized sitemap page at **360, 390, 768, 1024, 1366 and 1920 px**. Screenshots were
regenerated from the final build.

Commands:

```powershell
cd D:\NEBULA\web
$env:NEXT_PUBLIC_SITE_URL = 'http://127.0.0.1:4173'
npm run build
npx tsc --noEmit
npx playwright test
```

## 2. Final results

| Check | Result |
|---|---|
| Production build | **PASS** — `37/37` static pages generated |
| TypeScript | **PASS** — `tsc --noEmit`, exit 0 |
| Playwright | **PASS** — **79/79** tests, 4 workers |
| npm audit (production deps) | **0 vulnerabilities** (web and backend) |
| Localized sitemap | 32 URLs (16 routes × 2 locales) |
| Document structure | Exactly one `<html>` and one `<body>` per tested page; `lang` matches route |
| Fake domain scan | 0 hits for `nebula.local` anywhere in `out/` |
| Custom 404 | One `<html lang="ru">`, one `<body>`, branded “Signal lost” content |
| Download metadata | Real 0.9.2 size/SHA-256; link intentionally disabled |
| Six-width overflow audit | 32 sitemap pages × 6 widths, no horizontal overflow |
| Real host / HTTPS / headers | **NOT RUN** |

`out/` at audit time: 246 files, 15,556,192 bytes. This includes unused portrait PNGs retained as
source copies; pages now reference WebP derivatives.

## 3. Defects fixed

### 3.1 Document language and duplicate `<html>`/`<body>`

The localized route previously put `lang` on an inner `div`, and root/not-found files could emit a
second document shell. The final structure uses route groups:

- `web/app/[locale]/layout.tsx` — localized root layout; `<html lang={locale}>`, skip link, header,
  `main`, footer; imports `../globals.css`.
- `web/app/(root)/layout.tsx` — root layout for `/`, `<html lang="ru">`.
- `web/app/[locale]/not-found.tsx` and `web/app/(root)/not-found.tsx` — in-app 404 component.
- Removed the old root `app/layout.tsx`, `app/page.tsx`, `app/not-found.tsx`; old files are preserved
  outside the repo in `D:\NEBULA-build-test\web-layout-backup\`.

`web/tests/locale-language.spec.ts` asserts one document, correct `lang`, no nested `div[lang]` and no
fabricated domain. `routes.spec.ts` asserts exactly one `<html lang={locale}>` and one `<body>`.

### 3.2 Fabricated domain / broken sitemap fallback

`web/lib/site.ts` reads `NEXT_PUBLIC_SITE_URL`, strips a trailing slash and returns `null` when unset.
`sitemap.ts` returns `[]` and `robots.ts` omits `Sitemap:` in that state. With the configured test
origin the sitemap has 32 URLs and robots points at it. No `nebula.local` fallback remains.

### 3.3 404 page

Next's generated 404 was not reliably carrying the language attribute. `web/public/404.html` is a
self-contained branded page with RU/EN home links; `scripts/postbuild.mjs` copies it over
`out/404.html`. Verified: one `<html lang="ru">`, one `<body>`, “Signal lost” content. The page is
RU-first even for an English unknown URL; that is a minor UX limitation, not a broken route.

### 3.4 Download page and artifact metadata

`web/content/build.json` now publishes the measured candidate:

| Field | Value |
|---|---|
| Version | `0.9.2-rc1` |
| Filename | `NEBULA-windows-0.9.2-rc1.zip` |
| Size | 47,789,424 bytes (page displays `47.8 MB`) |
| SHA-256 | `2a8352e4af1a30b1bf18ec402fe4529481d834664ea9f2315a5a5c4e93e70b72` |
| Engine / platform | Godot 4.7.2 / Windows x64 |

`content.spec.ts` verifies the page text. The download control remains `aria-disabled` with no `href`
and the label “No public link”; this is deliberate because no hosting decision exists. Do not turn it
into a live link without a real host and a re-verified checksum.

### 3.5 Portrait payload

Nine 640×800 portrait PNGs were ~7.06 MB. WebP derivatives (quality 88, alpha preserved) total
**744,346 bytes** (89% smaller); `lib/content.ts` maps portrait `.png` content paths to `.webp`, and
the built characters page references WebP only. The PNGs remain in `public/` as unused copies for now;
they are not requested by the page. Visual inspection of `kai-renner.webp` showed sharp text and no
visible compression artifacts.

## 4. Route, content and responsive coverage

- 16 localized routes × RU/EN: home, chapters index, 3 chapter pages, characters, locations, artifacts,
  encyclopedia, devlog, media, about, downloads, community, privacy, terms.
- Root `/` redirects to a locale; `/404`, `/robots.txt` and `/sitemap.xml` are generated.
- 12 artifact tiles, expandable encyclopedia entries, 10 stills, 3 ambient audio players, real
  checksum/size and chapter beats/rooms/puzzles are asserted.
- Six-width audit uses `scrollWidth <= clientWidth` and visibility checks; no horizontal overflow was
  found on any sitemap page.
- Key-page quality checks: skip link is the first focus stop, images have alt text, heading levels do
  not skip, no overflow at 320/768/1440.

## 5. Accessibility and SEO findings

**Good:** language on the document element; one `h1` per page; landmarks; skip link; visible focus;
image alt text; reduced-motion handling; native audio controls; no client-side data fetching; no
third-party scripts or analytics.

**Caveats:**

- The custom 404 is RU-first; an English 404 still has a RU document language.
- A static export cannot set CSP/HSTS/X-Content-Type-Options/Referrer-Policy; those must be set by
  the host. This repository does not claim they are enforced.
- The static host must preserve dotted RSC files and trailing-slash directories. `server.mjs` proves
  only the local QA server; it is not a production-host certification.
- No Lighthouse score is claimed: no production host or throttled profile was used.
- Unused PNG portrait copies increase deploy size but not page network weight.

## 6. Hosting / release gaps

1. No host/account was selected; nothing was deployed or published.
2. Set `NEXT_PUBLIC_SITE_URL` to the approved HTTPS origin and rebuild before generating canonical
   URLs/sitemap.
3. Configure security headers at the edge/host and verify the 404 and RSC behavior on that host.
4. Publish only after the owner approves the public download URL and re-verifies the checksum.
5. Re-run the full suite against the deployed origin, not only `127.0.0.1`.

## 7. Evidence

- `web-build-final2.log` (outside repo) — 37 static pages.
- `web-playwright-final4.log` (outside repo) — `79 passed`.
- `reports/screenshots/` — regenerated desktop/mobile pages.
- `reports/evidence/0.9.2/` — launch/load screenshots and performance JSON.

## 8. Conclusion

The site is release-quality **as a local static export**: structure, language, metadata, 404,
responsive behavior, download truthfulness and automated interaction tests are in place. It is not a
deployed production site; hosting, real-origin SEO/security headers and public-download approval remain
owner gates.
