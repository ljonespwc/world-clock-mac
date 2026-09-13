import { scrubBy } from "./widget-actions";
import { test, expect } from "@playwright/test";
import AxeBuilder from "@axe-core/playwright";
import { encodeFragment } from "../src/document";
import { exampleWorld } from "../src/example-world";
import { fixture, fixtureBytes, REVIEW_NOW } from "../src/review";

test("homepage shows an explicit public example with a live clock and no import file", async ({
  page,
}) => {
  const instant = REVIEW_NOW + 86400000;
  await page.clock.setFixedTime(instant);
  await page.goto("/");
  await expect(page).toHaveTitle("Mondo — A world clock for Mac");
  await expect(page.locator('meta[property="og:title"]')).toHaveAttribute(
    "content",
    "Mondo — A world clock for Mac",
  );
  await expect(page.locator('meta[property="og:image"]')).toHaveAttribute(
    "content",
    "https://mondoclock.com/assets/mondo-share-preview.png?v=20260913a",
  );
  await expect(page.locator('meta[property="og:image:width"]')).toHaveAttribute(
    "content",
    "1200",
  );
  await expect(
    page.locator('meta[property="og:image:height"]'),
  ).toHaveAttribute("content", "630");
  await expect(page.locator('meta[name="twitter:card"]')).toHaveAttribute(
    "content",
    "summary_large_image",
  );
  const acquisitionLinks = page.getByRole("link", {
    name: "Get Mondo for Mac",
    exact: true,
  });
  await expect(acquisitionLinks).toHaveCount(3);
  for (const link of await acquisitionLinks.all()) {
    await expect(link).toHaveAttribute(
      "href",
      "https://apps.apple.com/us/app/mondo-clock/id6809886360",
    );
  }
  await expect(page.locator(".world-name")).toHaveCount(0);
  await expect(page.locator(".shared-note")).toHaveCount(0);
  await expect(page.locator(".places")).toBeVisible();
  await expect(page.locator(".globe-section")).toBeHidden();
  await expect(page.locator("#app")).toHaveAttribute(
    "data-instant",
    String(instant),
  );
  await expect(page.locator(".review-note")).toHaveCount(0);
  await expect(page.locator("#page-hero-title")).toHaveText(
    "Your people. Their places. One world.",
  );
  await expect(page.locator("#shared-world-note")).toBeHidden();
  await expect(page.locator("#app .get-mac")).toHaveCount(0);
  await expect(page.locator(".interactive-caption")).toHaveText(
    "This is Mondo in action. Choose a place, turn the globe, or move everyone through time.",
  );
  await expect(page.locator(".local-story h2")).toHaveText(
    "Feel closer to the people who matter, wherever they are.",
  );
  await expect(page.locator(".time-story h2")).toHaveText(
    "Move everyone through time together.",
  );
  await expect(page.locator(".world-examples")).toHaveCount(0);
  await expect(page.locator(".landing-footnote")).toHaveCount(0);
  await expect(page.locator(".image-placeholder")).toHaveCount(0);
  await expect(page.locator(".product-frame")).toHaveCount(0);
  await expect(page.locator(".editorial-figure img")).toHaveCount(4);
  await expect(
    page.locator('img[src*="mondo-local-moments-clean"]'),
  ).toHaveCount(1);
  await expect(page.locator('img[src*="mondo-shared-time-rail"]')).toHaveCount(
    1,
  );
  await expect(
    page.locator('img[src*="mondo-world-constellations"]'),
  ).toHaveCount(1);
  await expect(
    page.locator('img[src*="mondo-living-clock-forecast"]'),
  ).toHaveCount(1);
  await expect(page.locator(".living-clock-samples")).toHaveCount(0);
  await expect(page.locator(".living-story .story-deck")).toContainText(
    "extended forecast",
  );
  await expect(page.locator('img[src*="meridian-shared-moment"]')).toHaveCount(
    0,
  );
  await expect(
    page.locator('img[src*="meridian-personal-worlds"]'),
  ).toHaveCount(0);
  await expect(page.getByRole("link", { name: "Download World" })).toHaveCount(
    0,
  );
  await scrubBy(page, 60);
  await expect(page.locator("#app")).toHaveAttribute(
    "data-instant",
    String(instant + 3600000),
  );
  await page
    .getByRole("button", { name: "Return to Now", exact: true })
    .click();
  await expect(page.locator("#app")).toHaveAttribute(
    "data-instant",
    String(instant),
  );
});

