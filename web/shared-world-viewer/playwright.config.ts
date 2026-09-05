import { defineConfig } from "@playwright/test";
import { existsSync } from "node:fs";
process.env.PLAYWRIGHT_BROWSERS_PATH = ".browser-cache/playwright";
export default defineConfig({
  testDir: "tests",
  testMatch: "*.browser.ts",
  fullyParallel: false,
  workers: 2,
  timeout: 30000,
  reporter: [
    ["list"],
    ["json", { outputFile: "evidence/browser-results.json" }],
  ],
  use: {
    baseURL: "http://127.0.0.1:4177",
    viewport: { width: 1280, height: 900 },
    locale: "en-US",
    screenshot: "only-on-failure",
    trace: "retain-on-failure",
  },
  webServer: [
    {
      command: "npx tsx tests/live-review-server.ts",
      url: "http://127.0.0.1:4185",
      reuseExistingServer: false,
    },
    {
      command: "npx vite preview --host 127.0.0.1 --port 4177 --strictPort",
      url: "http://127.0.0.1:4177",
      reuseExistingServer: false,
    },
    {
      command: "npm run weather:fixtures",
      url: "http://127.0.0.1:4180",
      reuseExistingServer: false,
    },
  ],
  projects: [
    { name: "chrome", use: { browserName: "chromium", channel: "chrome" } },
    { name: "firefox-engine", use: { browserName: "firefox" } },
    { name: "webkit-engine", use: { browserName: "webkit" } },
    ...(existsSync("/Applications/Microsoft Edge.app")
      ? [
          {
            name: "edge",
            use: { browserName: "chromium" as const, channel: "msedge" },
          },
        ]
      : []),
  ],
});
