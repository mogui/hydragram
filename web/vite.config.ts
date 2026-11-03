import { cpSync } from "node:fs";
import { defineConfig } from "vite";

// Relative asset paths so the dist works when served from app:// by the host.
// The Excalidraw fonts are self-hosted: copied to dist/fonts, found through EXCALIDRAW_ASSET_PATH.
export default defineConfig({
  base: "./",
  plugins: [
    {
      name: "excalidraw-fonts",
      writeBundle: () => cpSync("node_modules/@excalidraw/excalidraw/dist/prod/fonts", "dist/fonts", { recursive: true }),
    },
  ],
});
