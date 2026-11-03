import { defineConfig, devices } from "@playwright/test";

// Tests run against the built page (`npm run build` first), served by `vite preview`.
// PAGINA_PORT lets parallel worktrees run the suite side by side.
const port = Number(process.env.PAGINA_PORT ?? 4173);

export default defineConfig({
  testDir: "tests",
  projects: [{ name: "webkit", use: { ...devices["Desktop Safari"] } }],
  use: { baseURL: `http://localhost:${port}` },
  webServer: { command: `npx vite preview --port ${port} --strictPort`, url: `http://localhost:${port}` },
});
