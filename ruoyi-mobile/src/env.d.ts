/// <reference types="vite/client" />

declare module '*.vue' {
  import type { DefineComponent } from 'vue'
  const component: DefineComponent<{}, {}, any>
  export default component
}

// 无类型声明的桌面端 touch 模拟插件
declare module '@vant/touch-emulator'

interface ImportMetaEnv {
  /** 应用标题 */
  readonly VITE_APP_TITLE: string
  /** 接口前缀 */
  readonly VITE_APP_BASE_API: string
  /** dev server 端口 */
  readonly VITE_APP_PORT?: string
  /** 本地代理目标 */
  readonly VITE_APP_PROXY_TARGET?: string
}

interface ImportMeta {
  readonly env: ImportMetaEnv
}
