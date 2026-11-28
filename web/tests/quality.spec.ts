import { expect, test } from '@playwright/test';

const pages = ['/ru/', '/en/chapters/', '/ru/characters/', '/en/downloads/'];

for (const path of pages) {
  test(`no horizontal overflow ${path}`, async ({ page }) => {
    for (const width of [320, 768, 1440]) {
      await page.setViewportSize({ width, height: 900 });
      await page.goto(path);
      const overflow = await page.evaluate(
        () => document.documentElement.scrollWidth - document.documentElement.clientWidth,
      );
      expect(overflow, `overflow at ${width}px`).toBeLessThanOrEqual(1);
    }
  });
}

test('skip link is the first focus stop and reaches main', async ({ page }) => {
  await page.goto('/ru/');
  await page.keyboard.press('Tab');
  const skip = page.locator('.skip-link');
  await expect(skip).toBeFocused();
  await skip.press('Enter');
  await expect(page).toHaveURL(/#content$/);
});

test('every image has an alt attribute', async ({ page }) => {
  for (const path of ['/ru/', '/en/locations/', '/ru/media/', '/en/artifacts/']) {
    await page.goto(path);
    const missing = await page.evaluate(() =>
      Array.from(document.images)
        .filter((image) => !image.hasAttribute('alt'))
        .map((image) => image.src),
    );
    expect(missing, path).toEqual([]);
  }
});

test('headings descend without skipped levels', async ({ page }) => {
  await page.goto('/en/chapters/');
  const levels = await page.evaluate(() =>
    Array.from(document.querySelectorAll('h1, h2, h3, h4')).map((node) => Number(node.tagName[1])),
  );
  for (let index = 1; index < levels.length; index += 1) {
    expect(levels[index] - levels[index - 1]).toBeLessThanOrEqual(1);
  }
});