test("a World URL parameter uses the supplied snapshot instead of the example", async ({
  page,
}) => {
  const bytes = fixtureBytes("boundaries");
  await page.goto("/?world=" + encodeFragment(bytes).slice(7));
  await expect(page.locator(".world-name")).toHaveText(
    "Five Places Across the Day",
  );
  await expect(page.locator(".shared-note")).toHaveCount(0);
  await expect(page.locator("#shared-world-note")).toBeVisible();
  await expect(page.locator("#shared-world-note")).toHaveText(
    "A World, shared with you.",
  );
  await page.setViewportSize({ width: 390, height: 900 });
  await expect(page.locator("#shared-world-note")).toBeVisible();
  expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBe(
    390,
  );
  await expect(page.locator(".place-row")).toHaveCount(5);
  await expect(page.locator(".hero-name")).toContainText("Kiritimati");
  await expect(page.locator("#worlds-title")).toBeAttached();
  await expect(page.getByRole("link", { name: "Download World" })).toHaveCount(
    0,
  );
});

test("a shared World always opens in Places even when its saved app view was Globe", async ({
  page,
}) => {
  const snapshot = fixture("five");
  snapshot.world.viewPreferences.lastUsedView = "globe";
  const bytes = new TextEncoder().encode(JSON.stringify(snapshot));

  await page.goto("/?world=" + encodeFragment(bytes).slice(7));

  await expect(page.locator(".places")).toBeVisible();
  await expect(page.locator(".globe-section")).toBeHidden();
  await expect(
    page.getByRole("button", { name: "▤ Places", exact: true }),
  ).toHaveAttribute("aria-pressed", "true");
  await expect(
    page.getByRole("button", { name: "◎ Globe", exact: true }),
  ).toHaveAttribute("aria-pressed", "false");
});

test("invalid and ambiguous World parameters do not fall back to the homepage example", async ({
  page,
}) => {
  const encoded = encodeFragment(fixtureBytes("five")).slice(7);
  for (const url of [
    "/?world=",
    "/?world=broken",
    "/?world=" + encoded + "&world=" + encoded,
    "/?world=" + encoded + "#world=" + encoded,
  ]) {
    await page.goto(url);
    await expect(page.getByRole("alert")).toBeVisible();
    await expect(page.locator(".place-row")).toHaveCount(0);
    await expect(
      page.getByRole("link", { name: "Download World" }),
    ).toHaveCount(0);
  }
});

