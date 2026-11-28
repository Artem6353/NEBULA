# NEBULA — Web Architecture

## 1. Purpose

The site is the station archive and the public face of the project. It must do three jobs without
pretending to be a live service:

1. explain the game and its world in RU and EN;
2. publish the real build metadata, checksum and download state;
3. document development honestly, including what is not finished.

It is a **static export**. There is no server, database, login or personalization at request time.

## 2. Stack

| Layer | Choice | Why |
|---|---|---|
| Framework | Next.js 16.4.6 App Router | file routing, metadata, static export |
| UI | React 19 server components | no client JS unless interaction needs it |
| Language | TypeScript strict | content shape safety |
| Styling | hand-written CSS + tokens | full control of the archive aesthetic; no framework drift |
| Content | generated JSON from `content/` | one source with the game |
| Tests | Playwright 1.65.1 | real browser, layout and content checks |
| Export | `output: 'export'` | host-agnostic static files |

## 3. Route map

All localized routes are under `app/[locale]/` with `generateStaticParams` for `ru` and `en`.

| # | Route | Page |
|---|---|---|
| 1 | `/[locale]` | home / transmission |
| 2 | `/[locale]/chapters` | chapter index |
| 3–5 | `/[locale]/chapters/[slug]` | one page per chapter (`docking-ring`, `hydroponics`, `signal-core`) |
| 6 | `/[locale]/characters` | nine crew dossiers |
| 7 | `/[locale]/locations` | ten station locations |
| 8 | `/[locale]/artifacts` | twelve artifacts |
| 9 | `/[locale]/encyclopedia` | ten world entries, five categories |
| 10 | `/[locale]/devlog` | four development entries |
| 11 | `/[locale]/media` | ten stills and three ambience tracks |
| 12 | `/[locale]/about` | project, scope and status |
| 13 | `/[locale]/downloads` | build metadata, checksum, honest publication state |
| 14 | `/[locale]/community` | closed/static community statement |
| 15 | `/[locale]/privacy` | privacy terms |
| 16 | `/[locale]/terms` | terms |

Additional generated routes: `/` (client-side locale redirect), `/404`, `/robots.txt`,
`/sitemap.xml`. The production build reports **37 static pages**: 32 localized pages plus the root,
404, robots and sitemap routes (the App Router counts a few internal not-found variants separately).

Route groups create the document shell:

- `app/[locale]/layout.tsx` is the root layout for localized pages and emits `<html lang={locale}>`;
  it contains the skip link, header, main landmark and footer.
- `app/(root)/layout.tsx` is the root layout for `/` and emits `<html lang="ru">`; the root page
  performs a client-side redirect to the negotiated locale.
- `app/[locale]/not-found.tsx` and `app/(root)/not-found.tsx` render the in-app 404 component.
- Next's generated `404.html` did not reliably carry a language attribute, so
  `web/public/404.html` is a self-contained branded fallback and `scripts/postbuild.mjs` copies it
  over `out/404.html`. It has exactly one `<html lang="ru">` and one `<body>`.

## 4. Rendering model

- Every page is a **server component** by default.
- The only client component is the language switch (and native audio elements); no global state.
- Content is imported at build time from `web/content/*.json`; there is no fetch at runtime.
- `generateStaticParams` emits both locales; `dynamicParams = false` in the locale layout.
- `trailingSlash: true` makes every route a directory with `index.html`, which works on any static
  host and on the test server.
- Images are unoptimized because there is no image server; assets are pre-sized and WebP where it
  matters.
- `robots.ts` and `sitemap.ts` are marked `force-static` so the exporter can emit them.
- `lib/site.ts` reads `NEXT_PUBLIC_SITE_URL`; metadata, sitemap and robots never fall back to an
  invented domain. When the variable is unset, the sitemap is empty and robots omits the sitemap URL.
- A static export cannot set HTTP security headers; those belong to the chosen host and are not
  claimed as enforced by this repository.

## 5. Content layer

`web/lib/content.ts` is the only place that knows the JSON shapes:

- typed interfaces for `GameInfo`, `Chapter`, `Character`, `Location`, `Artifact`, `StoryLog`,
  `Puzzle`, `EncyclopediaEntry`, `NewsPost`, `DevlogEntry`, `BuildInfo`;
- `tx(value, locale)` resolves a `{ru, en}` pair;
- `isLocale(value)` is the type guard used by every route;
- `asset(path)` maps a content asset path to the browser file (locations `.webp`, portraits/icons
  `.png`);
- `getChapter(slug)`, `getCharacter(id)` and similar helpers fail loudly at build time if an id is
  missing.

This layer is deliberately boring. If content and site disagree, the build or the content test
fails rather than rendering a blank card.

## 6. Components and layout

| Component | Role |
|---|---|
| `SiteHeader` | wordmark, primary nav, language switch, skip target |
| `SiteFooter` | status line, version, privacy/terms, "local build" notice |
| `PageHeader` | kicker, title, lede, optional readout |
| `Plate` / `Plates` | archive cards for chapters, characters, locations, artifacts |
| `Prose` | long-form text with controlled measure |
| `Entry` | expandable encyclopedia item |
| `DevlogEntry` | two-column devlog layout (header rail + body) |
| `SignalMeter` | decorative 92-day readout, marked `aria-hidden` |
| `LocaleSwitch` | preserves the current path when switching RU/EN |

Layout rules:

