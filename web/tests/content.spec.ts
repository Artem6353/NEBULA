import { expect, test } from '@playwright/test';

test('artifact archive lists every object', async ({ page }) => {
  await page.goto('/ru/artifacts/');
  await expect(page.locator('.artifact-tile')).toHaveCount(12);
});

test('encyclopedia entries expand', async ({ page }) => {
  await page.goto('/en/encyclopedia/');
  const first = page.locator('details.entry').first();
  await expect(first).not.toHaveAttribute('open', '');
  await first.locator('summary').click();
  await expect(first).toHaveAttribute('open', '');
  await expect(first.locator('.entry-body')).toBeVisible();
});

test('media page exposes ambient previews', async ({ page }) => {
  await page.goto('/ru/media/');
  await expect(page.locator('audio')).toHaveCount(3);
  await expect(page.locator('.stills-grid .still')).toHaveCount(10);
});

test('downloads page publishes checksum and constraints', async ({ page }) => {
  await page.goto('/en/downloads/');
  await expect(page.locator('.build-side')).toContainText('47.8 MB');
  await expect(page.locator('.code-block').last()).toContainText('2a8352e4af1a30b1bf18ec402fe4529481d834664ea9f2315a5a5c4e93e70b72');
  const inactive = page.getByRole('link', { name: 'No public link' });
  await expect(inactive).toHaveAttribute('aria-disabled', 'true');
  await expect(inactive).not.toHaveAttribute('href');
});

test('chapter page shows beats, rooms and puzzles', async ({ page }) => {
  await page.goto('/en/chapters/hydroponics/');
  await expect(page.locator('.beat-list li')).toHaveCount(4);
  await expect(page.locator('.location-plate')).toHaveCount(3);
  await expect(page.locator('.puzzle-row')).toHaveCount(3);
});