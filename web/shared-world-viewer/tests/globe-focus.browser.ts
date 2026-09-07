import { test, expect } from "@playwright/test";
import { encodeFragment } from "../src/document";
import { fixtureBytes } from "../src/review";

async function centered(page: import("@playwright/test").Page) {
  // Let selection reach the renderer before inspecting the selected marker.
  await page.evaluate(
    () =>
      new Promise((resolve) =>
        requestAnimationFrame(() => requestAnimationFrame(resolve)),
      ),
  );
  await expect
    .poll(() =>
      page.locator(".marker.selected").evaluate((n) => {
        const host = n.parentElement!;
        return Math.hypot(
          parseFloat((n as HTMLElement).style.left) - host.clientWidth / 2,
          parseFloat((n as HTMLElement).style.top) - host.clientHeight / 2,
        );
      }),
    )
    .toBeLessThan(0.000001);
}
test.beforeEach(async ({ page }) => {
  await page.goto("/" + encodeFragment(fixtureBytes("five")));
  await page.getByRole("button", { name: "◎ Globe", exact: true }).click();
  await expect(page.locator("#earth")).toHaveAttribute("data-renders", /[1-9]/);
});

test("globe labels ease along the short route, arrive exactly and become idle", async ({
  page,
}) => {
  const frames = await page.evaluate(async () => {
    const canvas = document.querySelector("canvas")!;
    const gl = canvas.getContext("webgl")!;
    const program = gl.getParameter(gl.CURRENT_PROGRAM);
    const rotation = () =>
      Array.from(
        gl.getUniform(program, gl.getUniformLocation(program, "rotation")!),
      ) as number[];
    const values = [rotation()];
    Array.from(document.querySelectorAll<HTMLButtonElement>(".marker"))
      .find((b) => b.getAttribute("aria-label") === "Focus Kenji, Tokyo")!
      .click();
    const started = performance.now();
    do {
      await new Promise(requestAnimationFrame);
      values.push(rotation());
    } while (performance.now() - started < 650);
    return values;
  });
  expect(frames.length).toBeGreaterThan(5);
  const delta = frames.at(-1)![0] - frames[0][0];
  expect(delta).toBeGreaterThan(1);
  expect(delta).toBeLessThan(Math.PI);
  expect(
    frames.some(
      (f) => f[0] > frames[0][0] + 0.1 && f[0] < frames.at(-1)![0] - 0.1,
    ),
  ).toBe(true);
  for (let i = 1; i < frames.length; i++)
    expect(Math.abs(frames[i][0] - frames[i - 1][0])).toBeLessThan(0.5);
  await centered(page);
  // Sydney is visible from Tokyo and exercises the on-globe selection route.
  await page
    .getByRole("button", { name: "Focus Ava, Sydney", exact: true })
    .click();
  await expect(page.locator(".detail-name")).toHaveText("Sydney (Ava)");
  await centered(page);
  const count = await page.locator("#earth").getAttribute("data-renders");
  await page.waitForTimeout(650);
  expect(await page.locator("#earth").getAttribute("data-renders")).toBe(count);
});

test("every facing marker has a readable translucent label without hover", async ({
  page,
}) => {
  for (const name of [
    "Focus Lance, Vancouver",
    "Focus Kenji, Tokyo",
    "Focus Mum, London",
  ]) {
    await page.getByRole("button", { name, exact: true }).click();
    await centered(page);
    const labels = await page
      .locator(".marker:not([hidden]) .marker-label")
      .evaluateAll((nodes) =>
        nodes.map((n) => {
          const css = getComputedStyle(n),
            box = n.getBoundingClientRect();
          return {
            text: n.textContent,
            opacity: css.opacity,
            background: css.backgroundColor,
            radius: css.borderRadius,
            width: box.width,
            height: box.height,
          };
        }),
      );
    expect(labels.length).toBeGreaterThan(1);
    for (const label of labels) {
      expect(label.text).toBeTruthy();
      expect(label.opacity).toBe("1");
      expect(label.background).toMatch(/^rgba\(5, 7, 9, 0\.7/);
      expect(label.radius).toBe("999px");
      expect(label.width).toBeGreaterThan(20);
      expect(label.height).toBeGreaterThan(20);
    }
  }
});

test("retargeting, direct rotation, hiding and reduced motion stop the focus animation cleanly", async ({
  page,
}) => {
  await page
    .getByRole("button", { name: "Focus Kenji, Tokyo", exact: true })
    .click();
  await page
    .getByRole("button", { name: "Focus Mum, London", exact: true })
    .click();
  await centered(page);
  await expect(page.locator(".detail-name")).toHaveText("London (Mum)");
  await page
    .getByRole("button", { name: "Focus Kenji, Tokyo", exact: true })
    .click();
  await page.locator("#earth").press("ArrowLeft");
  await page.waitForTimeout(80);
  const interrupted = await page.locator("#earth").getAttribute("data-renders");
  await page.waitForTimeout(550);
  expect(await page.locator("#earth").getAttribute("data-renders")).toBe(
    interrupted,
  );
  await page
    .getByRole("button", { name: "Focus Mum, London", exact: true })
    .click();
  await page.getByRole("button", { name: "▤ Places", exact: true }).click();
  const hidden = await page.locator("#earth").getAttribute("data-renders");
  await page.waitForTimeout(550);
  expect(await page.locator("#earth").getAttribute("data-renders")).toBe(
    hidden,
  );
  await page.getByRole("button", { name: "◎ Globe", exact: true }).click();
  await centered(page);
  await page.emulateMedia({ reducedMotion: "reduce" });
  await page
    .getByRole("button", { name: "Focus Kenji, Tokyo", exact: true })
    .click();
  await centered(page);
  const reduced = await page.locator("#earth").getAttribute("data-renders");
  await page.waitForTimeout(550);
  expect(await page.locator("#earth").getAttribute("data-renders")).toBe(
    reduced,
  );
});
