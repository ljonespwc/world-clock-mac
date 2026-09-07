import type { Page } from "@playwright/test";

// Drive the shared range input, which is available in both views at every width.
export async function scrubBy(page: Page, minutes: number) {
  await page.locator(".shared-ruler").evaluate((element, delta) => {
    const input = element as HTMLInputElement;
    input.value = String(Number(input.value) + delta);
    input.dispatchEvent(new Event("input", { bubbles: true }));
  }, minutes);
}
