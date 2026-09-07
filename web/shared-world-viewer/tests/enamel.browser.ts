import { scrubBy } from "./widget-actions";
import { test, expect } from "@playwright/test";
import { fixtureBytes, REVIEW_NOW } from "../src/review";
import { encodeFragment } from "../src/document";
import { sunDirection } from "../src/solar";
const url = "/" + encodeFragment(fixtureBytes("five"));
test("older WebGL without explicit texture gradients retains all four maps and a usable globe", async ({
  page,
}) => {
  await page.addInitScript(() => {
    const original = WebGLRenderingContext.prototype.getExtension;
    WebGLRenderingContext.prototype.getExtension = function (name: string) {
      if (["OES_standard_derivatives", "EXT_shader_texture_lod"].includes(name))
        return null;
      return original.call(this, name);
    };
  });
  await open(page);
  expect(
    await page.evaluate(() => {
      const gl = document
        .querySelector<HTMLCanvasElement>("#earth")!
        .getContext("webgl")!;
      return Array.from({ length: 4 }, (_, i) => {
        gl.activeTexture(gl.TEXTURE0 + i);
        return gl.getTexParameter(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER);
      });
    }),
  ).toEqual([9729, 9729, 9729, 9729]);
});
async function open(page: import("@playwright/test").Page) {
  await page.clock.setFixedTime(REVIEW_NOW);
  await page.goto(url);
  await page.getByRole("button", { name: "◎ Globe", exact: true }).click();
  await expect(page.locator("#earth")).toHaveAttribute(
    "data-instant",
    String(REVIEW_NOW),
  );
}

