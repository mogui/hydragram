import { defineConfig } from "vite";

// Relative asset paths so the dist works when served from app:// by the host.
export default defineConfig({ base: "./" });
