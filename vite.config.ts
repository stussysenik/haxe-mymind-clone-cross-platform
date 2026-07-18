import { defineConfig } from 'vite'
import UnoCSS from 'unocss/vite'

const API_URL = process.env.MYMIND_API_URL ?? 'http://localhost:3000'

export default defineConfig(({ command }) => ({
  root: 'www',
  plugins: [UnoCSS()],
  define: {
    // Read by ui.Platform.apiBaseUrl(). Empty while serving, so requests go
    // through the /v1 proxy below instead of cross-origin (no CORS in dev).
    __MYMIND_API_URL__: JSON.stringify(command === 'serve' ? '' : API_URL),
  },
  server: {
    // HMR off under `bun run perf`. An HMR remount mid-run re-runs the harness
    // entry, which appends a second page of fixtures and silently doubles the
    // card count under measurement — a contaminated baseline that still looks
    // plausible. Gated on the env var rather than disabled outright so ordinary
    // `bun run dev` keeps hot reload. (Vite has no `--no-hmr` CLI flag.)
    hmr: process.env.MYMIND_PERF !== '1',
    port: 5173,
    proxy: {
      '/v1': { target: API_URL, changeOrigin: true },
    },
  },
  build: {
    outDir: '../dist',
    emptyOutDir: true,
  },
}))
