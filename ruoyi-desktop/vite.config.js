import { defineConfig } from 'vite'
import vue from '@vitejs/plugin-vue'
import path from 'path'
import fs from 'fs'

/**
 * 开发环境下载包直出：安装包体积大且每次打包都会换版本号，
 * dev 下直接从 release/ 目录按文件名返回，页面上的「立即下载」在本地就能点通；
 * 生产仍走后端 /download/ 静态目录。
 */
function devDownloadStatic() {
  return {
    name: 'edop-dev-download-static',
    configureServer(server) {
      server.middlewares.use('/download', (req, res, next) => {
        if (req.method !== 'GET' && req.method !== 'HEAD') return next()
        let name = ''
        try { name = decodeURIComponent((req.url || '').split('?')[0]) } catch { return next() }
        name = name.replace(/^\/+/, '')
        // 只放行 release 根目录下的 .exe，防目录穿越
        if (!/^[^/\\]+\.exe$/i.test(name)) return next()
        const file = path.resolve(__dirname, 'release', name)
        if (!file.startsWith(path.resolve(__dirname, 'release') + path.sep) || !fs.existsSync(file)) {
          res.statusCode = 404
          res.setHeader('Content-Type', 'application/json; charset=utf-8')
          res.end(JSON.stringify({ code: 404, msg: '安装包不存在：' + name }))
          return
        }
        const stat = fs.statSync(file)
        res.statusCode = 200
        res.setHeader('Content-Type', 'application/octet-stream')
        res.setHeader('Content-Length', stat.size)
        res.setHeader('Content-Disposition', `attachment; filename*=UTF-8''${encodeURIComponent(name)}`)
        if (req.method === 'HEAD') return res.end()
        fs.createReadStream(file).pipe(res)
      })
    }
  }
}

export default defineConfig({
  plugins: [vue(), devDownloadStatic()],
  resolve: {
    alias: {
      '@': path.resolve(__dirname, 'src')
    }
  },
  server: {
    port: 5173,
    // 代理到后端 82 端口
    proxy: {
      '/api': { target: 'http://localhost:82', changeOrigin: true, rewrite: p => p.replace(/^\/api/, '') },
      '/ws':  { target: 'ws://localhost:82', ws: true, changeOrigin: true }
    }
  },
  base: './'
})