test("four mipmapped maps shade real relief and roughness; Sun, markers and emission remain geographic", async ({
  page,
}) => {
  await open(page);
  const result = await page.evaluate(() => {
    const canvas = document.querySelector<HTMLCanvasElement>("#earth")!,
      gl = canvas.getContext("webgl")!;
    const program = gl.getParameter(gl.CURRENT_PROGRAM) as WebGLProgram;
    const textures = Array.from({ length: 4 }, (_, i) => {
      gl.activeTexture(gl.TEXTURE0 + i);
      return {
        texture: gl.getParameter(gl.TEXTURE_BINDING_2D) as WebGLTexture,
        min: gl.getTexParameter(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER),
        wrapS: gl.getTexParameter(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S),
        wrapT: gl.getTexParameter(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T),
      };
    });
    const pixels = () => {
      gl.drawArrays(gl.TRIANGLES, 0, 6);
      const p = new Uint8Array(canvas.width * canvas.height * 4);
      gl.readPixels(
        0,
        0,
        canvas.width,
        canvas.height,
        gl.RGBA,
        gl.UNSIGNED_BYTE,
        p,
      );
      return p;
    };
    const base = pixels();
    const difference = (p: Uint8Array) =>
      p.reduce((sum, x, i) => sum + Math.abs(x - base[i]), 0) / p.length;
    const replace = (index: number, rgb: number[]) => {
      gl.activeTexture(gl.TEXTURE0 + index);
      const t = gl.createTexture()!;
      gl.bindTexture(gl.TEXTURE_2D, t);
      gl.texImage2D(
        gl.TEXTURE_2D,
        0,
        gl.RGB,
        1,
        1,
        0,
        gl.RGB,
        gl.UNSIGNED_BYTE,
        new Uint8Array(rgb),
      );
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR);
      const diff = difference(pixels());
      gl.bindTexture(gl.TEXTURE_2D, textures[index].texture);
      gl.deleteTexture(t);
      return diff;
    };
    const relief = replace(2, [128, 128, 255]);
    const roughness = replace(3, [255, 255, 255]);
    const sun = Array.from(
      gl.getUniform(
        program,
        gl.getUniformLocation(program, "sun")!,
      ) as Float32Array,
    );
    gl.uniform3fv(
      gl.getUniformLocation(program, "sun"),
      sun.map((x) => -x),
    );
    const night = pixels();
    gl.activeTexture(gl.TEXTURE1);
    const t = gl.createTexture()!;
    gl.bindTexture(gl.TEXTURE_2D, t);
    gl.texImage2D(
      gl.TEXTURE_2D,
      0,
      gl.RGB,
      1,
      1,
      0,
      gl.RGB,
      gl.UNSIGNED_BYTE,
      new Uint8Array([0, 0, 0]),
    );
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR);
    const dark = pixels();
    const emission =
      dark.reduce((sum, x, i) => sum + Math.abs(x - night[i]), 0) / dark.length;
    gl.bindTexture(gl.TEXTURE_2D, textures[1].texture);
    gl.deleteTexture(t);
    gl.uniform3fv(gl.getUniformLocation(program, "sun"), sun);
    pixels();
    return {
      maps: textures.map(({ texture, ...r }) => ({ ...r, present: !!texture })),
      relief,
      roughness,
      emission,
      sun,
      error: gl.getError(),
    };
  });
  expect(result.maps).toEqual(
    Array(4).fill({ present: true, min: 9987, wrapS: 10497, wrapT: 33071 }),
  );
  expect(result.relief).toBeGreaterThan(0.01);
  expect(result.roughness).toBeGreaterThan(0.001);
  expect(result.emission).toBeGreaterThan(0.01);
  expect(result.error).toBe(0);
  result.sun.forEach((x, i) =>
    expect(x).toBeCloseTo(sunDirection(REVIEW_NOW)[i], 6),
  );
  for (const [accessibleName, title] of [
    ["Focus Lance, Vancouver", "Lance · Vancouver"],
    ["Focus Mum, London", "Mum · London"],
    ["Focus Kenji, Tokyo", "Kenji · Tokyo"],
    ["Focus Ava, Sydney", "Ava · Sydney"],
  ]) {
    await page
      .getByRole("button", { name: accessibleName, exact: true })
      .click();
    await expect(page.locator(".marker.selected")).toHaveAttribute(
      "title",
      title,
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
      .toBeLessThan(0.5);
    const alignment = await page.locator(".marker.selected").evaluate((n) => {
      const marker = n.getBoundingClientRect(),
        host = n.parentElement!.getBoundingClientRect();
      return {
        x: parseFloat((n as HTMLElement).style.left) - host.width / 2,
        y: parseFloat((n as HTMLElement).style.top) - host.height / 2,
        visible: marker.width > 0,
      };
    });
    // Renderer dimensions use integer clientWidth/Height; CSS boxes can be fractional.
    expect(Math.abs(alignment.x)).toBeLessThan(0.5);
    expect(Math.abs(alignment.y)).toBeLessThan(0.5);
    expect(alignment.visible).toBe(true);
  }
  const before = await page.locator("#earth").screenshot();
  await scrubBy(page, 60);
  await expect(page.locator("#earth")).toHaveAttribute(
    "data-instant",
    String(REVIEW_NOW + 3600000),
  );
  expect(
    Buffer.compare(before, await page.locator("#earth").screenshot()),
  ).not.toBe(0);
  await page
    .getByRole("button", { name: "Return to Now", exact: true })
    .click();
  await expect(page.locator("#earth")).toHaveAttribute(
    "data-instant",
    String(REVIEW_NOW),
  );
});

