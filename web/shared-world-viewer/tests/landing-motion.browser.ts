import { test, expect } from "@playwright/test";

test("FAQ motion reverses without jumping and settles after rapid clicks", async ({
  page,
}) => {
  await page.goto("/");
  const disclosure = page.locator(".landing-questions details").first();
  await disclosure.scrollIntoViewIfNeeded();
  const motion = await disclosure.evaluate(async (node) => {
    const summary = node.querySelector("summary")!;
    const closedHeight = node.getBoundingClientRect().height;
    summary.click();
    await new Promise((resolve) => setTimeout(resolve, 100));
    const midHeight = node.getBoundingClientRect().height;
    summary.click();
    const reversedHeight = node.getBoundingClientRect().height;
    return { closedHeight, midHeight, reversedHeight };
  });
  expect(motion.midHeight).toBeGreaterThan(motion.closedHeight + 5);
  expect(Math.abs(motion.reversedHeight - motion.midHeight)).toBeLessThan(2);
  await expect(disclosure).not.toHaveAttribute("open", "");
  await disclosure.locator("summary").evaluate((summary) => {
    (summary as HTMLElement).click();
    (summary as HTMLElement).click();
    (summary as HTMLElement).click();
  });
  await expect(disclosure).toHaveAttribute("open", "");
  await expect(disclosure).not.toHaveClass(/is-animating/);
  await disclosure.locator("summary").focus();
  await page.keyboard.press("Enter");
  await expect(disclosure).not.toHaveAttribute("open", "");
  await expect(disclosure.locator("p")).toBeHidden();
});

test("FAQ respects reduced motion on a narrow screen", async ({ page }) => {
  await page.emulateMedia({ reducedMotion: "reduce" });
  await page.setViewportSize({ width: 390, height: 900 });
  await page.goto("/");
  const disclosure = page.locator(".landing-questions details").last();
  await disclosure.locator("summary").click();
  await expect(disclosure.locator("p")).toBeVisible();
  expect(await disclosure.evaluate((node) => node.getAnimations().length)).toBe(
    0,
  );
  await disclosure.locator("summary").click();
  await expect(disclosure.locator("p")).toBeHidden();
});
