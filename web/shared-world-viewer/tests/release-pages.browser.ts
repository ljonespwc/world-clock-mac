import { expect, test } from "@playwright/test";
import AxeBuilder from "@axe-core/playwright";

for (const path of ["/privacy/", "/support/"]) {
  test(`${path} is readable, responsive, and accessible`, async ({ page }) => {
    await page.goto(path);
    await expect(page.locator("h1")).toBeVisible();
    await expect(
      page.locator('a[href="mailto:lancecj@gmail.com"]').first(),
    ).toBeVisible();
    expect(
      await page.evaluate(() => document.documentElement.scrollWidth),
    ).toBe(1280);
    expect((await new AxeBuilder({ page }).analyze()).violations).toEqual([]);

    await page.setViewportSize({ width: 390, height: 844 });
    expect(
      await page.evaluate(() => document.documentElement.scrollWidth),
    ).toBe(390);
    await expect(page.locator("h1")).toBeVisible();
  });
}

test("privacy choices retain readable space after the list", async ({ page }) => {
  await page.goto("/privacy/");
  const choices = page.getByRole("heading", { name: "Your choices" }).locator("..");
  const listBox = await choices.locator("ul").boundingBox();
  const paragraphBox = await choices.locator("ul + p").boundingBox();

  expect(listBox).not.toBeNull();
  expect(paragraphBox).not.toBeNull();
  expect(paragraphBox!.y - (listBox!.y + listBox!.height)).toBeGreaterThanOrEqual(20);
});

test("support explains the current shared-link import journey", async ({ page }) => {
  await page.goto("/support/");
  await expect(page.getByRole("link", { name: "lancecj@gmail.com" })).toBeVisible();
  await expect(page.getByRole("link", { name: "Email support" })).toHaveCount(0);
  await expect(page.getByText("install it from the Mac App Store")).toBeVisible();
  await expect(page.getByText("independent copy.")).toBeVisible();
  await expect(page.getByText("choose Open in Mondo")).toHaveCount(0);
});
