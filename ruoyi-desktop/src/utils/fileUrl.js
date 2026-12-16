/**
 * 文件/头像 URL 统一处理
 * - /profile/** 资源需要带 token 走 /common/file/access 代理(后端做了鉴权)
 * - token 从桌面端 localStorage 取
 */
import { getServerUrl } from './serverConfig'

/** 桌面端登录 token(去掉 Bearer 前缀) */
export function getDesktopToken() {
  try {
    let t = localStorage.getItem('edop_token') || localStorage.getItem('Authorization') || ''
    if (t.startsWith('Bearer ')) t = t.substring(7)
    return t
  } catch {
    return ''
  }
}

/** 把后端返回的原始资源地址转成可访问地址 */
export function buildFileUrl(raw) {
  if (!raw) return ''
  if (/^(https?:)?\/\//i.test(raw) && !raw.includes('/profile/')) return raw
  if (raw.includes('/common/file/access')) return raw

  let resource = raw
  try {
    const u = new URL(raw, 'http://placeholder')
    // pathname 已是编码态, 需先还原, 否则 URLSearchParams 会二次编码 → 后端 404
    resource = decodeURIComponent(u.pathname)
  } catch {
    if (!resource.startsWith('/')) resource = '/' + resource
  }
  if (!resource.startsWith('/profile/')) return raw

  const params = new URLSearchParams()
  params.set('resource', resource)
  const token = getDesktopToken()
  if (token) params.set('token', token)

  const backend = getServerUrl() || 'http://localhost:82'
  return `${backend}/common/file/access?${params.toString()}`
}
