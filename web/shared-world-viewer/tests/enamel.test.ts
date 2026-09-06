import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { createHash } from "node:crypto";
import { globeMaps } from "../src/globe-material";
test("all four runtime maps match the approved self-contained enamel package", () => {
  const manifest = JSON.parse(
    readFileSync("assets/enamel/manifest.json", "utf8"),
  );
  assert.equal(globeMaps.length, 4);
  let bytes = 0;
  for (const [name] of globeMaps) {
    const data = readFileSync("public/assets/" + name);
    assert.equal(data.length, manifest.maps[name].bytes);
    assert.equal(
      createHash("sha256").update(data).digest("hex"),
      manifest.maps[name].sha256,
    );
    bytes += data.length;
  }
  assert.equal(bytes, 1854838);
  assert.deepEqual(manifest.dimensions, [2048, 1024]);
});
