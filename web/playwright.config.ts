import { defineConfig, devices } from "@playwright/test";

// Tests run against the built page (`npm run build` first), served by `vite preview`.
export default defineConfig({
  testDir: "tests",
  projects: [{ name: "webkit", use: { ...devices["Desktop Safari"] } }],
  use: { baseURL: "http://localhost:4173" },
  webServer: { command: "npx vite preview --port 4173 --strictPort", url: "http://localhost:4173" },
});
