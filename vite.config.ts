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
