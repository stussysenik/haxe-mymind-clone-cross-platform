import { defineConfig } from 'vite'
import UnoCSS from 'unocss/vite'

const API_URL = process.env.MYMIND_API_URL ?? 'http://localhost:3000'

export default defineConfig({
  root: 'www',
  plugins: [UnoCSS()],
  define: {
    // read by core.Api via Compiler.getDefine-free runtime lookup
    __MYMIND_API_URL__: JSON.stringify(API_URL),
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
})