test("decoded linear PNG data retain seam and pole conventions; full rotation and polar rendering", async ({
  page,
}) => {
  await open(page);
  const maps = await page.evaluate(() => {
    const gl = document
      .querySelector<HTMLCanvasElement>("#earth")!
      .getContext("webgl")!;
    return ["earth-normal.png", "earth-roughness.png"].map((name, index) => {
      gl.activeTexture(gl.TEXTURE2 + index);
      const texture = gl.getParameter(gl.TEXTURE_BINDING_2D) as WebGLTexture;
      const framebuffer = gl.createFramebuffer()!;
      gl.bindFramebuffer(gl.FRAMEBUFFER, framebuffer);
      gl.framebufferTexture2D(
        gl.FRAMEBUFFER,
        gl.COLOR_ATTACHMENT0,
        gl.TEXTURE_2D,
        texture,
        0,
      );
      if (gl.checkFramebufferStatus(gl.FRAMEBUFFER) !== gl.FRAMEBUFFER_COMPLETE)
        throw new Error("Cannot read uploaded data map");
      const c = { width: 2048, height: 1024 };
      const d = new Uint8Array(c.width * c.height * 4);
      gl.readPixels(0, 0, c.width, c.height, gl.RGBA, gl.UNSIGNED_BYTE, d);
      gl.bindFramebuffer(gl.FRAMEBUFFER, null);
      gl.deleteFramebuffer(framebuffer);
      let maxSeam = 0;
      for (let y = 0; y < c.height; y++)
        for (let k = 0; k < 3; k++)
          maxSeam = Math.max(
            maxSeam,
            Math.abs(
              d[y * c.width * 4 + k] - d[(y * c.width + c.width - 1) * 4 + k],
            ),
          );
      const poles = [
        ...d.slice(0, 3),
        ...d.slice(
          (c.height - 1) * c.width * 4,
          (c.height - 1) * c.width * 4 + 3,
        ),
      ];
      return { name, width: c.width, height: c.height, maxSeam, poles };
    });
  });
  for (const m of maps) {
    expect([m.width, m.height]).toEqual([2048, 1024]);
    expect(m.maxSeam).toBe(0);
  }
  expect(maps[0].poles).toEqual([128, 128, 255, 128, 128, 255]);
  const canvas = page.locator("#earth");
  const renderedPitch = () =>
    page.evaluate(() => {
      const gl = document
        .querySelector<HTMLCanvasElement>("#earth")!
        .getContext("webgl")!;
      const program = gl.getParameter(gl.CURRENT_PROGRAM) as WebGLProgram;
      return (
        gl.getUniform(
          program,
          gl.getUniformLocation(program, "rotation")!,
        ) as Float32Array
      )[1];
    });
  await canvas.focus();
  for (let i = 0; i < 53; i++) await page.keyboard.press("ArrowRight");
  await page.screenshot({
    path: "evidence/enamel-rotation-" + test.info().project.name + ".png",
  });
  for (let i = 0; i < 30; i++) await page.keyboard.press("ArrowUp");
  await expect.poll(renderedPitch).toBeCloseTo(-Math.PI / 2, 6);
  await canvas.screenshot({
    path: "evidence/enamel-south-pole-" + test.info().project.name + ".png",
  });
  for (let i = 0; i < 30; i++) await page.keyboard.press("ArrowDown");
  await expect.poll(renderedPitch).toBeCloseTo(Math.PI / 2, 6);
  await canvas.screenshot({
    path: "evidence/enamel-north-pole-" + test.info().project.name + ".png",
  });
  await page.emulateMedia({ reducedMotion: "reduce" });
  const count = await canvas.getAttribute("data-renders");
  await page.waitForTimeout(350);
  expect(await canvas.getAttribute("data-renders")).toBe(count);
});

test("context loss stops queued draws and leaves weather, time and Places usable", async ({
  page,
}) => {
  await open(page);
  await page.evaluate(() =>
    document
      .querySelector<HTMLCanvasElement>("#earth")!
      .getContext("webgl")!
      .getExtension("WEBGL_lose_context")!
      .loseContext(),
  );
  await expect(page.locator(".globe-status")).toContainText(
    "Globe unavailable",
  );
  const renders = await page.locator("#earth").getAttribute("data-renders");
  await scrubBy(page, 60);
  await expect(page.locator("#app")).toHaveAttribute(
    "data-instant",
    String(REVIEW_NOW + 3600000),
  );
  expect(await page.locator("#earth").getAttribute("data-renders")).toBe(
    renders,
  );
  await page.getByRole("button", { name: "▤ Places", exact: true }).click();
  await expect(page.locator(".hero-clock")).toBeVisible();
  await page.reload();
  await page.getByRole("button", { name: "◎ Globe", exact: true }).click();
  await expect(page.locator("#earth")).toHaveAttribute(
    "data-renders",
    /^[1-9]/,
  );
});
test("normal-map failure cleans up a partial load without preventing clock exploration", async ({
  page,
}) => {
  await page.route("**/earth-normal.png*", (r) => r.abort());
  await page.clock.setFixedTime(REVIEW_NOW);
  await page.goto(url);
  await page.getByRole("button", { name: "◎ Globe", exact: true }).click();
  await expect(page.locator(".globe-status")).toContainText(
    "Globe imagery unavailable",
  );
  await scrubBy(page, 60);
  await expect(page.locator(".detail-clock")).toBeVisible();
  expect(await page.locator("#earth").getAttribute("data-renders")).toBe(null);
});
