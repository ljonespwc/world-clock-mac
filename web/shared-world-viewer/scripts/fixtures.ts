import { writeFile, mkdir } from "node:fs/promises";
import { fixtureBytes, reviewNames } from "../src/review";
await mkdir("fixtures", { recursive: true });
for (const name of reviewNames)
  await writeFile("fixtures/" + name + ".meridianworld", fixtureBytes(name));
await writeFile(
  "fixtures/README.md",
  "# Deterministic review fixtures\n\nGenerated with npm run fixtures. These are fictional review data, not user Worlds. Weather and stale weather are demonstrated only by the development review route; their files intentionally contain no weather because native version 1 excludes it. Boundary fixture includes the Date Line, Tromsø, Kathmandu and Lord Howe Island. Freeze the clock at 2026-09-04T18:34:00Z for matched captures; unit tests specify DST and solstice instants explicitly.\n",
);
