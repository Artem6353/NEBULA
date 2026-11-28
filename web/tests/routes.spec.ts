import { expect, test } from '@playwright/test';
import { readFileSync } from 'node:fs';

const chapters = JSON.parse(readFileSync(new URL('../content/game.json', import.meta.url), 'utf8')).chapters as {
  codename: string;
}[];

const paths = [
  '/',
  '/chapters/',
  ...chapters.map((chapter) => `/chapters/${chapter.codename}/`),
  '/characters/',
  '/locations/',
  '/artifacts/',
  '/encyclopedia/',
  '/devlog/',
  '/media/',
  '/about/',
  '/downloads/',
  '/community/',
  '/privacy/',
  '/terms/',
];

for (const locale of ['ru', 'en'] as const) {
  for (const path of paths) {
    test(`${locale}${path} renders`, async ({ page }) => {
      const failures: string[] = [];
      page.on('response', (response) => {
        if (response.status() >= 400) failures.push(`${response.status()} ${response.url()}`);
      });
      const response = await page.goto(`/${locale}${path}`);
      expect(response?.status()).toBe(200);
      await expect(page.locator('h1')).toHaveCount(1);
      await expect(page.locator('h1')).toBeVisible();
      const title = await page.title();
      expect(title.length).toBeGreaterThan(6);
      await expect(page.locator('html')).toHaveCount(1);
      await expect(page.locator('html')).toHaveAttribute('lang', locale);
      await expect(page.locator('body')).toHaveCount(1);
      const brokenImages = await page.evaluate(() =>
        Array.from(document.images)
          .filter((image) => image.complete && image.naturalWidth === 0)
          .map((image) => image.src),
      );
      expect(brokenImages).toEqual([]);
      const meaningful = failures.filter((entry) => !entry.includes('__next.'));
      expect(meaningful).toEqual([]);
    });
  }
}