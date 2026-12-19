/**
 * 同源单点登录（SSO）工具
 *
 * 背景：EDOP 客户端页面（/desktop/）与管理端（/message/standalone、/flow/** 等）
 *      部署在同一个站点（同一 host:port），Cookie 天然共享。
 *      客户端登录拿到的 JWT 与管理端用的是同一套后端签发，直接写进管理端读取的
 *      Cookie（Admin-Token）后，iframe / 新标签打开管理端页面即为已登录状态，
 *      不会再出现「每次跳转都要重新登录」。
 *
 * 为什么不能只靠 URL 上的 ?ssoToken=：
 *   1. token 留在地址栏 / 历史记录 / Referer 里，泄漏面大；
 *   2. 管理端路由守卫只在「本次导航」读到 query，重定向后 token 丢失就回登录页；
 *   3. 部分浏览器对 iframe 内 query 较长 URL 有截断风险。
 *   因此 ssoToken 仅作跨域场景的兜底，同源以 Cookie 为准。
 */

/** 与管理端 ruoyi-ui/src/utils/auth.js 的 TokenKey 必须一致 */
const TOKEN_KEY = 'Admin-Token'

/** 客户端本地保存 token 的 key（与 stores/auth.js 一致） */
const LOCAL_TOKEN_KEY = 'edop_token'

/**
 * 把客户端 token 同步成管理端可读的 Cookie
 * @param {string} [token] 不传则从 localStorage 取
 * @returns {string} 实际写入的 token（无 token 时返回空串）
 */
export function syncSsoCookie(token) {
  const t = token || localStorage.getItem(LOCAL_TOKEN_KEY) || ''
  if (!t) return ''
  try {
    // 值必须 encode 后写入：管理端用 js-cookie 读取，js-cookie 会自动 decode
    const secure = location.protocol === 'https:' ? '; Secure' : ''
    document.cookie = `${TOKEN_KEY}=${encodeURIComponent(t)}; path=/; SameSite=Lax${secure}`
  } catch (e) {
    // document.cookie 被禁用（极少见）时静默降级，仍有 URL ssoToken 兜底
  }
  return t
}

/**
 * 清除同源 SSO Cookie（退出登录时调用，避免下个账号继承上一个登录态）
 */
export function clearSsoCookie() {
  try {
    document.cookie = `${TOKEN_KEY}=; path=/; expires=Thu, 01 Jan 1970 00:00:00 GMT; SameSite=Lax`
  } catch (e) {
    // ignore
  }
}

/**
 * 给 URL 追加 ssoToken（跨域 / 外部浏览器场景兜底）
 * @param {string} url 绝对或相对地址
 * @param {string} [token]
 */
export function withSsoToken(url, token) {
  if (!url) return url
  const t = token || localStorage.getItem(LOCAL_TOKEN_KEY) || ''
  if (!t) return url
  try {
    const u = new URL(url, location.origin)
    if (!u.searchParams.has('ssoToken')) u.searchParams.set('ssoToken', t)
    return u.toString()
  } catch (e) {
    const sep = url.includes('?') ? '&' : '?'
    return `${url}${sep}ssoToken=${encodeURIComponent(t)}`
  }
}

/** 是否为同站点地址（用于判断能否 iframe 内嵌 / Cookie 是否共享） */
export function isSameOrigin(url) {
  if (!url) return false
  try {
    return new URL(url, location.origin).origin === location.origin
  } catch (e) {
    return false
  }
}