test("landing content reflows, editorial art loads, and acquisition links are consistent", async ({
  page,
}) => {
  await page.goto("/");
  await expect(page.locator(".purchase-reassurance")).toHaveCount(2);
  await expect(page.locator(".purchase-reassurance")).toHaveText([
    "No account required. No ads. No subscription. No in-app purchases.",
    "No account required. No ads. No subscription. No in-app purchases.",
  ]);
  await expect(page.locator(".get-mac-price")).toHaveCount(3);
  await expect(page.locator(".get-mac-price")).toHaveText([
    "US$14.99",
    "US$14.99",
    "US$14.99",
  ]);
  await expect(page.locator(".mac-feature-grid > li")).toHaveCount(4);
  expect(
    await page
      .locator(".worlds-story")
      .evaluate((worlds) =>
        Boolean(
          worlds.compareDocumentPosition(
            document.querySelector(".living-story")!,
          ) & Node.DOCUMENT_POSITION_FOLLOWING,
        ),
      ),
  ).toBe(true);
  const acquisitionStyles = await page
    .locator(".landing-acquisition .get-mac")
    .evaluateAll((buttons) =>
      buttons.map((button) => {
        const style = getComputedStyle(button);
        return {
          backgroundColor: style.backgroundColor,
          borderColor: style.borderColor,
          boxShadow: style.boxShadow,
          color: style.color,
          fontSize: style.fontSize,
          padding: style.padding,
        };
      }),
    );
  expect(acquisitionStyles).toHaveLength(3);
  expect(acquisitionStyles[1]).toEqual(acquisitionStyles[0]);
  expect(acquisitionStyles[2]).toEqual(acquisitionStyles[0]);
  const acquisitionMarks = page.locator(
    ".landing-acquisition .get-mac .get-mac-mark",
  );
  await expect(acquisitionMarks).toHaveCount(3);
  await expect(acquisitionMarks.first()).toHaveAttribute("alt", "");
  await expect(acquisitionMarks.first()).toHaveAttribute(
    "src",
    /mondo-globe-cta-192\.png/,
  );
  const acquisitionNoteStyles = await page
    .locator(".purchase-reassurance")
    .evaluateAll((notes) =>
      notes.map((note) => {
        const style = getComputedStyle(note);
        return { fontSize: style.fontSize, marginTop: style.marginTop };
      }),
    );
  expect(acquisitionNoteStyles).toEqual([
    { fontSize: "14px", marginTop: "10px" },
    { fontSize: "14px", marginTop: "10px" },
  ]);
  for (const width of [390, 820, 1280]) {
    await page.setViewportSize({ width, height: 900 });
    await expect(page.locator(".page-hero-deck")).toHaveCSS(
      "text-align",
      "center",
    );
    await expect(page.locator(".benefit-chapter h2").first()).toHaveCSS(
      "text-align",
      "center",
    );
    expect(
      await page
        .locator(".story-deck")
        .evaluateAll((decks) =>
          decks.every((deck) => getComputedStyle(deck).textAlign === "left"),
        ),
    ).toBe(true);
    await expect(page.locator(".landing-close > p")).toHaveCSS(
      "text-align",
      "center",
    );
    const centeredCopy = page.locator(
      ".page-hero-deck, .story-deck, .landing-close > p",
    );
    const copyLayout = await centeredCopy.evaluateAll((elements) =>
      elements.map((element) => {
        const bounds = element.getBoundingClientRect();
        return {
          center: bounds.left + bounds.width / 2,
          wrapStyle: getComputedStyle(element).textWrapStyle,
        };
      }),
    );
    for (const copy of copyLayout) {
      expect(Math.abs(copy.center - width / 2)).toBeLessThanOrEqual(1);
      expect(copy.wrapStyle).not.toBe("balance");
    }
    await page.locator(".living-story").scrollIntoViewIfNeeded();
    await expect
      .poll(
        () =>
          page
            .locator(".living-art img")
            .evaluateAll((images) =>
              images.every(
                (image) =>
                  (image as HTMLImageElement).complete &&
                  (image as HTMLImageElement).naturalWidth > 0,
              ),
            ),
        { timeout: 15_000 },
      )
      .toBe(true);
    expect(
      await page.evaluate(() => document.documentElement.scrollWidth),
    ).toBe(width);
    const marketingGrids = await page
      .locator(".benefit-chapter")
      .evaluateAll((elements) =>
        elements.map((element) => {
          const columns = getComputedStyle(element).gridTemplateColumns;
          return columns === "none" ? 1 : columns.split(" ").length;
        }),
      );
    expect(Math.max(...marketingGrids)).toBeLessThanOrEqual(2);
    const featureColumns = await page
      .locator(".mac-feature-grid")
      .evaluate(
        (grid) => getComputedStyle(grid).gridTemplateColumns.split(" ").length,
      );
    expect(featureColumns).toBeLessThanOrEqual(2);
    const editorialImages = page.locator(".editorial-figure img");
    for (let index = 0; index < (await editorialImages.count()); index += 1)
      await editorialImages.nth(index).scrollIntoViewIfNeeded();
    await expect
      .poll(
        () =>
          editorialImages.evaluateAll((images) =>
            images.every(
              (image) =>
                (image as HTMLImageElement).complete &&
                (image as HTMLImageElement).naturalWidth > 0,
            ),
          ),
        { timeout: 15_000 },
      )
      .toBe(true);
  }
  const violations = await new AxeBuilder({ page }).analyze();
  expect(violations.violations).toEqual([]);
  await expect(page.locator("#benefits-acquisition .get-mac")).toHaveAttribute(
    "href",
    "https://apps.apple.com/us/app/mondo-clock/id6809886360",
  );
  const offlineQuestion = page.locator(".landing-questions details").last();
  await offlineQuestion.locator("summary").focus();
  await page.keyboard.press("Enter");
  await expect(offlineQuestion.locator("p")).toBeVisible();
  await page.keyboard.press("Enter");
  await expect(offlineQuestion.locator("p")).toBeHidden();
});
