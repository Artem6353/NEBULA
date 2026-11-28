import { expect, test } from '@playwright/test';
import { readFileSync } from 'node:fs';

const widths = [360, 390, 768, 1024, 1366, 1920];
const sitemap = readFileSync(new URL('../out/sitemap.xml', import.meta.url), 'utf8');
const paths = [...new Set(
  [...sitemap.matchAll(/<loc>([^<]+)<\/loc>/g)].map((match) => new URL(match[1]).pathname),
)];

for (const width of widths) {
  test(`audit viewport ${width}px across every sitemap page`, async ({ page }) => {
    test.setTimeout(180_000);
    const errors: string[] = [];
    page.on('console', (message) => {
      if (message.type() === 'error') errors.push(`console: ${message.text()}`);
    });
    page.on('pageerror', (error) => errors.push(`pageerror: ${error.message}`));
    page.on('response', (response) => {
      if (response.status() >= 400) errors.push(`${response.status()} ${response.url()}`);
    });
    await page.setViewportSize({ width, height: 900 });

    for (const path of paths) {
      const response = await page.goto(path, { waitUntil: 'domcontentloaded' });
      expect(response?.status(), `${width}px ${path} status`).toBe(200);
      await page.evaluate(() => document.fonts.ready);
      const overflow = await page.evaluate(
        () => document.documentElement.scrollWidth - document.documentElement.clientWidth,
      );
      expect(overflow, `${width}px ${path} horizontal overflow`).toBeLessThanOrEqual(1);
      expect(await page.locator('h1').count(), `${width}px ${path} h1`).toBe(1);
    }

    expect(errors, `${width}px console errors`).toEqual([]);
  });
}
