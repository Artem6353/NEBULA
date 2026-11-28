import { test } from '@playwright/test';
import { mkdirSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

const out = fileURLToPath(new URL('../../reports/screenshots/', import.meta.url));

const shots = [
  ['/ru/', 'home-ru'],
  ['/en/', 'home-en'],
  ['/ru/chapters/', 'chapters-ru'],
  ['/ru/chapters/docking-ring/', 'chapter-docking-ring'],
  ['/ru/characters/', 'characters-ru'],
  ['/en/locations/', 'locations-en'],
  ['/ru/artifacts/', 'artifacts-ru'],
  ['/ru/downloads/', 'downloads-ru'],
  ['/ru/chapters/', 'chapters-index-ru'],
  ['/ru/encyclopedia/', 'encyclopedia-ru'],
  ['/ru/devlog/', 'devlog-ru'],
  ['/ru/media/', 'media-ru'],
  ['/ru/about/', 'about-ru'],
  ['/ru/community/', 'community-ru'],
];

const mobileShots = [
  ['/ru/', 'home-ru-mobile'],
  ['/ru/chapters/hydroponics/', 'chapter-hydroponics-mobile'],
  ['/ru/downloads/', 'downloads-ru-mobile'],
];

test.beforeAll(() => mkdirSync(out, { recursive: true }));

for (const [path, name] of shots) {
  test(`screenshot ${name}`, async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 1000 });
    await page.goto(path);
    await page.evaluate(() => document.fonts.ready);
    await page.screenshot({ path: `${out}${name}.png`, fullPage: true });
  });
}

for (const [path, name] of mobileShots) {
  test(`screenshot ${name}`, async ({ page }) => {
    await page.setViewportSize({ width: 390, height: 844 });
    await page.goto(path);
    await page.evaluate(() => document.fonts.ready);
    await page.screenshot({ path: `${out}${name}.png`, fullPage: true });
  });
}