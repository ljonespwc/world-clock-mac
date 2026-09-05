import { readFile } from "node:fs/promises";
import { decodeDocument, encodeFragment } from "../src/document";
const path = process.argv[2];
if (!path)
  throw new Error(
    "Usage: npm run link -- fixtures/five.meridianworld [http://127.0.0.1:4176/]",
  );
const snapshot = decodeDocument(await readFile(path));
const base = new URL(process.argv[3] ?? "http://127.0.0.1:4176/");
base.hash = encodeFragment(snapshot.bytes);
console.log(base.href);
