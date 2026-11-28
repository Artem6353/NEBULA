import { expect, test } from '@playwright/test';

const localizedPages = [
  { path: '/ru/', lang: 'ru' },
  { path: '/en/', lang: 'en' },
  { path: '/ru/chapters/', lang: 'ru' },
  { path: '/en/chapters/', lang: 'en' },
  { path: '/ru/downloads/', lang: 'ru' },
  { path: '/en/downloads/', lang: 'en' },
];

for (const { path, lang } of localizedPages) {
  test(`document language matches ${path}`, async ({ page }) => {
    await page.goto(path);
    expect(await page.locator('html').count()).toBe(1);
    expect(await page.locator('body').count()).toBe(1);
    expect(await page.locator('html').getAttribute('lang')).toBe(lang);
    expect(await page.locator('div[lang]').count()).toBe(0);
  });
}

test('no fabricated production domain in page metadata', async ({ page }) => {
  await page.goto('/ru/');
  const html = await page.content();
  expect(html).not.toContain('nebula.local');
});
