import { defineConfig, loadEnv } from "vite";
import { fileURLToPath } from "node:url";
import { productName, escapeHTML } from "./shared/presentation";
export default defineConfig(({ mode }) => ({
  plugins: [
    {
      name: "product-presentation",
      transformIndexHtml(html) {
        const brand = productName(
          loadEnv(mode, process.cwd()).VITE_PRODUCT_NAME,
        );
        return html.replaceAll("Meridian", escapeHTML(brand));
      },
    },
  ],
  server: {
    fs: { strict: true, allow: [fileURLToPath(new URL(".", import.meta.url))] },
    watch: {
      ignored: ["**/.browser-cache/**", "**/evidence/**", "**/test-results/**"],
    },
  },
}));
