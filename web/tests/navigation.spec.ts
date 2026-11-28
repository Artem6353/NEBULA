import { expect, test } from '@playwright/test';

test('locale switch keeps the current page', async ({ page }) => {
  await page.goto('/ru/characters/');
  await page.getByRole('link', { name: 'EN', exact: true }).click();
  await expect(page).toHaveURL(/\/en\/characters\/$/);
  await expect(page.locator('h1')).toContainText(/crew/i);
});

test('chapter plates open chapter pages', async ({ page }) => {
  await page.goto('/ru/chapters/');
  await page.getByRole('link', { name: /Стыковочное кольцо/ }).first().click();
  await expect(page).toHaveURL(/\/ru\/chapters\/docking-ring\/$/);
  await expect(page.locator('.beat-list li')).toHaveCount(4);
});

test('mobile navigation opens and reaches downloads', async ({ page }) => {
  await page.setViewportSize({ width: 390, height: 844 });
  await page.goto('/ru/');
  await page.locator('.mobile-nav summary').click();
  await page.locator('.mobile-panel').getByRole('link', { name: 'Загрузки' }).click();
  await expect(page).toHaveURL(/\/ru\/downloads\/$/);
  await expect(page.locator('.build-card')).toBeVisible();
});

test('root redirects to a locale', async ({ page }) => {
  await page.goto('/', { waitUntil: 'domcontentloaded' });
  await page.waitForURL(/\/(ru|en)\/$/, { timeout: 20_000 });
});

test('unknown path shows the not-found page', async ({ page }) => {
  const response = await page.goto('/ru/this-page-does-not-exist/');
  expect(response?.status()).toBe(404);
  await expect(page.locator('h1')).toContainText('Signal lost');
});