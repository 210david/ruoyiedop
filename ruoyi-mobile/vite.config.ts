import { fileURLToPath, URL } from 'node:url'
import { defineConfig, loadEnv } from 'vite'
import vue from '@vitejs/plugin-vue'
import UnoCSS from 'unocss/vite'
import pxToViewport from 'postcss-px-to-viewport-8-plugin'

// 移动端设计稿宽度（Vant 4 基于 375）
const VIEWPORT_WIDTH = 375
// PC 端已占用 81，移动端默认 8099
const DEFAULT_PORT = 8099

export default defineConfig(({ command, mode }) => {
  const env = loadEnv(mode, process.cwd())

  return {
    // 部署在 /m/ 等子路径时使用相对路径，hash 路由无需 nginx rewrite
    base: command === 'build' ? './' : '/',
    plugins: [vue(), UnoCSS()],
    resolve: {
      alias: {
        '@': fileURLToPath(new URL('./src', import.meta.url))
      },
      extensions: ['.mjs', '.js', '.ts', '.jsx', '.tsx', '.json', '.vue']
    },
    css: {
      postcss: {
        plugins: [
          pxToViewport({
            unitToConvert: 'px',
            viewportWidth: VIEWPORT_WIDTH,
            unitPrecision: 5,
            propList: ['*'],
            viewportUnit: 'vw',
            fontViewportUnit: 'vw',
            selectorBlackList: ['.ignore-vw'],
            minPixelValue: 1,
            mediaQuery: false,
            replace: true,
            landscape: false
          })
        ]
      }
    },
    server: {
      host: true,
      port: Number(env.VITE_APP_PORT) || DEFAULT_PORT,
      open: false,
      proxy: {
        '/dev-api': {
          target: env.VITE_APP_PROXY_TARGET || 'http://127.0.0.1:8081',
          changeOrigin: true,
          rewrite: (path) => path.replace(/^\/dev-api/, '')
        }
      }
    },
    build: {
      outDir: 'dist',
      assetsDir: 'assets',
      // 兼容低版本安卓 WebView
      target: 'chrome87',
      sourcemap: false,
      chunkSizeWarningLimit: 1500
    }
  }
})