- dark archive shell, paper-toned reading surfaces, 1 px rules, no glossy cards;
- max reading width ~72ch; code and data in Cascadia Mono;
- CSS grid with explicit breakpoints at 1080, 900, 720 and 430 px;
- every interactive element has `:focus-visible` and a non-color state;
- no animation that cannot be disabled by `prefers-reduced-motion`.

### Responsive decisions

| Width | Behaviour |
|---|---|
| > 1080 | 4-column artifact grid, 3+2 mechanics grid, 2-column characters/locations |
| ≤ 1080 | artifact grid 2 columns; mechanics reflow |
| ≤ 900 | single-column features; characters/locations stack; devlog becomes one column |
| ≤ 720 | portraits crop 4:5; nav collapses; download card stacks |
| ≤ 430 | portraits square; type scale down; no horizontal overflow at 320 px |

The odd final character card is centered at desktop width; the odd final location becomes a
full-width horizontal feature. These were deliberate fixes after screenshot review, not generic
`nth-child` guesses.

## 7. SEO and metadata

- `metadataBase` uses `NEXT_PUBLIC_SITE_URL` when configured; otherwise no fabricated origin is
  emitted.
- Each page exports `metadata` with title, description, canonical and `hreflang` alternates.
- When configured, `sitemap.xml` includes every localized route (32 URLs in 0.9.2-rc1) with language
  alternates; when unset it is intentionally empty.
- `robots.txt` allows crawling and includes the sitemap URL only when a site URL is configured.
- Open Graph and Twitter cards use `og_card.png` (1200×630).
- Headings are hierarchical: one `h1` per page, `h2` for sections, `h3` only inside a section.
- No keyword stuffing, fake reviews, fake dates or invented press quotes.

## 8. Accessibility

- Skip link to `#main`; landmarks `header`, `nav`, `main`, `footer`.
- Language attribute on `html` follows the route.
- Visible focus ring with sufficient contrast.
- Images have meaningful alt text; decorative elements are `aria-hidden`.
- Audio players have `aria-label` and `preload="metadata"`; duration appears after metadata loads.
- Reduced motion is honored in CSS.
- Text remains readable at 200% zoom; no fixed-height text containers.
- The language switch is a link, not a JavaScript-only toggle, so it works without hydration.

## 9. Performance

- Static HTML, one small CSS file, no web fonts downloaded (system stacks: Bahnschrift / Segoe UI /
  Cascadia Mono with fallbacks).
- Images are pre-sized; location plates and portraits are WebP (alpha preserved); portraits fall from ~7.06 MB to ~0.74 MB total.
- No client-side data fetching, no third-party scripts, no analytics.
- The heaviest page is media (ten stills + three audio files); audio uses metadata preload so the
  browser does not download all tracks up front.
- Bundle size is dominated by the React runtime; the site has no chart, map or animation library.

No Lighthouse score is claimed because no production host or throttled profile was used.

## 10. Tests

`web/tests/` contains:

- `routes.spec.ts` — 16 paths × 2 locales: status 200, one visible `h1`, title, exactly one `<html lang={locale}>` and one `<body>`, no broken images or 4xx assets;
- `content.spec.ts` — 12 artifacts, expandable encyclopedia entries, 10 stills + 3 audio players, real checksum/size, chapter beats/rooms/puzzles;
- `navigation.spec.ts` — locale switch preserves path, chapter card links, mobile nav, root redirect, 404 page;
- `quality.spec.ts` — no horizontal overflow at 320/768/1440 px on four pages, skip link, alt attributes, heading order;
- `locale-language.spec.ts` — exactly one `<html>`/`<body>`, route-correct `lang`, no nested `div[lang]`, no fabricated production domain;
- `audit-responsive.spec.ts` — 37 sitemap pages at 360/390/768/1024/1366/1920 px, asserting no horizontal overflow and visible content;
- `screenshots.spec.ts` — 14 desktop + 3 mobile review screenshots into `reports/screenshots/`.

0.9.2-rc1 runs **79 Playwright tests** (all passed locally).

Playwright config: desktop 1440×900, 4 workers, Chromium headless shell, static server on port
4173. The server is `web/tests/server.mjs`, a tiny dependency-free file server with
correct directory-index and dotted RSC filename handling; Python's `http.server` was rejected
because its 404 page confused the not-found test. This server proves the export can be served, not
that a production host is configured correctly.

Commands:

```powershell
cd D:\NEBULA\web
npm run build
npx tsc --noEmit
npx playwright test
npx playwright test tests/screenshots.spec.ts
```

## 11. Failure modes

| Failure | Symptom | Guard |
|---|---|---|
| Missing content id | build-time `undefined` access | typed loader throws; content test fails |
| Wrong image extension | 404 in browser | `asset()` mapping + screenshot test |
| Route not exported | direct URL 404 | content test visits every route |
| Locale copy missing | raw key or empty card | locale check + content test |
| Layout overflow at 320 px | horizontal scroll | visual test asserts `scrollWidth <= innerWidth` |
| Static export dynamic API | build error "dynamic not configured" | `force-static` on robots/sitemap |

## 12. Boundaries and future work

- The community page is a **statement**, not a live feed. The backend exists but the static site
  does not call it; wiring it would require hosting, auth and moderation.
- The download page reports the local build and checksum but does not host the ZIP publicly.
- No newsletter form is rendered; the backend endpoint is ready but unconnected.
- No CMS. Content changes go through `content/` and a rebuild.
- No i18n routing library; two locales are handled explicitly to keep the export simple.

These are deliberate scope boundaries for an isolated, non-deployed release candidate.