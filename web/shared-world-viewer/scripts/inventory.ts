import { readFile, writeFile, readdir, stat } from "node:fs/promises";
import { createHash } from "node:crypto";
import { gzipSync } from "node:zlib";
const lock = JSON.parse(await readFile("package-lock.json", "utf8"));
const dependencies = [];
for (const [path, meta] of Object.entries<any>(lock.packages)) {
  if (!path) continue;
  let pkg;
  try {
    pkg = JSON.parse(await readFile(path + "/package.json", "utf8"));
  } catch {
    continue;
  }
  dependencies.push({
    name: pkg.name,
    version: pkg.version,
    license: pkg.license ?? meta.license ?? "See package",
    developmentOnly: !!meta.dev,
  });
}
await writeFile(
  "evidence/dependencies.json",
  JSON.stringify(dependencies, null, 2),
);
const files: {
  file: string;
  bytes: number;
  gzipBytes: number;
  sha256: string;
}[] = [];
async function walk(path: string) {
  for (const name of await readdir(path)) {
    const f = path + "/" + name;
    if ((await stat(f)).isDirectory()) await walk(f);
    else {
      const b = await readFile(f);
      files.push({
        file: f,
        bytes: b.length,
        gzipBytes: gzipSync(b).length,
        sha256: createHash("sha256").update(b).digest("hex"),
      });
    }
  }
}
await walk("dist");
await writeFile("evidence/bundle.json", JSON.stringify(files, null, 2));
