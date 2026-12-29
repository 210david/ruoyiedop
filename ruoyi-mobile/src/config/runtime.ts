/**
 * 移动端运行时配置读取
 *
 * 优先级（高 → 低）：
 * 1. 部署侧 config.js（window.EDOP_MOBILE_CONFIG，部署时直接修改，无须重新构建）
 * 2. 构建时环境变量（.env / .env.production）
 * 3. 代码默认值
 */

interface EdopMobileConfig {
  apiBase?: string
  title?: string
}

declare global {
  interface Window {
    EDOP_MOBILE_CONFIG?: EdopMobileConfig
  }
}

function readDeployConfig(): EdopMobileConfig {
  // 防御式读取：config.js 未部署或语法异常时不影响启动
  try {
    return window.EDOP_MOBILE_CONFIG || {}
  } catch {
    return {}
  }
}

/** 部署侧配置的默认 API 地址（留空返回空串，由调用方回退环境变量） */
export function getDeployApiBase(): string {
  return (readDeployConfig().apiBase || '').trim()
}

/** 应用标题：config.js > VITE_APP_TITLE */
export function getAppTitle(): string {
  return (readDeployConfig().title || '').trim() || import.meta.env.VITE_APP_TITLE || 'EDOP 移动端'
}
