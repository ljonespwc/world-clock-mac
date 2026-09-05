import { defineConfig } from "vite";
import { fileURLToPath } from "node:url";
export default defineConfig({
  server: {
    fs: { strict: true, allow: [fileURLToPath(new URL(".", import.meta.url))] },
    watch: {
      ignored: ["**/.browser-cache/**", "**/evidence/**", "**/test-results/**"],
    },
  },
});
