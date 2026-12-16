/**
 * 服务器地址配置(首次启动时用户输入,存 localStorage)
 * key: edop_server_url
 * 开发期默认 http://localhost:82; 生产期用户可改
 */
const LS_KEY = 'edop_server_url'

export function hasConfig() {
  const v = localStorage.getItem(LS_KEY)
  return !!v && v.trim().length > 0
}

export function getServerUrl() {
  let v = localStorage.getItem(LS_KEY) || ''
  v = v.trim()
  if (!v) return ''
  // 补协议
  if (!/^https?:\/\//i.test(v)) v = 'http://' + v
  // 去掉结尾斜杠
  return v.replace(/\/+$/, '')
}

export function setServerUrl(url) {
  localStorage.setItem(LS_KEY, url.trim())
}

/**
 * 规范化服务器地址(用户可能只填 IP:端口):
 *   - 补 http:// 前缀、去掉结尾斜杠
 *   - 没带路径前缀时补 /prod-api(nginx 的 API 代理前缀)
 *   - 直连后端端口 82 时不补(后端接口本身没有 /prod-api 前缀)
 */
export function normalizeServerUrl(url) {
  let v = (url || '').trim()
  if (!v) return ''
  if (!/^https?:\/\//i.test(v)) v = 'http://' + v
  v = v.replace(/\/+$/, '')
  try {
    const u = new URL(v)
    if (u.pathname && u.pathname !== '/') return v      // 已经带了 /prod-api 等前缀
    if (u.port === '82') return v                        // 直连后端
    return v + '/prod-api'
  } catch (e) {
    return v
  }
}

/** 当前页面所在站点的 API 地址(SPA 由服务器下发时, 这就是要连的服务器) */
export function sameOriginServerUrl() {
  try {
    const origin = (typeof location !== 'undefined' && location.origin) || ''
    if (!/^https?:\/\//i.test(origin)) return ''
    return normalizeServerUrl(origin)
  } catch (e) {
    return ''
  }
}

export function clearServerUrl() {
  localStorage.removeItem(LS_KEY)
}

/** 清除登录态 + 服务器配置 → 强制重新配置 */
export function resetAll() {
  localStorage.removeItem(LS_KEY)
  // 不要清 token(让用户登完再清),只清配置
}
