/** Offline operator action: stop the local transport process before running this. */
import { LocalSnapshotStore } from "../server/snapshot-store";
import { CODE_PATTERN } from "../shared/transport";
let input = "";
for await (const chunk of process.stdin) {
  input += chunk.toString();
  if (input.length > 128) throw Error("Supply one code on standard input");
}
const code = input.trim();
if (!CODE_PATTERN.test(code)) throw Error("Supply one code on standard input");
try {
  const store = await LocalSnapshotStore.open({
    directory: ".local-snapshots",
  });
  await store.revoke(code);
  console.log(
    "Snapshot removed. Already downloaded copies and external previews cannot be recalled.",
  );
} catch {
  console.error(
    "Snapshot could not be removed. Check the local store and code.",
  );
  process.exitCode = 1;
}
