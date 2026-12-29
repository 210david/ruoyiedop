/**
 * 后端服务器地址配置
 * 一套客户端对应多个客户服务器：登录页可配置各自的后端地址，
 * 保存在 localStorage，网络层统一从这里取 API 基地址。
 */

import { getDeployApiBase } from '@/config/runtime'

const SERVER_BASE_KEY = 'edop-mobile:server-base'

/** 用户配置的服务器地址（origin + 可选子路径，末尾无斜杠），未配置时返回空串 */
export function getServerBase(): string {
  const saved = localStorage.getItem(SERVER_BASE_KEY) || ''
  return normalizeServerUrl(saved)
}

/** 保存服务器地址；入参为空或非法时视为清除配置 */
export function setServerBase(input: string): string {
  const normalized = normalizeServerUrl(input)
  if (normalized) {
    localStorage.setItem(SERVER_BASE_KEY, normalized)
  } else {
    localStorage.removeItem(SERVER_BASE_KEY)
  }
  return normalized
}

/**
 * 规范化服务器地址：
 * - 自动补 http:// 前缀（用户输入 192.168.1.10:8081 时）
 * - 去掉末尾斜杠，保留子路径（如 https://host/edop）
 * - 非法输入返回空串
 */
export function normalizeServerUrl(input: string): string {
  const value = (input || '').trim()
  if (!value) return ''
  const withScheme = /^https?:\/\//i.test(value) ? value : `http://${value}`
  try {
    const url = new URL(withScheme)
    if (url.protocol !== 'http:' && url.protocol !== 'https:') return ''
    const path = url.pathname.replace(/\/+$/, '')
    return `${url.origin}${path}`
  } catch {
    return ''
  }
}

/** 地址是否可被解析为合法服务器地址 */
export function isValidServerUrl(input: string): boolean {
  const value = (input || '').trim()
  if (!value) return true // 允许为空 = 使用默认地址
  return !!normalizeServerUrl(value)
}

/**
 * API 基地址优先级（高 → 低）：
 * 1. 登录页用户配置的服务器地址（localStorage）
 * 2. 部署侧 config.js 的 apiBase
 * 3. 构建时环境变量（dev 走 Vite 代理 / 生产走 nginx 前缀）
 */
export function getApiBase(): string {
  return getServerBase() || getDeployApiBase() || import.meta.env.VITE_APP_BASE_API
}

/** 默认连接地址的说明文案（未配置服务器时登录页展示） */
export function getDefaultApiBaseDesc(): string {
  if (import.meta.env.DEV) {
    const target = import.meta.env.VITE_APP_PROXY_TARGET || 'http://127.0.0.1:8081'
    return `开发代理 ${import.meta.env.VITE_APP_BASE_API} → ${target}`
  }
  return `当前部署站点 ${import.meta.env.VITE_APP_BASE_API}`
}
